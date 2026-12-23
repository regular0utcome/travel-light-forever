# Changelog

All notable changes to Travel Light. The version is the one in `TravelLight.toc` and in the options window.

## 1.26.0 (2026-12-23)

- **Atmosphere stays on screen.** If you use the Atmosphere addon, its rain, snow, fog, leaves and other effects no longer fade out with the interface. On by default; turn it off in the On screen tab. Made for Atmosphere 2.0. Thanks to the player who suggested it on CurseForge!
- **Travel camera** (new Camera tab, experimental, off by default): while the interface is hidden, the camera pulls back a little and slowly tilts toward the horizon, and it comes back with the interface.
  - You choose how far it pulls back and how much it tilts. **Try it** shows it for 8 seconds without turning it on.
  - If you zoom in or out during the trip, the camera stays where you left it. Combat brings it back at once.
  - The tilt uses the game's experimental camera (ActionCam). Travel Light keeps your camera settings and puts them back, even if the game closes with the interface hidden. The first time the camera tilts, the game's "experimental features" warning stops showing until the next `/reload`.
  - With DynamicCam on, the travel camera stays off.
- `/tl camera` turns the travel camera on or off, and `/tl camera test` tries it.

This version adds a new file: close the game and open it again after updating. A `/reload` is not enough.

## 1.25.0 (2026-11-28)

New on the compass, all optional and off until you turn them on:

- **Other quests nearby** (Markers tab): the other quests in your log show up as small icons, at the place to do each one or, once done, where to turn it in. The 6 nearest.
- **Hover and click the markers** (Compass tab): hovering a marker shows its details, like a quest's objectives, a place's name and the distance. Clicking one of the other quests makes it the one you follow. The right button still opens the menu, and the rest of the mouse still goes to the world.
- **Area name below the compass** (Markers tab), as on the minimap.

The quests use the game's own map pins: "..." for a quest to do and "?" for one to turn in. The quest you follow gets the game's "followed" pin, a bit bigger, at the base of the golden beam, so its label shows just the distance. Party members' class icons are now round, in a thin ring, and a little smaller.

Also new:

- `/tl way 45.3 67.8 [name]` puts the map pin at those coordinates, and the compass points to it with the name you gave. A zone name (or `#` and the map's number) before the coordinates picks another zone; `/tl way clear` removes the pin. `/way` works too, unless another addon such as TomTom already uses it. In Portuguese: `/tl caminho`.
- `/tl compass test` also lists the whole minimap tracking menu and what else the game shares with addons, to see what the compass could show next.

## 1.24.0 (2026-11-27)

First public release, under a new name.

- **Imersão is now Travel Light.** The addon folder is `TravelLight`, and the commands are `/tl` or `/travellight`. Every command has an English and a Portuguese name: `/tl compass` and `/tl bussola` both work.
- `/imersao`, `/imm` and `/bussola` are replaced by `/tl` and `/tl compass`.
- Coming from Imersão: keep the old `Imersao` folder installed for your first login with Travel Light. Your settings and key bindings are carried over, and a message in the chat says when the old folder can be deleted.

## 1.23.1 (2026-11-27)

- Fixed: with some interfaces, about 14 seconds after logging in, errors started repeating without end. Looking through the interface now skips the parts the game protects.
- Each part of the addon now runs on its own: if one fails, Travel Light writes a single line in the chat, only once, and the rest keeps working.

## 1.23.0 (2026-11-27)

- The minimap fades out and back in smoothly with the rest of the interface. Its icons and quest areas, which the game always draws at full strength, fade and shrink along with it.
- No more hitches when the interface hides or the compass appears: the interface is looked through a little at a time, the compass finds its points gradually and redraws only what changed, and game settings are changed a few per frame.
- New command to measure how heavy the addon is: walk until the interface hides, and a report shows up in the chat (now `/tl perf`).

## Earlier versions

Versions 1.0 to 1.22 were private, under the name Imersão.
