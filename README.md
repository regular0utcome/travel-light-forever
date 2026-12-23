# Travel Light

**The interface fades out while you walk, and a discreet compass shows the way.**

Travel Light is an addon for **World of Warcraft: Forever** for players who would rather look at the world than at their action bars. When you set off, the interface fades away and leaves only the landscape and a thin compass at the top of the screen. As soon as you need the interface again (to talk to an NPC, fight, open a window or type), it comes back.

It needs no other addon, and everything is set in an options window inside the game: just type `/tl`.

🇧🇷 [Leia em português](README.pt-BR.md)

![You walk with the whole interface. After a few seconds, only the world and the compass. Talk, fight or stop: it comes back.](docs/images/overview-en.png)

## Features

- **The interface fades out while you walk**: after 10 seconds by default, on taxi flights too, and when you leave the game alone for a while.
- **It comes back when you need it**: when you talk to an NPC, enter combat, open a window, type, or stand still for a few seconds.
- **The minimap fades with the rest**, including the icons and quest areas that the game always draws at full strength.
- **You choose what stays on screen**: the area name by default, and the minimap, the chat, the action bars or any other part of the interface if you want. The Atmosphere addon's weather effects stay too.
- **A cleaner world**: names over heads, health bars and the target circle leave with the interface.
- **Gathering within reach sparkles**, for herbalists, miners and skinners.
- **An optional travel camera** that pulls back and tilts toward the horizon while the interface is hidden.
- **Small alerts where the chat is**, for whispers, attacks on your area and what you gather.
- **A discreet compass** pointing to your active quest, your map pin, your corpse, gathering spots, rares, the nearest flight master, inn and services, and your party.
- **Optional extras for the compass**: the other quests nearby, the area name, details when you hover a marker, a click to follow another quest, and `/way` to place a map pin at coordinates.
- **The zone map (Shift+M)** without the rest of the interface.
- **Stays off in dungeons, raids, battlegrounds and arenas.**
- **In English and Brazilian Portuguese**, following your game client.


## How it works

Every option below is in the options window (`/tl`), in the tab with the same name. Hover over an option for a short explanation; each tab has a **Restore defaults** button. Defaults are shown in parentheses.

### Hiding

![Walking, fade-out, hidden](docs/images/hiding-en.png)

Walk without stopping for 10 seconds and the interface fades out over 2 seconds.

- **Hide after walking for**: 1 to 60 seconds (10).
- **Also hide on taxi flights** (on).
- **Hide when idle for**: if you stand still without using the mouse or turning the camera, the interface fades out after this long (60 seconds; 0 = never). Moving the mouse or the camera brings it back.
- **Opacity of the hidden interface**: 0% makes it disappear completely; higher values only make it fainter (0%).
- **Fade-out duration** (2 s) and **Fade-in duration** (0.4 s).
- **Hide the minimap too** (on): the minimap fades with the rest, its icons and quest areas fade and shrink along with it, and it is hidden once the fade ends.

The **Preview** button hides the interface for a few seconds so you can see the result.

### Bringing it back

![NPCs, combat, windows, typing, target, standing still](docs/images/coming-back-en.png)

While the interface is hidden, it comes back when you:

- **Talk to an NPC** (quests, vendors...)
- **Enter combat**
- **Open a window** (map, bags, character...)
- **Type** in the chat or another text box
- **Select a target** (off)
- **Stand still for** 5 seconds (0 = never). Stopping for just a moment doesn't count: the count starts over if you walk again.

**Fishing doesn't count as standing still** (on): while you fish, and for up to 30 seconds after the line comes back so you can cast again, the interface stays hidden.

**Turn off in dungeons, raids, battlegrounds and arenas** (on).

### On screen

![The whole interface. Hidden, the area name still shows. Or keep what you choose.](docs/images/on-screen-en.png)

With the interface hidden, some parts can stay visible:

