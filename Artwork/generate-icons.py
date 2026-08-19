#!/usr/bin/env python3
"""Regenerate Tilemancer's asset catalogs from the master art in this folder.

    python3 Artwork/generate-icons.py

Requires Pillow (`pip3 install Pillow`). Run this after editing either master
file; the PNGs under Tilemancer/Assets.xcassets are generated and should not be
hand-edited.
"""

import json
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "Artwork")
ASSETS = os.path.join(ROOT, "Tilemancer", "Assets.xcassets")

# macOS wants this ladder; Xcode compiles it into Assets.car.
APP_ICON_POINTS = [16, 32, 128, 256, 512]
# The menu bar is 22pt tall, so 18pt is the conventional ceiling for a status item.
MENU_BAR_POINTS = 18


def reset(folder):
    os.makedirs(folder, exist_ok=True)
    for name in os.listdir(folder):
        if name.endswith(".png"):
            os.remove(os.path.join(folder, name))


def write_contents(folder, payload):
    payload["info"] = {"author": "xcode", "version": 1}
    with open(os.path.join(folder, "Contents.json"), "w") as handle:
        json.dump(payload, handle, indent=2)
        handle.write("\n")


def build_app_icon():
    """Full-bleed square at every size.

    The corners are deliberately left square. macOS 26 masks app icons into the
    standard rounded square and applies the inset and shadow itself, so baking
    a rounded rect into the art double-rounds it and renders it undersized next
    to other icons.
    """
    source = Image.open(os.path.join(ART, "AppIcon-1024.png")).convert("RGBA")
    if source.width != source.height:
        raise SystemExit(f"app icon must be square, got {source.width}x{source.height}")

    folder = os.path.join(ASSETS, "AppIcon.appiconset")
    reset(folder)

    images = []
    for points in APP_ICON_POINTS:
        for scale in (1, 2):
            name = f"icon_{points}x{points}{'@2x' if scale == 2 else ''}.png"
            pixels = points * scale
            source.resize((pixels, pixels), Image.LANCZOS).save(os.path.join(folder, name))
            images.append({"filename": name, "idiom": "mac",
                           "scale": f"{scale}x", "size": f"{points}x{points}"})

    write_contents(folder, {"images": images})
    print(f"AppIcon.appiconset: {len(images)} images from {source.width}px master")


def build_menu_bar_icon():
    """18pt template image, padded to square so the aspect never distorts.

    The whole canvas is scaled, not the glyph's bounding box, so transparent
    margin in the master is preserved — that margin is how you make the icon
    render smaller in the menu bar.
    """
    source = Image.open(os.path.join(ART, "MenuBarIcon-source.png")).convert("RGBA")
    side = max(source.size)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(source, ((side - source.width) // 2, (side - source.height) // 2))

    folder = os.path.join(ASSETS, "MenuBarIcon.imageset")
    reset(folder)

    images = []
    for scale in (1, 2):
        name = f"menubar{'@2x' if scale == 2 else ''}.png"
        pixels = MENU_BAR_POINTS * scale
        square.resize((pixels, pixels), Image.LANCZOS).save(os.path.join(folder, name))
        images.append({"filename": name, "idiom": "mac", "scale": f"{scale}x"})

    # Template rendering: macOS uses the alpha channel only and recolors the
    # icon for light, dark and highlighted menu bars.
    write_contents(folder, {"images": images,
                            "properties": {"template-rendering-intent": "template"}})

    bbox = source.getchannel("A").getbbox()
    fill = 100 * (bbox[2] - bbox[0]) / side
    print(f"MenuBarIcon.imageset: {MENU_BAR_POINTS}pt @1x/@2x, "
          f"glyph fills {fill:.0f}% of the {side}px square")


if __name__ == "__main__":
    build_app_icon()
    build_menu_bar_icon()
