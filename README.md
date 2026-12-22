# Papercut Canyon

A paper cut-out Wild West party game for up to eight people on one screen. Two teams, the Cowboys and the Indians, play 5, 7 or 9 short rounds, each a different mini-game. The last round is always the Showdown.

Open `project.godot` in Godot 4.8 and press F5. The first import takes a minute or two.

## Play
- [In the browser](https://adb-xyz.github.io/papercut-canyon/)
- [Download for Steam Deck and Linux](https://adb-xyz.github.io/papercut-canyon/download/PapercutCanyon-SteamDeck-Linux.zip)
- [Download for Windows](https://adb-xyz.github.io/papercut-canyon/download/PapercutCanyon-Windows.zip)

Every push to `main` rebuilds all three.

## Controls
| | Keyboard, left side | Keyboard, right side | Gamepad |
| --- | --- | --- | --- |
| Move | W A S D | arrow keys | left stick |
| Action: grab, mount, use an item, shove | J | comma or numpad 1 | A |
| Lasso or bow | K | full stop or numpad 2 | X |
| Skill | L | slash or numpad 3 | Y |
| Team ability, once per round, whole team together | Q + E | Shift or numpad 0 | L1 + R1 |
| Emotes | 1 to 4 | numpad 4, 5, 6, 8 | d-pad |
| Pause | Esc | Esc | Start |

Keys go by their place on the keyboard, so WASD is ZQSD on AZERTY. Buttons can be changed under Settings.

## Not in the game yet
- Online play, room codes and spectators.
- Victory poses in the wardrobe.

## The game code
- `game/main.gd` runs the menus, lobby, rounds, results and awards. `game/game.gd` keeps the score and the saved data.
- `game/world.gd` runs one round, `game/actor.gd` one player, `game/bot.gd` the computer players and `game/rig.gd` the character animation.
- `game/modes/` has one script per mini-game. `game/data.gd` holds the characters, items and balance numbers.
- `game/sfx.gd` makes every sound effect in code. The three tunes in `game/sound/` were written for this game.

## Checks
- `godot --headless --path . res://tools/check.tscn` loads every script.
- `MODE=gold_rush SIZE=3 N=20 godot --headless --path . res://tools/sim.tscn` lets bots play 20 fast rounds and prints who won. Run it after you change a balance number.

## What is where
- `loading/` the Weekly Limit Studios loading screen with its jingle. It loads `game/main.tscn` in the background.
- `models/` 183 models as .glb. 1 unit is 1 metre, everything faces +Z, the origin is on the ground. `tools/models.json` maps each id to its file.
- `materials/` one shared paper material per colour, plus the ink outline. Change a colour here and it changes on every model.
- `shaders/` paper look, ink line and sky.
- `arenas/` eight arenas. `ItemSpots`, `Spawns` and `SharedCamera` are ready to use. `PreviewCast` only shows the scale, and the game removes it.
- `themes/` `papercut_theme.tres` (general), `cowboy_theme.tres`, `indian_theme.tres`, and a light and sky mood per arena (`mood_*.tres`).
- `screens/` 13 layouts with named nodes. The names and numbers in them are samples, which the game replaces.
- `ui/` every picture as PNG. The vector originals are in the separate UI kit.
- `tools/` the scripts that built all of this. `paper_import.gd` runs on every model import and puts the shared materials on it. The build scripts overwrite the arenas, themes and screens, so do not run them after you start editing those by hand.

## Animations
Horses, bison and longhorns: gallop, walk, idle. Train vehicles: drive. Fires, tumbleweed, stars and similar props have their own loop.
`game/rig.gd` moves the eight characters by turning their separate parts, so they have no animation clips.

## Before release
- The beadwork, blanket and tipi patterns are plain placeholders until Native advisers have confirmed them.
- Fonts: Alfa Slab One, Zilla Slab, Press Start 2P and VT323, all under the SIL Open Font License (texts in `fonts/`).
