"""The Buff Up Forever logo, in the Forever addons' family style: BUFF UP above, a glowing blue medallion with a
gold-rimmed shield and an emerald arrow rising out of it, FOREVER below. Drawn entirely in code; no other image is used.
Method and sizes as in PortalForever/tools/make_logo.py.

    python tools/make_logo.py

Output:
    media/BuffUpForever_logo.png       800x800, with the title
    media/BuffUpForever_logo-400.png   400x400
    BuffUpForever/Media/Logo.tga       128x128 game icon (the emblem only): window, addon list
    media/icon_preview.png             the icon at twice its size
"""
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, "media")
S = 4                       # the 400 px design is drawn at 1600
W = 400 * S
FONTS = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")
CX, CY, R = 200, 206, 104   # the emblem's middle and radius (at 400)


def P(v):
    return v * S


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), P(size))


def solid(color):
    return Image.new("RGB", (W, W), color)


def vgrad(stops, top, bottom):
    """A vertical gradient from top to bottom; the end colours outside."""
    img = Image.new("RGB", (1, W))
    for y in range(W):
        t = 0.0 if y <= top else 1.0 if y >= bottom else (y - top) / (bottom - top)
        for i in range(len(stops) - 1):
            p0, c0 = stops[i]
            p1, c1 = stops[i + 1]
            if p0 <= t <= p1:
                k = (t - p0) / (p1 - p0) if p1 > p0 else 0
                img.putpixel((0, y), tuple(round(a + (b - a) * k) for a, b in zip(c0, c1)))
                break
    return img.resize((W, W), Image.NEAREST)


def radial(center, radius, inner, outer, power=1.0):
    small = 256
    img = Image.new("RGB", (small, small))
    px = img.load()
    cx, cy, rr = center[0] / 400 * small, center[1] / 400 * small, radius / 400 * small
    for y in range(small):
        for x in range(small):
            t = min(1.0, math.hypot(x - cx, y - cy) / rr) ** power
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(inner, outer))
    return img.resize((W, W), Image.BICUBIC)


def circle(r, cx=CX, cy=CY):
    m = Image.new("L", (W, W), 0)
    ImageDraw.Draw(m).ellipse((P(cx - r), P(cy - r), P(cx + r), P(cy + r)), fill=255)
    return m


def ring(r_out, r_in, cx=CX, cy=CY):
    return ImageChops.subtract(circle(r_out, cx, cy), circle(r_in, cx, cy))


def grow(mask, px):
    return mask.filter(ImageFilter.GaussianBlur(P(px) / 2)).point(lambda v: 255 if v > 24 else 0) \
        .filter(ImageFilter.GaussianBlur(S / 2))


def blur(mask, px):
    return mask.filter(ImageFilter.GaussianBlur(P(px)))


