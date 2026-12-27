"""Pictures of the addon's window, drawn from the addon's own code: no group of real players is needed, nor a character of
every class.

    python tools/gallery/windows.py   -> media/shot_who.png, shot_who_group.png, shot_rescue.png (the READMEs)
                                         src/win_<tab>.png (the same without the title, and the other tabs: the cards)

windows.lua opens the window in the fake game of tools/test and prints where each thing is and what it shows; here that
is drawn with the game's own icons, bars, buttons, column headers and font (game_art.py) into the empty window of a screenshot
(src/win_who_empty.png, kept in the repo). These are illustrations: say so where they are shown.
"""
import io
import json
import os
import re
import subprocess
import sys

sys.dont_write_bytecode = True
from PIL import Image, ImageDraw, ImageEnhance, ImageFont

import game_art

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(HERE, "src")
K = 2  # drawn at twice the screenshot's size
UNIT = 1.125 * K  # pixels for one of the window's units, at the screenshot's UI scale
PAGE = (28.2 * K, 120.3 * K)  # the page's top left corner in the screenshot
PAGE_SIZE = (566, 380)  # Window.lua: W - 44, H - 120
TABS_Y = 74  # the cards start here: under the title
# How big each font is in units, and how far down from the top of its line the letters stand (from the screenshots)
FONT = {"NumberFontNormalSmall": (11.3, 9.6), "GameFontNormal": (12.35, 10.3), "GameFontHighlight": (12.35, 10.3), "GameFontNormalSmall": (10.3, 8.6), "GameFontHighlightSmall": (10.3, 8.6)}
COLOR = {"GameFontNormal": (255, 209, 0), "GameFontNormalSmall": (255, 209, 0)}
LAYER = {"BACKGROUND": 0, "BORDER": 1, "ARTWORK": 2, "OVERLAY": 3}  # (HIGHLIGHT: only under the mouse)


def scenes():
    """{"alone": [region, ...]}, as the fake game's window shows them"""
    out = subprocess.run(["node", "sim.js", "../../BuffUpForever", "../gallery/windows.lua"], cwd=os.path.join(ROOT, "tools", "test"),
                         capture_output=True, check=False)
    text = out.stdout.decode("utf-8")
    if out.returncode:
        sys.exit(text[-2000:] + out.stderr.decode("utf-8", "replace"))
    found = {}
    for line in text.splitlines():
        if line.startswith("@"):
            r = json.loads(line[1:])
            found.setdefault(r["scene"], []).append(r)
    return found


CASC = None


def art(tex):
    """A texture of the game by the name the window gave it: "i<spell>", "item<item>", a path. Kept in src/_*.png."""
    global CASC
    m = re.fullmatch(r"(i|item)(\d+)", tex)
    if tex == "136000":  # (Well Fed, as the fake game names it)
        m = re.fullmatch(r"(i|item)(\d+)", "i19705")
    if m:
        name = "_" + m.group(0)
        ids = {name: int(m.group(2))}
        game_art.save(ids if m.group(1) == "i" else {}, ids if m.group(1) == "item" else {}, {})
    else:
        name = "_" + re.sub(r"\W+", "_", tex.split("\\")[-1])
        if not os.path.exists(os.path.join(SRC, name + ".png")):
            CASC = CASC or game_art.Casc("wowf")
            game_art.picture(CASC.get(tex + ".blp")).save(os.path.join(SRC, name + ".png"))
    return Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")


def parts(s, color):
    """"|cffff7d0aDruid|r, you" -> [("Druid", (255, 125, 10)), (", you", color)]"""
    out, now = [], color
    for bit in re.split(r"(\|cff[0-9a-fA-F]{6}|\|r)", s):
        if bit.startswith("|cff"):
            now = tuple(int(bit[i:i + 2], 16) for i in (4, 6, 8))
        elif bit == "|r":
            now = color
        elif bit:
            out.append((bit, now))
    return out


TABS = ("Buffs", "Items", "Who has what", "Look", "General", "Rescue")


