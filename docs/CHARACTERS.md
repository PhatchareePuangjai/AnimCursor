# Make a character

If you have one picture, you don't need this page. Drop the PNG or GIF on **Settings > Characters**.

To draw separate animations, make a folder whose name ends in `.animcursor`:

```
Pixel.animcursor/
  pack.json
  idle.png
  walk.gif
```

This is a complete `pack.json`:

```json
{
  "format": 1,
  "name": "Pixel the dog",
  "author": "Your name",
  "license": "CC0-1.0",
  "flips": true,
  "animations": {
    "idle": { "file": "idle.png", "frames": 24, "columns": 6, "fps": 12 },
    "walk": { "file": "walk.gif" }
  }
}
```

## Fields

| Field | Required | Meaning |
|---|---|---|
| `format` | Yes | Always `1`. |
| `name` | Yes | The name in the menu. |
| `author`, `license` | No | Credit and terms for people who share your character. |
| `flips` | No | If `true`, the character hops and faces the other way when it walks left. Draw it so that it faces right. The default is `false`. |
| `animations` | Yes | One entry for each mood that you draw. |

## Moods

Only `idle` is required. For a mood that you leave out, the app uses `idle` and adds its own motion.

| Mood | When it plays |
|---|---|
| `idle` | The character stands still. |
| `walk` | The character follows the pointer. Faster walking plays it faster. |
| `press` | You click. It plays once, for up to 0.4 seconds. |
| `wave` | You right-click. |
| `drag` | You hold the button. |
| `scroll` | You scroll. |
| `sleep` | Nothing has happened for a while. |
| `dizzy` | You shake the pointer from side to side. |

## Animation files

| Field | Meaning |
|---|---|
| `file` | The name of an image in the folder. |
| `frames` | The number of frames in a sprite sheet. Leave it out for a still image, GIF or animated PNG. |
| `columns` | The number of cells in each row. Leave it out if one row holds one view. |
| `fps` | Frames per second, from 1 to 120. The default is 24 for a sheet, or the file's own speed for a GIF. |
| `directions` | The number of views in a sheet: 1, 4 or 8. The default is 1. |

A sheet is a grid of equal cells, read from left to right and then from top to bottom.

## Draw every direction

With `directions`, the character turns instead of flipping. Put all frames of the first view in the sheet, then all frames of the next view:

| View | With 8 directions | With 4 directions |
|---|---|---|
| 1 | Right | Right |
| 2 | Front right | Toward the viewer |
| 3 | Toward the viewer | Left |
| 4 | Front left | Away |
| 5 | Left | |
| 6 | Back left | |
| 7 | Away | |
| 8 | Back right | |

`frames` counts one view. A sheet with `"frames": 12` and `"directions": 8` has 96 cells.

[Examples/Snowy.animcursor](../Examples/Snowy.animcursor) uses eight directions.

## Tips

- Draw each frame at 256 × 256 pixels or larger. This stays sharp at most sizes on a Retina display.
- Stand the character on the bottom edge of the cell. The app puts that edge on the ground.
- Use the same cell size for every mood. Otherwise the character changes size when the mood changes.
- Leave a few transparent pixels between cells, so that frames do not bleed into each other.
- Make the last frame lead back into the first. All moods except `press` loop.
- A sheet can be up to 16384 pixels on each side. A GIF can have up to 300 frames.

## Test and share

Drop the folder on **Settings > Characters**. If something is wrong, the app tells you which field to fix. To test a change, drop the folder again. The new copy replaces the old one.

To share the character, compress the folder to a `.zip` file.
