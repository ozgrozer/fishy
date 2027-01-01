# Fishy

A tiny ASCII aquarium where you can care for your fish.

Tap anywhere in the tank, including over the stats, to drop food; the nearest fish swims over and eats it. Use the settings gear in the top right to add, delete, rename, or recolor fish. The aquarium holds one to eight fish and starts with Leo and Mia. New fish start as guppy fry and grow over several months in real time. Names and stats are saved in your browser's localStorage with an IndexedDB backup, and the stats keep changing slowly while the game is closed. The HUNGER bar shows how full a fish is.

## Keeping the fish happy

The HUNGER bar shows how full each fish is. Give each fish a couple of pellets twice a day, at about the same times each day. Fish like having tankmates, swimming together, and playing chase. Sleeping through the night also restores happiness. Long gaps between meals, overfeeding, loneliness, and being woken at night make them less happy.

WATER shows the water quality for the whole tank. Fish waste and uneaten food gradually make it murky, faster when there are more or larger fish. Dirty water lowers happiness and slows growth. Tap the water-change button next to the settings gear, or choose **[clean tank]** in settings, to restore clean water and remove leftover food. A small tank should be cleaned about once a week.

This care model is based on guppies, which are [social schooling fish that eat one to three times a day](https://www.petmd.com/fish/guppy-fish-care-sheet) and need clean water.

The aquarium follows your local time. Lights are on from 07:00 to 22:00, with a gradual dawn and dusk. The fish are active during the day and sleep at night.

Fishy is a single self-contained `index.html` with no dependencies or build step. Open it directly in a browser, or serve it with GitHub Pages. On an iPhone, use Safari's Share menu and choose **Add to Home Screen** to open it full-screen.

Play at https://ozgrozer.github.io/fishy/
