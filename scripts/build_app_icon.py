#!/usr/bin/env python3
"""Generate HarmonyOS layered app icon and splash icon from docs/design/appicon.png.

Outputs:
  AppScope/resources/base/media/{background,foreground}.png
  entry/src/main/resources/base/media/{background,foreground,startIcon}.png
"""
import pathlib
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "docs" / "design" / "appicon.png"
BG_COLOR = (249, 245, 233)  # #F9F5E9


def fit(img, max_side):
    scale = min(max_side / img.width, max_side / img.height)
    return img.resize((round(img.width * scale), round(img.height * scale)), Image.LANCZOS)


def build():
    src = Image.open(SOURCE).convert("RGBA")
    w, h = src.size
    px = src.load()
    rgba = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out = rgba.load()
    min_x, min_y, max_x, max_y = w, h, 0, 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            dist = max(abs(r - BG_COLOR[0]), abs(g - BG_COLOR[1]), abs(b - BG_COLOR[2]))
            if dist <= 10:
                alpha = 0
            elif dist >= 34:
                alpha = 255
            else:
                alpha = round((dist - 10) / 24 * 255)
            if alpha > 0:
                out[x, y] = (r, g, b, alpha)
                if alpha > 24:
                    min_x = min(min_x, x)
                    min_y = min(min_y, y)
                    max_x = max(max_x, x)
                    max_y = max(max_y, y)
    art = rgba.crop((min_x, min_y, max_x + 1, max_y + 1))

    fg = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    art_big = fit(art, 600)
    fg.alpha_composite(art_big, ((1024 - art_big.width) // 2, (1024 - art_big.height) // 2))

    bg = Image.new("RGBA", (1024, 1024), (*BG_COLOR, 255))

    start = Image.new("RGBA", (144, 144), (0, 0, 0, 0))
    draw = ImageDraw.Draw(start)
    draw.rounded_rectangle([0, 0, 143, 143], radius=30, fill=(*BG_COLOR, 255))
    art_small = fit(art, 102)
    start.alpha_composite(art_small, ((144 - art_small.width) // 2, (144 - art_small.height) // 2))

    targets = [
        (ROOT / "AppScope/resources/base/media/background.png", bg),
        (ROOT / "AppScope/resources/base/media/foreground.png", fg),
        (ROOT / "entry/src/main/resources/base/media/background.png", bg),
        (ROOT / "entry/src/main/resources/base/media/foreground.png", fg),
        (ROOT / "entry/src/main/resources/base/media/startIcon.png", start),
    ]
    for path, img in targets:
        path.parent.mkdir(parents=True, exist_ok=True)
        img.save(path, format="PNG", optimize=True)
        print("saved", path.relative_to(ROOT), img.size, path.stat().st_size)


if __name__ == "__main__":
    build()