- **Area name** (on): the name the game shows when you enter a zone or an area.
- **Minimap**, **Your character**, **Target and focus**, **Buffs and debuffs**, **Quest tracker**, **Chat**, **Action bars**, **Experience and reputation bars**, **Game menu and bags** (off).
- **Atmosphere** (on): with the Atmosphere addon installed, its rain, snow, fog, leaves and other effects stay on screen.
- **Spoken** (on): with Spoken installed, its player, transcript and subtitles stay on screen.
- **Your own picks**: click **Pick on screen...**, point at any part of the interface (another addon's window, a bar, a button...) and click it. The mouse wheel switches between the part under the mouse and the bigger parts that hold it; right-click or Esc cancels.

### In the world

![Names, health bars and the target circle leave with the interface. Herbs and veins within reach sparkle.](docs/images/world-en.png)

With the interface hidden, the world gets cleaner too. These leave with the interface and come back with it (in combat too):

- **Names over heads**, **Health bars (nameplates)** and **Target circle and outline** (on).
- **Speech bubbles** (off).

They are game settings: Travel Light keeps yours and puts them back, even if the game closes while the interface is hidden.

**Gathering within reach**: if you have Herbalism, Mining or Skinning, the nearest herb, vein or corpse to skin in front of you gets **sparkles** and an **icon in a ring**: gold when you can gather it, grey while it is still too far. To find it, Travel Light turns on the game's "interact with target" settings outside combat, and puts yours back in combat and when you turn the highlight off.

### Camera

**Travel camera** (off, experimental): while the interface is hidden, the camera pulls back a little and slowly tilts toward the horizon. It comes back with the interface.

- **Pull back**: how much farther the camera goes (5 m), up to the farthest the game allows.
- **Tilt toward the horizon**: how much the camera looks up, with your character lower on the screen (50%; 0% = no tilt).
- **Try it** hides the interface for 8 seconds with the travel camera, even while it is off.

If you zoom in or out during the trip, the camera stays where you left it. The peek key doesn't bring it back; combat brings it back at once. In first person, the camera stays as it is.

The tilt uses the game's experimental camera (ActionCam). Travel Light keeps your camera settings and puts them back when the interface returns, even if the game closes with it hidden. When that camera turns on, the game shows an "experimental features" warning, which would be invisible with the interface hidden, so the first time the travel camera tilts, that warning stops showing until the next `/reload`.

### Alerts

![Whispers, attacks on your area and what you gather show up where the chat is.](docs/images/alerts-en.png)

While the interface is hidden, what matters shows up in a small alert where the chat is, and fades on its own. Click an alert to close it.

- **Whispers**, Battle.net ones included.
- **Attacks on the area you are in**: Local Defense messages, like "Stormwind is under attack!". The game puts you in that channel by itself; if you left it, join it again.
- **Gathering**: what you got from an herb, a vein, a corpse or a fishing line. The loot window doesn't bring the interface back, and gathering again while the alert is on screen adds to the same alert.

With the interface visible there are no alerts: the chat already shows everything. **Test the alerts** shows one of each.

### Compass

![Map pin, herbs and ores, where you face, active quest, your corpse](docs/images/compass-en.png)

A thin bar at the top of the screen with the directions and, as a golden beam, **your active quest** (the one you selected in the quest tracker or the quest log) with its distance. At the base of the beam is the game's own quest pin: "..." while there's something to do, "?" when it's time to turn it in. It is always there by default; check **Only while the interface is hidden** if you want it to appear only then.

You can change its **width**, **field of view**, **distance from the top**, **font size** and **opacity**, add a soft **shadow behind** it (for bright skies and fog), turn off the **tick marks** or the **diamond in the center**, and show the **distance in** meters or yards.

**Right-click the compass** to turn what it shows on and off, like the minimap's tracking menu.

**Hover and click the markers** (off): hovering a marker shows its details, like a quest's objectives, a place's name and the distance. Clicking one of the other quests on the compass makes it the one you follow.

The compass hides by itself where the game doesn't share your direction (most dungeons), with Alt+Z, in cinematics and during DialogueUI conversations.

#### Markers

Beams point to what matters most; the small icons show their name and distance when you look at them.

- **Map pin** (blue beam): the point you mark with Ctrl+click on the world map.
- **Your corpse** (red beam), until you resurrect.
- **Quest name above the compass** (off) and **Area name below the compass** (off).
- **Herbs and ores**: while "Find Herbs" or "Find Minerals" is on in the minimap, nearby spots show up with each plant's and ore's icon, up to 150 yards (137 m) away. Forever's known spots come with Travel Light; where there is no data, the spots where you gathered are used. A spot gathered less than 5 minutes ago is dimmed.
- **Treasures, rares and events nearby**: the same ones the minimap shows.
- **Nearest flight master** and **nearest inn** (of your faction or neutral).
- **Party members**, in each one's class color.
- **Other quests nearby** (off): the other quests in your log, with the game's quest pins, showing where to do each one or, once done, where to turn it in. The 6 nearest.

#### Services

The nearest of each service shows up with the minimap's icon, up to 600 yards (549 m) away:

- **Repair**: **when gear is worn** (any piece at half durability or less, however far the repair is), **always** or **never**.
- **Mailbox**, **Bank**, **Auction House**, **your class trainer** and **your profession trainers** (on).
- **Cooking**, **Fishing** and **First Aid trainers** (off).
- **Stable master**, for hunters (on).

The classic world's inns and services come with Travel Light; one that is missing is learned when you use it.

### Map and addons

**Zone map, use in immersive mode** (on): with the interface hidden, Shift+M opens the zone map without bringing back the rest of the interface, and a map that was already open stays on screen. Pick its **frame**: the same as the minimap's (FlareUI's border if you use FlareUI, bronze otherwise), bronze, a thick border, a thin border, or no new frame.

