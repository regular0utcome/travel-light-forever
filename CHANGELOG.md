# Changelog

All notable changes to Travel Light. The version is the one in `TravelLight.toc` and in the options window.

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
