-- Fishy shared tanks (Supabase / Postgres)
-- Reference schema for the shared tank database.
-- The table is private: row level security is on and there are no policies,
-- so the public anon key can only reach tanks through the functions below,
-- and only when it knows the tank code. Deleting also requires the owner token.

create table if not exists public.tanks (
  code text primary key,
  state jsonb not null,
  version bigint not null default 1,
  updated_at timestamptz default now(),
  created_at timestamptz default now(),
  owner_token_hash text,
  last_seen_at timestamptz default now(),
  constraint tanks_code_format check (code ~ '^FISH-[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{8}$'),
  constraint tanks_state_object check (jsonb_typeof(state) = 'object'),
  constraint tanks_state_size check (octet_length(state::text) <= 204800)
);

alter table public.tanks enable row level security;
-- No policies: anon and authenticated cannot read or write the table directly.
revoke all on table public.tanks from public, anon, authenticated;

-- Creation history for rate limits. Only a hash of the client IP is stored.
create table if not exists public.tank_creations (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  ip_hash text
);
create index if not exists tank_creations_created_at_idx on public.tank_creations (created_at);
create index if not exists tank_creations_ip_created_at_idx on public.tank_creations (ip_hash, created_at);
alter table public.tank_creations enable row level security;
revoke all on table public.tank_creations from public, anon, authenticated;
revoke all on sequence public.tank_creations_id_seq from public, anon, authenticated;

