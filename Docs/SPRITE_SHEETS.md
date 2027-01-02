# Sprite sheets

A sprite sheet is an image that contains many sprites, with a JSON file that describes them. Drawing sprites
from the same sheet is faster than drawing them from separate images.

Mangos2d includes `pack-sprites`, a command that packs a folder of images into a sprite sheet. It runs on macOS.

## Packing a folder

Run it from the folder of your game's `Package.swift`:

```bash
swift run -c release pack-sprites AssetSources/Game --scales 2,3 --output Assets/Sheets
```

This writes `Game@2x.json`, `Game@2x.png`, `Game@3x.json` and `Game@3x.png` in `Assets/Sheets`.

| Option | Meaning | Default |
| --- | --- | --- |
| `--scales <list>` | The scales to make. | `1` |
| `--output <folder>` | Where to write the sprite sheets. | Next to the folder of images |
| `--format <format>` | The format of the sheets: `png`, `png8` or `webp`. See [Choosing a format](#choosing-a-format). | `png` |
| `--max-size <size>` | The maximum width and height of a sheet, in pixels. | `4096` |

- **Scales:** draw the images for the largest scale. The others are shrunk from them. Files for scale 1 have no
  suffix.
- **Images:** PNG, JPEG, BMP, GIF, TGA and QOI files are packed, including those in subfolders. Other files are
  ignored, with a message.

## Choosing a format

| | `png` | `png8` | `webp` |
| --- | --- | --- | --- |
| Colours | Exact | At most 256 for each sheet | Small changes |
| File size | Large | Several times smaller | Several times smaller |
| Memory | 4 bytes per pixel | 1 byte per pixel | 4 bytes per pixel |
| Needs | Nothing | Nothing | A command on your Mac, and more libraries on Android: see [WebP images](WEBP.md) |

- Start with **`png8`**: it's enough for most sprites.
- Use **`webp`** for sheets where you can see grain or bands, such as large skies. As the 256 colours are shared by the
  whole sheet, you can also move some images to another folder.
- Use **`png`** when every pixel must be exact. It's also better for sprites with hard edges that you scale or rotate:
  with `png8`, all the transparent pixels have the same hidden colour, which can make those edges slightly darker.

The format is for the whole folder. To use several in a game, run the command once for each folder. When you change the
format of a folder, the images in the old format are replaced.

## Loading it

Use the path without a scale. Mangos2d picks the right one for the display:

```swift
try SpriteFrameCache.shared.addSpriteFrames(fromSheetAtPath: "Assets/Sheets/Game.json")
let player = SpriteNode(spriteFrameNamed: "Player")
let button = SpriteNode(spriteFrameNamed: "Buttons/Play")
```

A sprite frame is named after the path of its image in the folder, without the extension: `Buttons/Play.png`
becomes `Buttons/Play`.

## Good to know

- **Several sheets:** if the sprites don't fit in one sheet, the others are called `Game-1@2x.json`,
  `Game-2@2x.json` and so on. Keep loading `Game.json`: it loads them too.
- **Transparent borders** are removed to save space. Sprites keep their size and position in the game.
- **Identical sprites** are stored once to save space, even if their transparent borders differ. Each keeps its own
  name. The command shows a warning with their names, as one may be a copy that you don't need.
- **Edges:** the pixels at the edge of each sprite are repeated once around it, so that no thin lines appear
  between tiles. An image must therefore be at least 2 pixels smaller than the maximum size.
- **Sizes that don't divide well:** sizes are rounded to whole pixels. A 100-pixel image at `@3x` becomes 67
  pixels at `@2x`, so it's slightly larger in the game (33.5 instead of 33.3). To avoid this, use sizes that are
  multiples of the largest scale.