def empty(chosen):
    """The empty window with its six tabs. The screenshot is older than the sixth: each tab is one of its two kinds of tab
    (chosen, not chosen) with the name taken off, and the name written again."""
    im = Image.open(os.path.join(SRC, "win_who_empty.png")).convert("RGBA")
    bar = im.crop((560, 76, 664, 111))  # (the strip beside the tabs)
    blank = {}
    for kind, box, names in ((True, (248, 76, 351, 111), (257, 342)), (False, (353, 76, 456, 111), (386, 421))):
        tab = im.crop(box)
        a, b = names[0] - box[0], names[1] - box[0]
        for y in range(8, 25):  # (the name's rows: from the pixels left of it to those right of it)
            l, r = (tab.crop((x, y, x + 3, y + 1)).resize((1, 1), Image.BOX).getpixel((0, 0)) for x in (a - 4, b + 1))
            for x in range(a, b):
                tab.putpixel((x, y), tuple(round(p + (q - p) * (x - a) / (b - a)) for p, q in zip(l, r)))
        blank[kind] = tab
    for i in range(len(TABS)):
        x = round(38.5 + 104.6 * i)
        im.paste(bar, (x, 76))
        im.paste(blank[i == chosen], (x, 76))
    im = im.resize((im.width * K, im.height * K), Image.LANCZOS)
    f = ImageFont.truetype(os.path.join(SRC, "_name.ttf"), 11.6 * K)
    d = ImageDraw.Draw(im)
    for i, s in enumerate(TABS):
        x, y = (round(38.5 + 104.6 * i) + 51.5) * K, (95.5 if i == chosen else 98.5) * K
        d.text((x + K, y + K), s, font=f, fill=(0, 0, 0), anchor="ms")
        d.text((x, y), s, font=f, fill=(255, 255, 255) if i == chosen else (255, 209, 0), anchor="ms")
    return im


