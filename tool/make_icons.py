"""Draws the Magma Core app icon and launch image (original art) and writes
every size Android and iOS need. Run from the project root:
    python3 tool/make_icons.py
"""
import json
import math
import os

from PIL import Image, ImageDraw, ImageFilter

S = 1024


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def radial(size, center, radius, stops):
    """RGBA radial gradient; stops = [(t, (r,g,b,a)), ...]."""
    img = Image.new("RGBA", (size, size))
    px = img.load()
    cx, cy = center
    for y in range(size):
        for x in range(size):
            t = min(1.0, math.hypot(x - cx, y - cy) / radius)
            for i in range(len(stops) - 1):
                t0, c0 = stops[i]
                t1, c1 = stops[i + 1]
                if t0 <= t <= t1:
                    px[x, y] = lerp(c0, c1, (t - t0) / (t1 - t0 or 1))
                    break
    return img


def orb(size, with_bg):
    c = size / 2
    if with_bg:
        img = radial(size, (c, size * 0.62), size * 0.85, [
            (0, (90, 26, 8, 255)), (0.55, (34, 12, 8, 255)), (1, (14, 6, 5, 255))])
    else:
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    glow = radial(size, (c, c), size * 0.48, [
        (0, (255, 194, 75, 210)), (0.6, (255, 106, 26, 90)), (1, (255, 106, 26, 0))])
    img = Image.alpha_composite(img, glow)
    d = ImageDraw.Draw(img)
    # Rays.
    for k in range(12):
        a = k * math.pi / 6 + 0.13
        r0, r1 = size * 0.25, size * 0.36
        d.line([(c + math.cos(a) * r0, c + math.sin(a) * r0),
                (c + math.cos(a) * r1, c + math.sin(a) * r1)],
               fill=(255, 230, 176, 200), width=max(2, size // 70))
    # Crust ring.
    r = size * 0.235
    d.ellipse([c - r, c - r, c + r, c + r], outline=(90, 58, 46, 255), width=max(3, size // 26))
    core = radial(size, (c - size * 0.06, c - size * 0.06), size * 0.24, [
        (0, (255, 255, 255, 255)), (0.25, (255, 194, 75, 255)),
        (0.6, (255, 106, 26, 255)), (1, (209, 42, 18, 255))])
    mask = Image.new("L", (size, size), 0)
    rr = size * 0.2
    ImageDraw.Draw(mask).ellipse([c - rr, c - rr, c + rr, c + rr], fill=255)
    img.paste(core, (0, 0), mask.filter(ImageFilter.GaussianBlur(size / 400)))
    return img


def main():
    icon = orb(S, True).convert("RGB")
    os.makedirs("assets/images", exist_ok=True)
    icon.save("assets/images/icon_1024.png")

    # iOS: every entry in the AppIcon set, no alpha channel.
    iset = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    meta = json.load(open(f"{iset}/Contents.json"))
    for im in meta["images"]:
        if "filename" not in im:
            continue
        px = round(float(im["size"].split("x")[0]) * float(im["scale"][:-1]))
        icon.resize((px, px), Image.LANCZOS).save(f"{iset}/{im['filename']}")

    # Android legacy + round launcher icons.
    for name, px in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
        out = f"android/app/src/main/res/mipmap-{name}"
        icon.resize((px, px), Image.LANCZOS).save(f"{out}/ic_launcher.png")

    # Android 8+ adaptive icon: orb foreground inside the 66/108 safe zone on
    # the dark cave background, plus a white silhouette for themed icons.
    bg = orb(432, True)
    fg_src = orb(432, False)
    for name, px in [("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)]:
        out = f"android/app/src/main/res/mipmap-{name}"
        canvas = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        inner = int(px * 0.62)
        canvas.paste(fg_src.resize((inner, inner), Image.LANCZOS), ((px - inner) // 2,) * 2)
        canvas.save(f"{out}/ic_launcher_foreground.png")
        bg.convert("RGB").resize((px, px), Image.LANCZOS).save(f"{out}/ic_launcher_background.png")
        a = canvas.split()[3].point(lambda v: 255 if v > 90 else 0)
        mono = Image.new("RGBA", (px, px), (255, 255, 255, 0))
        mono.putalpha(a)
        mono.save(f"{out}/ic_launcher_monochrome.png")
    anydpi = "android/app/src/main/res/mipmap-anydpi-v26"
    os.makedirs(anydpi, exist_ok=True)
    with open(f"{anydpi}/ic_launcher.xml", "w") as f:
        f.write("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
""")

    # Store icons.
    os.makedirs("store/android", exist_ok=True)
    os.makedirs("store/ios", exist_ok=True)
    icon.resize((512, 512), Image.LANCZOS).save("store/android/icon_512.png")
    icon.save("store/ios/app_store_icon_1024.png")

    # Launch image: the orb on transparent, drawn over the dark launch colour.
    launch = orb(512, False)
    launch.resize((160, 160), Image.LANCZOS).save("android/app/src/main/res/drawable/launch_image.png")
    lset = "ios/Runner/Assets.xcassets/LaunchImage.imageset"
    for scale, name in [(1, "LaunchImage.png"), (2, "LaunchImage@2x.png"), (3, "LaunchImage@3x.png")]:
        launch.resize((160 * scale, 160 * scale), Image.LANCZOS).save(f"{lset}/{name}")
    print("Icons written")


if __name__ == "__main__":
    main()
