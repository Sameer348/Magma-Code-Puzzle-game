"""Builds captioned store screenshots (iPhone, iPad, Android phone, Android
tablet) and the Play feature graphic from the raw captures in store/raw/.
Run from the project root:  python3 tool/make_store_art.py
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

BOLD = "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"
BLACK = "/System/Library/Fonts/Supplemental/Arial Black.ttf"

# (raw iPhone file, raw iPad file, title, subtitle) in store order.
SHOTS = [
    ("02_rocks", "02_play", "Swipe to guide the magma", "It flows until something stops it"),
    ("03_gates", "03_gates", "Collect energy crystals", "Power up ancient lava gates"),
    ("04_ice", "04_ice", "Melt rock and ice", "Carve new paths through the depths"),
    ("05_vents", "05_vents", "Vents, drips & more", "New tricks in every world"),
    ("08_win", "08_win", "Activate the Core", "Earn three stars on every level"),
    ("06_worlds", "06_worlds", "100 levels, 5 worlds", "From the crust to the Earth's core"),
    ("01_home", "01_home", "Shape the Earth's Core", "Offline • No ads • No tracking"),
    ("07_levels", "07_levels", "Every level is solvable", "Relaxing puzzles, real challenge"),
]

# name, size, source set, status-bar crop (px of raw), output dir
TARGETS = [
    ("iphone_6.9", (1320, 2868), "iphone", 0, "store/ios/screenshots/iphone_6.9"),
    ("ipad_13", (2064, 2752), "ipad", 0, "store/ios/screenshots/ipad_13"),
    ("android_phone", (1080, 1920), "iphone", 140, "store/android/screenshots/phone"),
    ("android_tablet", (1600, 2560), "ipad", 70, "store/android/screenshots/tablet_10"),
]


def gradient(size, top, bottom):
    w, h = size
    g = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        g.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return g.resize(size)


def glow(img, center, radius, color, alpha):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = center
    d.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=color + (alpha,))
    layer = layer.filter(ImageFilter.GaussianBlur(radius / 2))
    return Image.alpha_composite(img, layer)


def fit_font(path, text, max_w, start):
    size = start
    while size > 10:
        f = ImageFont.truetype(path, size)
        if f.getlength(text) <= max_w:
            return f
        size -= 2
    return ImageFont.truetype(path, size)


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def compose(raw, size, title, subtitle):
    W, H = size
    bg = gradient(size, (20, 8, 6), (74, 20, 6)).convert("RGBA")
    bg = glow(bg, (W // 2, int(H * 0.95)), int(W * 0.55), (255, 90, 20), 120)
    bg = glow(bg, (int(W * 0.15), int(H * 0.08)), int(W * 0.3), (255, 170, 60), 50)
    d = ImageDraw.Draw(bg)

    tf = fit_font(BLACK, title, W * 0.88, int(W * 0.085))
    sf = fit_font(BOLD, subtitle, W * 0.85, int(W * 0.048))
    ty = int(H * 0.045)
    tw = tf.getlength(title)
    # Gold gradient title.
    tmask = Image.new("L", size, 0)
    ImageDraw.Draw(tmask).text(((W - tw) / 2, ty), title, font=tf, fill=255)
    gold = gradient(size, (255, 230, 170), (255, 120, 30)).convert("RGBA")
    bg.paste(gold, (0, 0), tmask)
    th = tf.getbbox(title)[3]
    sy = ty + th + int(H * 0.012)
    d.text(((W - sf.getlength(subtitle)) / 2, sy), subtitle, font=sf, fill=(255, 238, 225))
    top = sy + sf.getbbox(subtitle)[3] + int(H * 0.035)

    # Screenshot card.
    avail_h = H - top - int(H * 0.03)
    avail_w = W * 0.86
    scale = min(avail_w / raw.width, avail_h / raw.height)
    shot = raw.resize((int(raw.width * scale), int(raw.height * scale)), Image.LANCZOS)
    radius = int(shot.width * 0.06)
    x = (W - shot.width) // 2
    shadow = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [x - 6, top - 6, x + shot.width + 6, top + shot.height + 6], radius + 6, fill=(255, 110, 30, 140))
    bg = Image.alpha_composite(bg, shadow.filter(ImageFilter.GaussianBlur(W * 0.02)))
    bg.alpha_composite(rounded(shot, radius), (x, top))
    ImageDraw.Draw(bg).rounded_rectangle(
        [x, top, x + shot.width - 1, top + shot.height - 1], radius, outline=(255, 180, 110), width=max(2, W // 400))
    return bg.convert("RGB")


def feature_graphic():
    W, H = 1024, 500
    bg = gradient((W, H), (18, 7, 5), (70, 18, 6)).convert("RGBA")
    bg = glow(bg, (250, 250), 260, (255, 110, 30), 110)
    icon = Image.open("assets/images/icon_1024.png").convert("RGBA")
    orb = icon.resize((330, 330), Image.LANCZOS)
    bg.alpha_composite(rounded(orb, 70), (70, 85))
    d = ImageDraw.Draw(bg)
    tf = ImageFont.truetype(BLACK, 66)
    title = "MAGMA CORE"
    tmask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(tmask).text((440, 120), title, font=tf, fill=255)
    gold = gradient((W, H), (255, 230, 170), (255, 110, 30)).convert("RGBA")
    bg.paste(gold, (0, 0), tmask)
    sf = ImageFont.truetype(BOLD, 34)
    d.text((444, 215), "Shape the Earth's Core", font=sf, fill=(255, 238, 225))
    pf = ImageFont.truetype(BOLD, 24)
    d.text((444, 285), "100 levels • 5 worlds • Offline", font=pf, fill=(255, 190, 140))
    d.text((444, 325), "No ads • No tracking", font=pf, fill=(255, 190, 140))
    out = "store/android/feature_graphic_1024x500.png"
    bg.convert("RGB").save(out)
    print("Feature graphic:", out)


def main():
    for name, size, src, crop_top, out in TARGETS:
        os.makedirs(out, exist_ok=True)
        for i, (iph, ipd, title, sub) in enumerate(SHOTS, 1):
            raw = Image.open(f"store/raw/{src}/{iph if src == 'iphone' else ipd}.png").convert("RGB")
            if crop_top:
                raw = raw.crop((0, crop_top, raw.width, raw.height))
            compose(raw, size, title, sub).save(f"{out}/{i:02d}.png")
        print(name, size, "->", out)
    feature_graphic()


if __name__ == "__main__":
    main()