class Window:
    def __init__(self, regions, tab=2):
        self.im = empty(tab)
        self.by = {r["id"]: r for r in regions}
        self.page = regions[0]["id"]
        self.kids = {}
        for r in regions[1:]:
            self.kids.setdefault(r["parent"], []).append(r)
        self.rects = {self.page: (0, 0) + PAGE_SIZE}
        self.draw(regions[0])

    def font(self, r):
        return ImageFont.truetype(os.path.join(SRC, "_number.ttf" if r["font"].startswith("Number") else "_name.ttf"), FONT[r["font"]][0] * UNIT)

    def lines(self, r):
        """The text as it stands on the screen: cut to its width, or wrapped"""
        f, s, w = self.font(r), r.get("text") or "", r.get("w")
        plain = lambda t: re.sub(r"\|cff[0-9a-fA-F]{6}|\|r", "", t)
        if not w or f.getlength(plain(s)) <= w * UNIT:
            return [s]
        if r.get("nowrap"):
            while s and f.getlength(plain(s) + "...") > w * UNIT:
                s = s[:-1]
            return [s + "..."]
        out = [""]
        for word in s.split(" "):
            if f.getlength(plain(out[-1] + " " + word)) > w * UNIT and out[-1]:
                out.append(word)
            else:
                out[-1] = (out[-1] + " " + word).strip()
        return out

    def rect(self, rid):
        """Left, top, right, bottom in units, from the page's corner: one point and a size, or two points"""
        if rid in self.rects:
            return self.rects[rid]
        r = self.by.get(rid)
        if r is None or not r["pts"]:
            return None
        w, h = r.get("w"), r.get("h")
        if r.get("fs"):
            lines = self.lines(r)
            w = w or max(self.font(r).getlength(re.sub(r"\|cff[0-9a-fA-F]{6}|\|r", "", s)) for s in lines) / UNIT
            h = FONT[r["font"]][0] * len(lines)
        x, y = {}, {}
        for p, rel, rp, dx, dy in r["pts"]:
            l, t, rr, b = self.rect(rel)
            x["l" if "LEFT" in p else "r" if "RIGHT" in p else "c"] = (l if "LEFT" in rp else rr if "RIGHT" in rp else (l + rr) / 2) + dx
            y["l" if "TOP" in p else "r" if "BOTTOM" in p else "c"] = (t if "TOP" in rp else b if "BOTTOM" in rp else (t + b) / 2) - dy
        ends = []
        for at, size in ((x, w), (y, h)):
            if "l" in at and "r" in at:
                ends.append((at["l"], at["r"]))
            elif "l" in at:
                ends.append((at["l"], at["l"] + size))
            elif "r" in at:
                ends.append((at["r"] - size, at["r"]))
            else:
                ends.append((at["c"] - size / 2, at["c"] + size / 2))
        self.rects[rid] = (ends[0][0], ends[1][0], ends[0][1], ends[1][1])
        return self.rects[rid]

    def box(self, rect):
        l, t, r, b = (v * UNIT for v in rect)
        return round(l + PAGE[0]), round(t + PAGE[1]), round(r + PAGE[0]), round(b + PAGE[1])

    def put(self, im, at):
        layer = Image.new("RGBA", self.im.size)
        layer.paste(im, at)
        self.im = Image.alpha_composite(self.im, layer)

    def picture(self, im, rect, tint=None, grey=False):
        l, t, r, b = self.box(rect)
        if r <= l or b <= t:
            return
        im = im.resize((r - l, b - t), Image.LANCZOS if im.width > 8 else Image.BILINEAR)
        if grey:
            im = ImageEnhance.Color(im).enhance(0)
        if tint:
            bands = im.split()
            im = Image.merge("RGBA", [c.point(lambda v, k=k: round(v * k)) for c, k in zip(bands, tint)] + [bands[3]])
        self.put(im, (l, t))

    def texture(self, r):
        rect = self.rect(r["id"])
        if rect and r.get("fill"):
            *rgb, a = r["fill"]
            l, t, rr, b = self.box(rect)
            if a > 0:
                self.put(Image.new("RGBA", (rr - l, b - t), tuple(round(v * 255) for v in (*rgb, a))), (l, t))
        elif rect and r.get("tex"):
            im = art(r["tex"])
            if r.get("coord"):
                l, rr, t, b = r["coord"]
                im = im.crop((round(l * im.width), round(t * im.height), round(rr * im.width), round(b * im.height)))
            if r["tex"].endswith("CheckButtonHilight"):  # (the game adds its light to what is under it: black adds nothing)
                im.putalpha(im.convert("L"))
            self.picture(im, rect, r.get("tint"), r.get("grey"))

    def words(self, r):
        if not r.get("text") or not r["pts"]:
            return
        f, (size, down) = self.font(r), FONT[r["font"]]
        l, t, rr, b = self.rect(r["id"])
        color = tuple(round(v * 255) for v in r["color"]) if r.get("color") else COLOR.get(r["font"], (255, 255, 255))
        d = ImageDraw.Draw(self.im)
        for i, s in enumerate(self.lines(r)):
            bits = parts(s, color)
            w = sum(f.getlength(x) for x, _ in bits)
            left, right = l * UNIT + PAGE[0], rr * UNIT + PAGE[0]
            x = right - w if r.get("just") == "RIGHT" else (left + right - w) / 2 if r.get("just") == "CENTER" else left
            y = (t + size * i + down) * UNIT + PAGE[1]
            for s, c in bits:
                d.text((x + K, y + K), s, font=f, fill=(0, 0, 0), anchor="ls")
                d.text((x, y), s, font=f, fill=c, anchor="ls")
                x += f.getlength(s)

    def control(self, r):
        """A check box or one of the red buttons, in the art of the game's own templates"""
        rect = self.rect(r["id"])
        if not rect:
            return
        if r["kind"] == "CheckButton":
            self.picture(art("Interface\\Buttons\\UI-CheckBox-Up"), rect)
            if r.get("checked"):
                self.picture(art("Interface\\Buttons\\UI-CheckBox-Check" + ("-Disabled" if r.get("off") else "")), rect)
        elif r.get("close"):
            self.picture(Image.open(os.path.join(SRC, "ui_exit.png")).convert("RGBA"), rect)
        elif r.get("text"):
            full = art("Interface\\Buttons\\UI-Panel-Button-" + ("Disabled" if r.get("off") else "Up")).crop((0, 0, 80, 22))
            l, t, rr, b = rect
            for part, x0, x1 in ((full.crop((12, 0, 68, 22)), l + 12, rr - 12), (full.crop((0, 0, 12, 22)), l, l + 12), (full.crop((68, 0, 80, 22)), rr - 12, rr)):
                self.picture(part, (x0, t, x1, b))
            f, d = ImageFont.truetype(os.path.join(SRC, "_name.ttf"), FONT["GameFontNormal"][0] * UNIT), ImageDraw.Draw(self.im)
            x, y = (l + rr) / 2 * UNIT + PAGE[0], ((t + b) / 2 + 4.1) * UNIT + PAGE[1]
            d.text((x + K, y + K), r["text"], font=f, fill=(0, 0, 0), anchor="ms")
            d.text((x, y), r["text"], font=f, fill=(128, 128, 128) if r.get("off") else (255, 209, 0), anchor="ms")

    def draw(self, r):
        if r.get("kind") in ("CheckButton", "Button"):
            self.control(r)
        mine = self.kids.get(r["id"], [])
        regions = sorted((k for k in mine if k.get("layer", "HIGHLIGHT") != "HIGHLIGHT"), key=lambda k: LAYER[k["layer"]])
        under = [k for k in regions if LAYER[k["layer"]] < 2] if r.get("bar") else regions
        for k in under:
            (self.words if k.get("fs") else self.texture)(k)
        if r.get("bar"):  # a status bar: filled from the left, over its background, under its text
            l, t, rr, b = self.rect(r["id"])
            full = art(r["bar"])
            part = r.get("value") or 0
            if part > 0:
                self.picture(full.crop((0, 0, max(1, round(full.width * part)), full.height)), (l, t, l + (rr - l) * part, b), r.get("tint"))
            for k in regions:
                if k not in under:
                    (self.words if k.get("fs") else self.texture)(k)
        for k in mine:
            if not k.get("layer"):
                self.draw(k)


