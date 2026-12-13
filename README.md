<h1 align="center">
  <img src="ridgeline-3d/moonrise/moonrise.svg" width="72" alt=""><br>
  Moonrise
</h1>

<p align="center"><em>A Christmas Eve hike through a painted mountain valley.</em></p>

<p align="center">
  <a href="https://github.com/Baqiwaqi/moonrise/releases/latest/download/Moonrise-Windows-x86_64.zip"><strong>Download for Windows</strong></a>
  &nbsp; · &nbsp;
  <a href="https://github.com/Baqiwaqi/moonrise/releases/latest/download/Moonrise-Linux-x86_64.zip"><strong>Download for Linux</strong></a>
  &nbsp; · &nbsp;
  <a href="ridgeline-3d/moonrise/README.md">Player guide</a>
</p>

![A hiker follows lanterns past the frozen waterfall to Emberfall Lodge under the northern lights](docs/screenshots/emberfall.jpg)

A storm has knocked out the beacon above Emberfall Lodge. Teo has seven Christmas letters in his coat and no light to guide him over the pass. Down in the village, a rabbit in a red scarf has lost the stars for the tree.

**Which way first?** Follow the fox into the firs, take the lakeside path to the lodge, or listen for bells in the woods. The mountain stays open after the story ends.

## From the lake to the summit

<table>
  <tr>
    <td width="33%"><img src="docs/screenshots/mirrorwater.jpg" alt="Skating with villagers on blue ice below the falls"></td>
    <td width="33%"><img src="docs/screenshots/glassfall.jpg" alt="A climber reaching across a face of blue ice"></td>
    <td width="33%"><img src="docs/screenshots/summit.jpg" alt="A lantern above a moonlit panorama of distant peaks"></td>
  </tr>
  <tr>
    <td valign="top"><strong>Mirrorwater</strong><br>Carve a line with the villagers or chase seven gold lights in a timed lap.</td>
    <td valign="top"><strong>Glassfall</strong><br>Time each swing, rest on the snow shelves and climb for a lens of clear ice.</td>
    <td valign="top"><strong>Above the falls</strong><br>Stop for a photograph. Bring the lens and the lake lights back to Ivo.</td>
  </tr>
</table>

## Your first walk

Extract the [latest release](https://github.com/Baqiwaqi/moonrise/releases/latest) and open **Moonrise.exe** on Windows or run `./Moonrise.x86_64` on Linux. Both x86-64 builds include the game engine. If a Linux archive manager drops the executable bit, run `chmod +x Moonrise.x86_64` once.

1. Press **I**, then **1** to follow the lantern path to Mirrorwater Pier. Take over with **WASD** whenever you like.
2. At the end of the pier, press **E** to watch the water or **Q** to lace up your skates. Glide close to another skater and press **T** to talk.
3. Press **J** to get back on foot. Open the winter journal with **I** to see where to go next.

**F1** shows the controls for what you're doing. **V** switches to eye level. **P** opens photo mode.

![The Christmas tree lit up beside Pip and the village chalets](docs/screenshots/moonrise.jpg)

## Three stars for Pip

Press **J** on the trail to find the village games. Each victory lights another stretch of the tree.

- **Echo Bells** · Play Nell’s tune back from memory. Ask her for a slower tempo if you need it.
- **Lantern Rush** · Find a faster line through seven lanterns, then race the light that follows your best run.
- **Sky Trials** · Jump, glide and dash between floating islands. Collect medals to unlock new wing colours.

Finish the tree and the beacon in either order. Head **Home** to Pip and listen for a tune you know.

## Run from source

Moonrise is built with **Godot 4.5.1**, GDScript and the GL Compatibility renderer. Open [the Godot project](ridgeline-3d/project.godot) and press **F5**, or run these commands from the repository root.

```sh
godot --headless --path ridgeline-3d --import
godot --path ridgeline-3d
```

The [winter scene](ridgeline-3d/moonrise/moonrise.tscn) shares terrain and character code with the [original summer game](ridgeline-3d/README.md). The [ice activities](ridgeline-3d/moonrise/ice), [villagers](ridgeline-3d/moonrise/town) and [sky courses](ridgeline-3d/moonrise/sky) live in separate folders.

### Test and export on Linux

Run `./scripts/test.sh` for the headless gameplay suites. They use isolated saves and cover movement, ice, conversations, the festival, the full story and reloading progress. Set `GODOT` to the editor executable if it isn't on your PATH.

With the matching Godot export templates and the `zip` and `unzip` commands installed, either script below creates a portable archive in the repository root.

```sh
./ridgeline-3d/moonrise/build-linux.sh
./ridgeline-3d/moonrise/build-windows.sh
```

[Godot license](ridgeline-3d/Godot-LICENSE.txt) · [Third-party notices](ridgeline-3d/Third-party-notices.txt) · [Font licenses](ridgeline-3d/fonts)