-- Normalizes user input such as "fish 7k3m 9qxa" to "FISH-7K3M9QXA".
create or replace function public.fishy_normalize_code(p_code text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  c text;
begin
  if p_code is null then return null; end if;
  c := upper(regexp_replace(p_code, '[^A-Za-z0-9]', '', 'g'));
  if left(c, 4) = 'FISH' then c := substr(c, 5); end if;
  if length(c) <> 8 then return null; end if;
  return 'FISH-' || c;
end;
$$;

-- Creates a tank and returns its unguessable code (FISH- plus 8 characters
-- from an alphabet without look-alike characters such as 0/O or 1/I/L) and
-- the owner token. Only the token's hash is stored.
drop function if exists public.create_tank(jsonb);
create function public.create_tank(p_state jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  alphabet constant text := '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
  candidate text;
  token text := encode(extensions.gen_random_bytes(32), 'hex');
  token_hash text;
  i integer;
  b integer;
  attempts integer := 0;
  headers json;
  client_ip text;
  hashed_ip text;
  created_code text;
begin
  token_hash := encode(extensions.digest(convert_to(token, 'UTF8'), 'sha256'), 'hex');
  if p_state is null or jsonb_typeof(p_state) <> 'object' then
    raise exception 'state must be a JSON object' using errcode = '22023';
  end if;
  if octet_length(p_state::text) > 204800 then
    raise exception 'state too large' using errcode = '22023';
  end if;
  -- Serialize creations so concurrent requests cannot exceed the limits.
  perform pg_advisory_xact_lock(74612027);
  headers := nullif(current_setting('request.headers', true), '')::json;
  if headers is not null then
    client_ip := nullif(btrim(split_part(coalesce(headers->>'x-forwarded-for', ''), ',', 1)), '');
  end if;
  if client_ip is not null then
    hashed_ip := encode(extensions.digest(convert_to(client_ip, 'UTF8'), 'sha256'), 'hex');
  end if;

  if (select count(*) from public.tank_creations l where l.created_at > now() - interval '1 hour') >= 30 then
    raise exception 'rate_limited' using errcode = 'PT429';
  end if;
  if hashed_ip is not null and
     (select count(*) from public.tank_creations l
       where l.ip_hash = hashed_ip and l.created_at > now() - interval '1 hour') >= 5 then
    raise exception 'rate_limited' using errcode = 'PT429';
  end if;

  loop
    attempts := attempts + 1;
    candidate := 'FISH-';
    for i in 1..8 loop
      loop
        b := get_byte(extensions.gen_random_bytes(1), 0);
        exit when b < 248; -- 248 = 8 * 31, avoids modulo bias
      end loop;
      candidate := candidate || substr(alphabet, (b % 31) + 1, 1);
    end loop;
    begin
      insert into public.tanks (code, state, owner_token_hash) values (candidate, p_state, token_hash);
      created_code := candidate;
    exception when unique_violation then
      if attempts > 20 then raise; end if;
    end;
    exit when created_code is not null;
  end loop;
  insert into public.tank_creations (ip_hash) values (hashed_ip);
  return jsonb_build_object('code', created_code, 'owner_token', token);
end;
$$;

-- Returns {"state": ..., "version": ...} or null when the code is unknown.
create or replace function public.get_tank(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  c text := public.fishy_normalize_code(p_code);
  r record;
begin
  if c is null then return null; end if;
  update public.tanks t set last_seen_at = now()
   where t.code = c and (t.last_seen_at is null or t.last_seen_at < now() - interval '1 hour');
  select t.state, t.version, t.created_at into r from public.tanks t where t.code = c;
  if not found then return null; end if;
  return jsonb_build_object('state', r.state, 'version', r.version, 'created_at', r.created_at);
end;
$$;

-- Optimistic concurrency: writes only when p_base_version is the current
-- version. Otherwise returns the current state and version with conflict=true
-- so the caller can merge and retry.
create or replace function public.put_tank(p_code text, p_state jsonb, p_base_version bigint)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  c text := public.fishy_normalize_code(p_code);
  new_version bigint;
  r record;
begin
  if c is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if p_state is null or jsonb_typeof(p_state) <> 'object' then
    raise exception 'state must be a JSON object' using errcode = '22023';
  end if;
  if octet_length(p_state::text) > 204800 then
    raise exception 'state too large' using errcode = '22023';
  end if;
  update public.tanks t
     set state = p_state, version = t.version + 1, updated_at = now(), last_seen_at = now()
   where t.code = c and t.version = p_base_version
  returning t.version into new_version;
  if found then
    return jsonb_build_object('ok', true, 'conflict', false, 'version', new_version);
  end if;
  update public.tanks t set last_seen_at = now()
   where t.code = c and (t.last_seen_at is null or t.last_seen_at < now() - interval '1 hour');
  select t.state, t.version into r from public.tanks t where t.code = c;
  if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  return jsonb_build_object('ok', false, 'conflict', true, 'version', r.version, 'state', r.state);
end;
$$;

-- Only the holder of the owner token can delete a shared tank.
create or replace function public.delete_tank(p_code text, p_owner_token text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  c text := public.fishy_normalize_code(p_code);
  deleted text;
begin
  if c is null or p_owner_token is null or length(p_owner_token) <> 64 then
    return jsonb_build_object('ok', false, 'error', 'not_allowed');
  end if;
  delete from public.tanks t
   where t.code = c
     and t.owner_token_hash is not null
     and t.owner_token_hash = encode(extensions.digest(convert_to(p_owner_token, 'UTF8'), 'sha256'), 'hex')
  returning t.code into deleted;
  if found then return jsonb_build_object('ok', true); end if;
  if not exists (select 1 from public.tanks t where t.code = c) then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  return jsonb_build_object('ok', false, 'error', 'not_allowed');
end;
$$;

-- Gives an owner token to a tank shared before deletion was added.
-- Works only once: returns null if the tank already has an owner or does not exist.
create or replace function public.claim_tank(p_code text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  c text := public.fishy_normalize_code(p_code);
  token text;
  claimed text;
begin
  if c is null then return null; end if;
  token := encode(extensions.gen_random_bytes(32), 'hex');
  update public.tanks t
     set owner_token_hash = encode(extensions.digest(convert_to(token, 'UTF8'), 'sha256'), 'hex'),
         last_seen_at = now()
   where t.code = c and t.owner_token_hash is null
  returning t.code into claimed;
  if found then return token; end if;
  update public.tanks t set last_seen_at = now()
   where t.code = c and (t.last_seen_at is null or t.last_seen_at < now() - interval '1 hour');
  return null;
end;
$$;

-- Daily cleanup of tanks that no phone has opened for 90 days.
create extension if not exists pg_cron with schema pg_catalog;
grant usage on schema cron to postgres;
grant all privileges on all tables in schema cron to postgres;

create or replace function public.fishy_cleanup_inactive()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  removed integer;
begin
  delete from public.tanks t
   where coalesce(t.last_seen_at, t.updated_at, t.created_at) < now() - interval '90 days';
  get diagnostics removed = row_count;
  delete from public.tank_creations l where l.created_at < now() - interval '1 day';
  return removed;
end;
$$;

revoke all on function public.fishy_cleanup_inactive() from public, anon, authenticated;

select cron.schedule(
  'fishy-delete-inactive-tanks',
  '17 3 * * *',
  'select public.fishy_cleanup_inactive();'
);

revoke all on function public.fishy_normalize_code(text) from public, anon, authenticated;
revoke all on function public.create_tank(jsonb) from public, authenticated;
revoke all on function public.get_tank(text) from public, authenticated;
revoke all on function public.put_tank(text, jsonb, bigint) from public, authenticated;
grant execute on function public.create_tank(jsonb) to anon;
grant execute on function public.get_tank(text) to anon;
grant execute on function public.put_tank(text, jsonb, bigint) to anon;

revoke all on function public.delete_tank(text, text) from public, authenticated;
revoke all on function public.claim_tank(text) from public, authenticated;
grant execute on function public.delete_tank(text, text) to anon;
grant execute on function public.claim_tank(text) to anon;