def version():
    toc = io.open(os.path.join(ROOT, "BuffUpForever", "BuffUpForever.toc"), encoding="utf-8").read()
    return re.search(r"^## Version: (\S+)", toc, re.M).group(1)


def title(im, y, k):
    """The window's title, in the game's font: the empty window has none"""
    f = ImageFont.truetype(os.path.join(SRC, "_name.ttf"), 13.9 * k)
    d = ImageDraw.Draw(im)
    for at, c in ((1, (0, 0, 0)), (0, (255, 209, 0))):
        d.text((im.width / 2 + 20.5 * k + at * k, y * k + at * k), "Buff Up Forever v" + version(), font=f, fill=c, anchor="ms")


def alone(im):
    """Only the window: the world around it see-through"""
    mask = Image.new("L", im.size)
    d = ImageDraw.Draw(mask)
    d.rectangle((4 * K, 10 * K, im.width, 571 * K), fill=255)
    d.ellipse((0, 3 * K, 66 * K, 70 * K), fill=255)
    out = im.copy()
    out.putalpha(mask)
    return out


if __name__ == "__main__":
    game_art.save({}, {}, {"ui_exit": "redbutton-exit-c60-2x"})  # (and the fonts)
    found = scenes()
    for scene, name, tab, bottom in (("alone", "who", 2, 506), ("group", "who_group", 2, 408), ("rescue", "rescue", 5, 506),
                                    ("buffs", "buffs", 0, 327), ("general", "general", 4, 327), ("items", "items", 1, 516)):  # bottom: where the card's crop ends
        im = Window(found[scene], tab).im
        title(im, 29, K)
        if name in ("who", "who_group", "rescue"):  # (the READMEs show the other tabs in real screenshots)
            alone(im).save(os.path.join(ROOT, "media", "shot_%s.png" % name), optimize=True)
        im.convert("RGB").crop((8 * K, TABS_Y * K, im.width - 6 * K, bottom * K)).save(os.path.join(SRC, "win_%s.png" % name), optimize=True)
        print(name, im.size)
