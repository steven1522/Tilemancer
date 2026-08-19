# Artwork sources

Master files the asset catalogs are generated from. Edit these, not the
downsampled PNGs in `Tilemancer/Assets.xcassets`.

| File | Used for | Notes |
|---|---|---|
| `AppIcon-1024.png` | `AppIcon.appiconset` | 1024x1024, **full-bleed square, corners not rounded**. macOS 26 applies the rounded-square mask, inset and shadow itself — baking those in produces a double-rounded icon that sits smaller than its neighbors. |
| `MenuBarIcon-source.png` | `MenuBarIcon.imageset` | Flat black on transparency. Rendered as a template image, so only the alpha channel matters; macOS recolors it for light, dark and highlighted menu bars. |

To regenerate the asset catalogs after editing either file, re-run the
downsampling: the app icon is emitted at 16/32/128/256/512pt @1x and @2x, and
the menu bar icon is padded to a square and emitted at 18pt @1x and @2x.
