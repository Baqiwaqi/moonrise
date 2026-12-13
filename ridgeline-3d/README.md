# Ridgeline 3D · Valle Aurea

This guide covers the original summer scene. For the winter adventure, see [Moonrise](../README.md) or the [player guide](moonrise/README.md).

A small, freely explorable alpine valley inspired by the Dolomites. The trail starts in a spruce wood. Follow the sound of the cascade through a gap in the rocks to Lago Aureo, or take the ridge towards the first climb. Wander off the path, walk around any wall, or climb the outcrops in any order. The valley is a continuous 3D landscape surrounded by a painted mountain panorama. The route and climbing mechanics are fictional.

## Linux

If installed, open Ridgeline 3D from your applications menu. For the portable build, extract the ZIP and run `./Ridgeline.x86_64` from its directory. If copying the file removed its executable bit, use `chmod +x Ridgeline.x86_64` once. The Godot runtime, fonts and illustrations are embedded.

## Exploring the valley

Press **F** at the trailhead to hike past Lago Aureo and Larch Refuge to the summit. You can look around freely on the way. Press **F** at the summit to walk down through the wildflowers at Prato Alto. To go uphill through Prato Alto, step a little to the right of the trailhead and press **F**. Either leg takes a little over a minute at walking pace. No climb is required.

Press **F** again to stop or use **WASD** to take over. Walk out onto the pier to see the mountains reflected in the water. Press **P** to take a photo. The canoe is scenery.

**Tab** opens a map of the valley. Green paths are hiking trails. Join either one and press **F** to walk along it, facing up the valley to ascend or down to return. The red trail leads across the ridges to the climbs. Walk the ridges at your own pace with normal steering. On the steep slab above Falcon Arête the hiker automatically plants a hand on the rock as you move uphill. Check marks record places visited and walls climbed. Starting over or quitting clears the outing. Your climbing journal keeps your best routes, patches and discoveries on this computer.

| Control | Action |
| --- | --- |
| WASD / Shift | Walk relative to the camera / run |
| Right mouse drag or arrow keys | Look around |
| Wheel / R | Zoom / face the direction the hiker is looking |
| Hold E near the main trail | Follow the trail towards the next crag. Release to take over. |
| F | Start or stop the scenic hike |
| Tab | Open or close the map |
| J | Open the climbing journal while walking. Press 1, 2 or 3 there to revisit a completed wall. |
| B | Open or close the backpack |
| A / D during a climb | Choose the left or right edge at a fork before holding. You can also click the edge or its label. |
| 1 and 2, then Enter | Equip shoes and chalk at the base of any climb and start climbing |
| E at a wall | Open the pack or start climbing if already equipped |
| Space or left mouse button | Hold to reach. Release when the dot enters the gold arc. You can start holding for the next move while the last one finishes. |
| E by the summit flag | See the results of this outing |
| H / P | Toggle the interface / save a clean PNG in the Ridgeline folder in your system Pictures directory |
| Esc | Pause, resume, replay a climb, return to its base or quit |
| F11 / M | Toggle fullscreen / sound |

## The climbs

| Wall | Height | Profile | Moves |
| --- | --- | --- | --- |
| Larch Steps | 4.2 m | 81° slab | 6 |
| Amber Wall | 5.1 m | Vertical, then 99° | 10 |
| Sunspire Crag | 6 m | Vertical, then 112° | 12 |

The angle beside the wall name follows the next reach. Steeper rock speeds up the dot and narrows the gold arc. A missed reach costs one move.

## The climbing journal

A completed move earns **100 points**. Release inside the short ivory segment at the centre of the gold arc for **50 more**. At a fork the wide edge gives you more time. The outer flake adds **50 points** and narrows the timing window. The hiker braces against that edge as it becomes a foothold later in the ascent.

Top out without slipping for **200 points** and a permanent patch on the backpack. A slip breaks the streak. Regaining an edge never scores twice. The journal saves only finished ascents and keeps your highest score per wall. The outing score uses the best climb of each wall on this trip. Hiking and sightseeing are untimed and unscored.

| Wall | Forks | Best possible |
| --- | --- | --- |
| Larch Steps | 2 | 1,200 |
| Amber Wall | 3 | 1,850 |
| Sunspire Crag | 4 | 2,200 |

A perfect journal totals **5,250**. Red dots on a saved line mark precise moves. Open circles show other routes. A clean climb earns a stamp, and a maximum score upgrades it to Mastered. The journal is saved in Godot’s user data directory as `alpine-journal.cfg`.

## Development

Open `project.godot` in Godot 4.5.1, open `game.tscn` and press F6 to run the summer scene. F5 runs Moonrise.

To test the summer scene, run these commands from this directory.

```sh
godot --headless --import
godot --headless --script tests/outing.gd
godot --headless --script tests/mastery.gd
```

For gameplay screenshots from the test, run `godot --script tests/outing.gd -- --screens`. Godot stores the images in the game's user data directory.

For repeatable measurements, run `godot --headless --script tests/performance.gd` to time the walk logic or `godot --resolution 960x540 --script tests/performance.gd` to compare frame times from the trailhead, lakeshore and upper valley. Use the same display and renderer for both runs.

The Godot and third-party notices accompany the game. DM Sans, Barlow Condensed and Noto Serif Display are distributed under the SIL Open Font License. See the licenses under `fonts`.
