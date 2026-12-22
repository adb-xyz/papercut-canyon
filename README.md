# Papercut Canyon art, Godot 4 project

Open `project.godot` in Godot 4.8 (the version it was built and checked with). The first import takes a minute or two.
Press F5 to start the game: the studio loading screen plays, and PRESS START (or Enter, or A on a pad) opens a viewer at the main menu. There you flip through all 13 game screens and 8 arenas with the left and right arrow keys, or A and D.

## What is where
- `loading/` the Weekly Limit Studios loading screen with its jingle. It loads `next_scene` in the background; point that at your own menu when the game logic exists.
- `models/` 183 models as .glb. 1 unit is 1 metre, everything faces +Z, the origin is on the ground. `tools/models.json` maps each id to its file.
- `materials/` one shared paper material per colour, plus the ink outline. Change a colour here and it changes on every model.
- `shaders/` paper look, ink line and sky.
- `arenas/` eight arenas. `ItemSpots`, `Spawns` and `SharedCamera` are ready to use. Delete `PreviewCast` in the real game: it only shows the scale.
- `themes/` `papercut_theme.tres` (general), `cowboy_theme.tres`, `indian_theme.tres`, and a light and sky mood per arena (`mood_*.tres`).
- `screens/` 13 layouts with named nodes. They have no game logic and the names and numbers in them are samples.
- `ui/` every picture as PNG. The vector originals are in the separate UI kit.
- `tools/` the scripts that built all of this. `paper_import.gd` runs on every model import and puts the shared materials on it. The build scripts overwrite the arenas, themes and screens, so do not run them after you start editing those by hand.

## Animations
Horses, bison and longhorns: gallop, walk, idle. Train vehicles: drive. Fires, tumbleweed, stars and similar props have their own loop.
The eight characters have no walk, ride or throw animations yet. Their arms, legs and heads are separate parts, and the cheer and dizzy heads are in `models/heads`.

## Before release
- The beadwork, blanket and tipi patterns are plain placeholders until Native advisers have confirmed them.
- Fonts: Alfa Slab One, Zilla Slab, Press Start 2P and VT323, all under the SIL Open Font License (texts in `fonts/`).