## Commands

Type `/tl` or `/travellight`. Every command also works in Portuguese (in parentheses).

| Command | What it does |
|---|---|
| `/tl` | Opens the options window |
| `/tl compass` (`bussola`) | Opens the compass tab |
| `/tl compass test` (`bussola teste`) | Shows what the game shares with the compass where you are |
| `/tl toggle` (`alternar`) | Turns Travel Light on or off (good for a macro) |
| `/tl on`, `/tl off` (`ligar`, `desligar`) | Turns it on, or off |
| `/tl show` (`mostrar`) | Brings the interface back now |
| `/tl walk 10` (`andar`) | Seconds walking before it hides (1 to 120) |
| `/tl still 5` (`parado`) | Seconds standing still before it comes back (0 = never) |
| `/tl afk 60` (`ocioso`) | Seconds without touching anything before it hides (0 = never) |
| `/tl opacity 0` (`opacidade`) | How visible the hidden interface stays (0 to 90%) |
| `/tl why` (`porque`) | What is happening right now, and why the interface last came back |
| `/tl glow` (`brilho`) | What the gathering highlight sees right now |
| `/tl perf` (`desempenho`) | Measures how heavy the addon is (walk until the interface hides) |
| `/tl way 45.3 67.8 [name]` (`caminho`) | Puts the map pin at those coordinates, with an optional name. A zone name before the numbers picks another zone; `/tl way clear` removes the pin |
| `/tl camera` | Turns the travel camera on or off; `/tl camera test` (`teste`) tries it for 8 seconds |
| `/way ...` | The same, unless another addon (TomTom, for example) already uses `/way` |
| `/tl help` (`ajuda`) | Lists the commands |

## Key bindings

In **Options → Keybindings → AddOns → Travel Light** you can set three keys:

- **Show the interface while held**: a quick look at the interface while you keep the key down.
- **Hide or show the interface now**.
- **Turn Travel Light on or off**.

## Works with

Travel Light needs no other addon. When these are installed, it makes use of them:

- **GatherMate2**: in zones where it has data, its herb and ore spots are used on the compass.
- **FlareUI**: the zone map can wear the same border as FlareUI's minimap, and alerts appear in FlareUI's chat frame.
- **Atmosphere**: its weather and ambience effects stay on screen with the interface hidden (option in the On screen tab).
- **Spoken**: its player, transcript and subtitles stay on screen with the interface hidden (option in the On screen tab).
- **DialogueUI**: Travel Light doesn't get in the way of its conversations, and the compass steps aside while they last.
- **TomTom**: `/way` stays TomTom's; Travel Light's version is `/tl way`.
- **DynamicCam**: it takes care of the camera, so Travel Light's travel camera stays off.

Windows from other addons fade with the interface, since they are part of it. To keep one on screen, use **Pick on screen...** in the On screen tab.

## Good to know

- `/tl why` tells you why the interface is visible or hidden right now.
- Parts of the interface can't be picked on screen during combat.
- If something goes wrong, Travel Light writes a single line in the chat, like "Travel Light: error in ...". Please [open an issue](https://github.com/regular0utcome/travel-light-forever/issues) with that line.

## Credits

- **Marcellus** font by Brian J. Bonislawsky (Astigmatic), under the SIL Open Font License 1.1.
- **Herb and ore icons and spots** from GatherMate2, by kagaro, Xinhuan and Nevcairiel (GNU GPL v2 or later), and its data, GatherMate2_Data (Wowhead data collected by kagaro and Xinhuan).
- **Inns and services** from the cMaNGOS database, [classic-db](https://github.com/cmangos/classic-db) (GNU GPL v3).
- **Ideas and techniques**, with thanks:
  - HUD Fade (MIT): the list of world settings, and the idea of the on-screen picker.
  - FlareUI (MIT): how to shrink the minimap icons, and the name of Forever's round minimap mask.
  - Gamepad Quest Object Fix, by Aus404 (MIT): the game's cursor art for the gathering icon, and hiding the game's own icon with an animation instead of changing it.
  - QuietUI: the distance from the game's icon down to the object.
  - Forever Loot Sparkles: the report that the "interact with target" settings get in the way of self-cast, which is why they stay off in combat.

Everything else, code and art, was made for Travel Light.

## License

Travel Light is free software, released under the [GNU General Public License v3.0](LICENSE). It includes data and icons under GPL-compatible licenses (GatherMate2, GPL v2 or later; cMaNGOS classic-db, GPL v3) and the Marcellus font under the SIL Open Font License 1.1. Their notices are in [`TravelLight/Media`](TravelLight/Media).

World of Warcraft is a trademark of Blizzard Entertainment. Travel Light is a fan-made addon, not affiliated with Blizzard.
