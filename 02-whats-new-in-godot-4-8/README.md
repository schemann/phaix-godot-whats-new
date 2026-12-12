# What's New in Godot 4.8: 11 New Features

What's New in Godot 02 (Phaix). Recorded on Godot 4.8.

Every step is two complete Godot projects: `steps/NN-slug/start` is where the step begins, `steps/NN-slug/end` is where it ends. Open
both in Godot 4.8 and compare.

| Step | What it shows |
|---|---|
| `steps/01-upgrade-all-project-files` | Upgrade All Project Files: the start is a Godot 4.7 project, the end is what the upgrade tool writes when the project is opened in 4.8 |
| `steps/02-game-view-canvas-item-editing` | Editing 2D nodes of the running game in the Game view. The change lives in the running game, so start and end are the same project |
| `steps/03-rename-symbol` | Rename Symbol: `take_damage` becomes `apply_damage` in the scripts; the connection in the scene file and the string in `call()` keep the old name. So the end project logs `ERROR: Cannot connect to 'pressed' ... take_damage` when it opens or runs, Hit 3 does nothing, and Poison hits `SCRIPT ERROR: Invalid call. Nonexistent function 'take_damage (via call)'` in `hud.gd` line 22: run from the editor with the debugger's default settings, the debugger stops the game there. Both errors are what the step shows, not a broken project |
| `steps/04-string-comment-warning` | The new warning for a string that stands alone in a function: it becomes a `#` comment |
| `steps/05-trail3d` | Trail3D: a trail behind the rolling ball |
| `steps/06-node-groups-two-shaders` | VisualShader node groups: the glow of a crystal and a stone pillar is one group, `glow_group.tres`, used by both shaders |
| `steps/07-animated-decal` | An animated decal: the ball paints the floor through a DrawableTexture2D |
| `steps/08-decals-in-compatibility` | Decals in the Compatibility renderer |
| `steps/09-lightmap-specular` | Specular reflections from a baked lightmap (LightmapGI Specular Intensity) |
| `steps/10-fuzzy-search` | FuzzySearch: an inventory search that finds items with typos and words in any order |
| `steps/11-intersect-ray-into` | `intersect_ray_into`: a laser that reuses one result object instead of a new dictionary every frame |

Controls: step 3, click the buttons Hit 1, Hit 3 and Poison. Step 10, type into the search field. Every other scene plays by itself.

Code and scenes are MIT. The art of steps 1, 2 and 10 is 16x16 DungeonTileset II by 0x72 (https://0x72.itch.io/dungeontileset-ii), CC0, see
`art/LICENSE.txt` in those projects.

Every step project, start and end, has its own check: `godot --headless --path <project> -s tests/run_tests.gd` prints PASS or FAIL per fact and exits 1 on a failure.

The measurement of step 11 ("a quarter of the time" with Jolt): `sh bench/bench_11.sh <path to your Godot 4.8 binary>`, run from this folder. It times
100,000 ray queries with `intersect_ray` (a new Dictionary each time) and with `intersect_ray_into` (one reused result), three runs each, once with Jolt
Physics and once with GodotPhysics3D, each in a throwaway project, and prints the medians and their ratio. The numbers depend on your machine.
