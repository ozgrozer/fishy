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

Play at https://ozgrozer.github.io/fishy/
