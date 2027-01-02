# Fishy

A tiny ASCII aquarium where you can care for your fish.

Tap anywhere in the tank, including over the stats, to drop food; the nearest fish swims over and eats it. Use the settings gear in the bottom right to add, delete, rename, or recolor fish. The aquarium holds one to eight fish and starts with Leo and Mia. New fish start as guppy fry and grow over several months in real time. Names and stats are saved in your browser's localStorage with an IndexedDB backup, and the stats keep changing slowly while the game is closed. The HUNGER bar shows how full a fish is.

## Keeping the fish happy

The HUNGER bar shows how full each fish is. Give each fish a couple of pellets twice a day, at about the same times each day. Fish like having tankmates, swimming together, and playing chase. Sleeping through the night also restores happiness. Long gaps between meals, overfeeding, loneliness, and being woken at night make them less happy.

WATER shows the water quality for the whole tank. Fish waste and uneaten food gradually make it murky, faster when there are more or larger fish. Dirty water lowers happiness and slows growth. Tap the water-change button next to the settings gear, or choose **[clean tank]** in settings, to restore clean water and remove leftover food. A small tank should be cleaned about once a week.

This care model is based on guppies, which are [social schooling fish that eat one to three times a day](https://www.petmd.com/fish/guppy-fish-care-sheet) and need clean water.

The aquarium follows your local time. Lights are on from 07:00 to 22:00, with a gradual dawn and dusk. The fish are active during the day and sleep at night.

## Add to Home Screen

1. Open https://ozgrozer.github.io/fishy/ in **Safari** on your iPhone while connected to the internet.
2. Wait for the aquarium to load, then tap the **Share** button (the square with an upward arrow).
3. Choose **Add to Home Screen**, then tap **Add**.
4. Open fishy from its new home-screen icon while still online, so that this copy can save itself for offline use.

After that, the home-screen app opens full-screen and works without an internet connection. Open it online occasionally to receive updates.

The iPhone does not keep the game running while it is closed or the phone is off. When you reopen fishy, it calculates growth, age, hunger, happiness, water quality, and day or night from the saved timestamps. Safari and the home-screen app may keep separate saved data, so use the home-screen app as your main aquarium after installing it.

Fishy needs no dependencies or build step. Serve all files in this repository together over HTTPS, for example with GitHub Pages, to enable offline use.

## Shared tank

Two phones can share one tank. On the phone that has the tank you want to keep, open settings, scroll to **shared tank**, and tap **[share this tank]**. Fishy uploads that tank and shows a code such as `FISH-XXXXXXXX`. On the other phone, open settings, tap **[join a tank]**, enter the code, and confirm. Joining replaces the fish on that phone, but a backup is saved first, and **[restore previous tank]** brings them back later. After that, feeding, cleaning, renaming, and new babies sync between the phones. Each phone keeps working offline and syncs again when it is back online. If both phones made changes while offline, the changes are merged: feeds from both phones count, and the most recent rename of each fish is kept. **[leave shared tank]** stops syncing and keeps the current fish on that phone.

Sharing stays off until someone taps **[share this tank]** or **[join a tank]**, so existing tanks are not changed by this feature.

### Using your own sync server

By default, shared tanks are stored in the sync server built into this copy of fishy. To use your own free Supabase project instead:

1. Create a project at https://supabase.com/.
2. Open the **SQL editor**, paste the contents of [`supabase/schema.sql`](supabase/schema.sql), and run it.
3. In the project's API settings, copy the project URL and the publishable key (or the legacy anon key).
4. In fishy, open settings, tap **[advanced: sync server]**, paste the URL and key, and tap **[use this server]**. Do this on every phone that should share the tank, before sharing or joining.

The database table is private. Phones can only read or update a tank through the `create_tank`, `get_tank`, and `put_tank` functions, and only if they know its code.

Play at https://ozgrozer.github.io/fishy/