def put(base, mask, fill, opacity=255):
    if opacity < 255:
        mask = mask.point(lambda v: v * opacity // 255)
    base.paste(fill if isinstance(fill, Image.Image) else solid(fill), (0, 0), mask)


def glow(base, mask, color, strength=1.0):
    """Adds light (screen blending)."""
    layer = Image.new("RGB", (W, W), (0, 0, 0))
    layer.paste(solid(color), (0, 0), mask.point(lambda v: min(255, int(v * strength))))
    return ImageChops.screen(base, layer)


def drop_shadow(base, mask, dy=4, size=5, opacity=190):
    sh = ImageChops.offset(blur(mask, size), 0, round(P(dy)))
    put(base, sh, (0, 0, 0), opacity)


def polygon(points):
    m = Image.new("L", (W, W), 0)
    ImageDraw.Draw(m).polygon([(P(x), P(y)) for x, y in points], fill=255)
    return m


# ---------------- the background ----------------
img = radial((200, 190), 300, (40, 36, 48), (6, 6, 9), power=1.2)
img = glow(img, blur(circle(R + 30), 26), (20, 70, 150), 0.55)

# ---------------- the medallion (as the other Forever addons') ----------------
drop_shadow(img, circle(R + 2), dy=6, size=8, opacity=200)
img = glow(img, blur(ring(R + 6, R - 8), 7), (80, 180, 255), 1.0)
put(img, circle(R + 1), (10, 18, 34))
put(img, ring(R + 1, R - 2), vgrad([(0, (255, 238, 176)), (1, (140, 92, 26))], P(CY - R), P(CY + R)))
put(img, ring(R - 2, R - 15), vgrad([(0, (200, 236, 255)), (0.4, (92, 160, 236)), (1, (22, 52, 118))],
                                    P(CY - R), P(CY + R)))
img = glow(img, blur(ring(R - 4, R - 13), 2), (90, 190, 255), 0.6)
dots = Image.new("L", (W, W), 0)
dd = ImageDraw.Draw(dots)
for i in range(16):
    a = math.radians(i * 22.5)
    x, y = CX + (R - 8.5) * math.cos(a), CY + (R - 8.5) * math.sin(a)
    big = 3.4 if i % 4 == 0 else 2.2
    dd.polygon([(P(x + big * math.cos(a)), P(y + big * math.sin(a))),
                (P(x - big * 0.6 * math.sin(a)), P(y + big * 0.6 * math.cos(a))),
                (P(x - big * math.cos(a)), P(y - big * math.sin(a))),
                (P(x + big * 0.6 * math.sin(a)), P(y - big * 0.6 * math.cos(a)))], fill=255)
put(img, grow(dots, 1), (40, 24, 6))
put(img, dots, vgrad([(0, (255, 240, 180)), (1, (196, 140, 50))], P(CY - R), P(CY + R)))
put(img, ring(R - 15, R - 19), vgrad([(0, (255, 236, 170)), (1, (150, 100, 30))], P(CY - R), P(CY + R)))
put(img, circle(R - 19), radial((CX, CY - 18), R - 10, (70, 160, 255), (8, 28, 84), power=0.9))
img = glow(img, blur(ring(R - 19, R - 27), 3), (110, 200, 255), 0.75)

# rays of light behind the shield, inside the disc
rays = Image.new("L", (W, W), 0)
rd = ImageDraw.Draw(rays)
for i in range(14):
    a = math.radians(-90 + i * 360 / 14)
    wide = math.radians(5)
    rd.polygon([(P(CX), P(CY - 4)), (P(CX + 120 * math.cos(a - wide)), P(CY - 4 + 120 * math.sin(a - wide))),
                (P(CX + 120 * math.cos(a + wide)), P(CY - 4 + 120 * math.sin(a + wide)))], fill=255)
img = glow(img, ImageChops.multiply(blur(rays, 2), circle(R - 20)), (150, 210, 255), 0.38)


# ---------------- the shield ----------------
def shield(grow_by=0.0):
    """A heater shield: a top edge with a small point in the middle, sides that curve down to a tip."""
    w, top, tip = 54 + grow_by, 146 - grow_by, 288 + grow_by * 1.25
    pts = [(CX, top - 7), (CX + w * 0.5, top + 3), (CX + w, top - 1)]
    for k in range(0, 21):                                   # the right side
        t = k / 20
        y = top + 46 + (tip - top - 46) * t
        pts.append((CX + w * math.cos(t * math.pi / 2) ** 0.82, y))
    pts += [(2 * CX - x, y) for x, y in reversed(pts[1:])]   # the left one mirrored
    return polygon(pts)


body = shield()
gold = vgrad([(0, (255, 236, 166)), (0.5, (226, 168, 66)), (1, (132, 84, 22))], P(138), P(294))
img = glow(img, blur(shield(6), 9), (120, 200, 255), 0.7)
drop_shadow(img, shield(5), dy=4, size=5, opacity=220)
put(img, shield(8), (40, 24, 6))
put(img, shield(6.4), gold)
put(img, shield(0.8), (30, 18, 6))
put(img, body, vgrad([(0, (54, 92, 176)), (0.55, (26, 48, 118)), (1, (12, 20, 60))], P(140), P(288)))
right = Image.new("L", (W, W), 0)
ImageDraw.Draw(right).rectangle((P(CX), 0, W, W), fill=255)
put(img, ImageChops.multiply(body, right), (0, 0, 0), 60)     # its right half in the shade
img = glow(img, blur(ImageChops.subtract(body, shield(-4)), 1.6), (120, 190, 255), 0.55)
rim = ImageChops.subtract(shield(6.4), ImageChops.offset(shield(6.4), 0, round(P(1.8))))
put(img, rim, (255, 255, 236), 170)


# ---------------- the arrow rising out of it ----------------
def arrow(top, head, wide, stem, bottom, notch=10):
    return polygon([(CX, top), (CX + wide, top + head), (CX + stem, top + head - notch), (CX + stem, bottom),
                    (CX, bottom - 9), (CX - stem, bottom), (CX - stem, top + head - notch), (CX - wide, top + head)])


up = arrow(116, 70, 52, 19, 262)
img = glow(img, blur(grow(up, 6), 9), (70, 255, 130), 0.85)
drop_shadow(img, grow(up, 5), dy=4, size=4, opacity=230)
put(img, grow(up, 6), (36, 22, 6))
put(img, grow(up, 4.4), vgrad([(0, (255, 240, 176)), (1, (150, 98, 28))], P(112), P(266)))
put(img, grow(up, 1.4), (6, 44, 22))
put(img, up, vgrad([(0, (226, 255, 200)), (0.3, (104, 236, 120)), (0.62, (28, 170, 84)), (1, (8, 92, 56))], P(118), P(262)))
left = ImageChops.multiply(up, ImageChops.invert(right))
put(img, left, (255, 255, 255), 38)                           # its left half lit
shine = ImageChops.subtract(up, ImageChops.offset(up, 0, round(P(2))))
put(img, shine, (255, 255, 255), 190)

# sparkles
spark = Image.new("L", (W, W), 0)
sd = ImageDraw.Draw(spark)
for (x, y, r) in [(138, 170, 1.6), (266, 176, 1.4), (146, 244, 1.2), (256, 248, 1.6), (130, 208, 1.0), (271, 214, 1.0)]:
    sd.ellipse((P(x - r), P(y - r), P(x + r), P(y + r)), fill=255)
img = glow(img, blur(spark, 1.5), (190, 255, 220), 1.6)
img = glow(img, spark, (255, 255, 255), 1.0)
star = Image.new("L", (W, W), 0)                              # a four-armed glint on the arrow's tip
st = ImageDraw.Draw(star)
sx, sy = CX, 128
st.polygon([(P(sx), P(sy - 15)), (P(sx + 2), P(sy)), (P(sx), P(sy + 15)), (P(sx - 2), P(sy))], fill=255)
st.polygon([(P(sx - 15), P(sy)), (P(sx), P(sy - 2)), (P(sx + 15), P(sy)), (P(sx), P(sy + 2))], fill=255)
img = glow(img, blur(star, 2), (210, 255, 220), 1.0)
img = glow(img, star, (255, 255, 255), 0.9)

emblem = img.copy()          # without the titles, for the game icon

# ---------------- the titles (as the other Forever addons') ----------------
TITLE_FONT = "FELIXTI.TTF"  # Felix Titling
WEIGHT = 1.2
SPACING = 3


def title(base, word, baseline, big, small, max_width=372):
    """Capitals, the first of each word a bit larger; gold with a dark edge and a shadow."""
    stroke = round(P(WEIGHT))
    first = [i == 0 or word[i - 1] == " " for i in range(len(word))]
    while True:
        fb, fs = font(TITLE_FONT, big), font(TITLE_FONT, small)
        width = sum((fb if first[i] else fs).getlength(ch) for i, ch in enumerate(word)) + P(SPACING) * (len(word) - 1) + 2 * stroke
        if width <= P(max_width):
            break
        big, small = big * 0.97, small * 0.97
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    x = (W - width) / 2 + stroke
    for i, ch in enumerate(word):
        f = fb if first[i] else fs
        d.text((x, P(baseline)), ch, font=f, fill=255, anchor="ls", stroke_width=stroke, stroke_fill=255)
        x += f.getlength(ch) + P(SPACING)
    cap_top = P(baseline) + fb.getbbox(word[0], anchor="ls")[1]
    outer = grow(m, 5)
    drop_shadow(base, outer, dy=4, size=4, opacity=230)
    put(base, outer, (26, 14, 4))
    put(base, grow(m, 2.2), vgrad([(0, (255, 226, 140)), (1, (120, 74, 18))], cap_top, P(baseline)))
    fill = vgrad([(0, (255, 252, 226)), (0.42, (250, 214, 110)), (0.55, (214, 156, 52)), (1, (150, 90, 22))],
                 cap_top, P(baseline))
    put(base, m, fill)
    top_light = ImageChops.subtract(m, ImageChops.offset(m, 0, round(P(1.6))))
    put(base, top_light, (255, 255, 240), 150)


title(img, "BUFF UP", 92, 58, 50)
title(img, "FOREVER", 362, 62, 54)

os.makedirs(MEDIA, exist_ok=True)
img.resize((800, 800), Image.LANCZOS).save(os.path.join(MEDIA, "BuffUpForever_logo.png"), optimize=True)
img.resize((400, 400), Image.LANCZOS).save(os.path.join(MEDIA, "BuffUpForever_logo-400.png"), optimize=True)


# ---------------- the game icon ----------------
def write_tga(path, image):
    """32 bit, uncompressed, top left first (0x28), BGRA: what the game reads."""
    rgba = image.convert("RGBA")
    w, h = rgba.size
    header = bytearray(18)
    header[2] = 2
    header[12:14] = w.to_bytes(2, "little")
    header[14:16] = h.to_bytes(2, "little")
    header[16] = 32
    header[17] = 0x28
    r, g, b, a = rgba.split()
    with open(path, "wb") as f:
        f.write(bytes(header) + Image.merge("RGBA", (b, g, r, a)).tobytes())


half = R + 16                # the emblem and its light fill the square
box = tuple(round(P(v)) for v in (CX - half, CY - half - 4, CX + half, CY + half - 4))
icon = emblem.crop(box).resize((128, 128), Image.LANCZOS)
os.makedirs(os.path.join(ROOT, "BuffUpForever", "Media"), exist_ok=True)
write_tga(os.path.join(ROOT, "BuffUpForever", "Media", "Logo.tga"), icon)
icon.resize((256, 256), Image.NEAREST).save(os.path.join(MEDIA, "icon_preview.png"))
print("ok")
