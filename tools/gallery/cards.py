"""Buff Up Forever's picture cards (CurseForge page and gallery): 1120x560, some of them moving. See gallery.py here and
store-page.md in the wow-addon skill.

    python tools/gallery/cards.py [02 05]   -> media/gallery/*.jpg, *.gif

src/ holds crops of the author's own screenshots, with no character name in them; the window's tabs are drawn from the
addon's own code (windows.py). The other classes' buttons wear the game's own icons and frames (SPELLS, ITEMS, ART:
game_art.py): most cards show several classes, or say which one they show. All of it is what the RELEASED version does.
"""
import math
import os
import random
import sys

sys.dont_write_bytecode = True
from PIL import Image, ImageFilter

import game_art
from gallery import NOTE, SHOTS, SRC, Film, card, crop, icon, mouse, part, path, red, render

KEY = "<i>C-Sp</i>"
COLOR = dict(Priest="#ffffff", Paladin="#f58cba", Druid="#ff8a2a", Shaman="#3d9bff", Warlock="#a796e0", Hunter="#abd473",
             Mage="#69ccf0", Rogue="#fff569", Warrior="#d0a77c")

# The game's own icons, by spell and item ID (game_art.py); the class icons come with them
SPELLS = dict(fortitude=10938, spirit=14752, innerfire=588, shadowprot=976, fearward=6346, wild=1126, omen=16864, thorns=467,
              might=19740, wisdom=19742, devotion=465, fury=25780, lightning=324, windfury=8232, waterwalk=546, waterbreath=131,
              demonarmor=706, imp=688, breath=5697, makestone=6201, hawk=13165, trueshot=19506, callpet=883, arcane=1459,
              icearmor=7302, barrier=11426, frigid=1326891, dampen=604, shout=6673,
              prayer=13908, flashheal=2061, evocation=12051, greaterheal=2060, renew=139)
ITEMS = dict(seed=17038, divinity=17033, ankh=17030, healthstone=5512, soulstone=16896, citrine=8007, instant=6947, deadly=2892,
             flash=5140, blinding=5530, mongoose=13452, pie=8950,
             potion=13446, ruby=8008, cheese=8932,
             t_hero=19950, t_mind=19339, t_kiss=22954, t_scarab=21625, t_talisman=18820, t_slayer=23041, t_flask=20130, t_barov=14022, t_tidal=1404)
ART = dict(ui_party="ui-hud-unitframe-characterframeonparty-portraiton-c60-2x", ui_mana="ui-hud-unitframe-characterframeonparty-portraiton-bar-mana-c60-2x",
           ui_health="ui-hud-unitframe-characterframeonparty-portraiton-bar-health-c60-2x", ui_raid="raidframe-hp-fill", ui_target="raidframe-targetframe",
           # frames of the game's extra button (ns.TRINKET_FRAMES in Data.lua), by file ID
           x_fire=4880073, x_storm=4861473, x_fel=1466424, x_stars=629480, x_crystal=1016656, x_soulcage=1589183, x_gears=774879, x_keg=629738, x_hearth=1016654)
game_art.save(SPELLS, ITEMS, ART)


# ---- crops -------------------------------------------------------------------------------------------------------
# Scenes: nothing but the world and the character, which stands at CX in the card
CX = 770
for stamp, y, name in (("121626_173801", 372, "durotar"), ("121626_194133", 312, "dungeon"), ("121626_234211", 360, "canyon"),
                       ("122226_013204", 372, "camp"), ("122426_014652", 362, "cave")):
    if os.path.exists(SHOTS % stamp) or not os.path.exists(os.path.join(SRC, name + ".jpg")):
        im = Image.open(SHOTS % stamp).convert("RGB").crop((688, y, 1193, y + 370)).resize((1515, 1110), Image.LANCZOS)
        im.filter(ImageFilter.UnsharpMask(2, 60, 2)).save(os.path.join(SRC, name + ".jpg"), quality=92, optimize=True)


def frame(stamp, name):
    """The player's own unit frame, without the name: the health bar's shade goes on from above the letters to below them, with
    the grain of the rows over them."""
    if not os.path.exists(SHOTS % stamp):
        return  # (src/ has it)
    im = Image.open(SHOTS % stamp).convert("RGB")
    top, end, grain, old = 784, 809, 6, im.copy()

    def shade(x, y):  # the mean of the pixels beside it that are as bright (not over the bright end of the health)
        at = old.getpixel((x, y))
        near = [p for p in (old.getpixel((x + d, y)) for d in range(-6, 7)) if abs(sum(p) - sum(at)) < 60]
        return [sum(p[i] for p in near) / len(near) for i in range(3)]

    for x in range(617, 702):
        over, under = shade(x, top), shade(x, end)
        rows = [(old.getpixel((x, top - r)), shade(x, top - r)) for r in range(grain)]
        for y in range(top + 1, end):
            k, (pixel, mean) = (y - top) / (end - top), rows[(top - y) % grain]
            im.putpixel((x, y), tuple(round(o + (u - o) * k + p - m) for o, u, p, m in zip(over, under, pixel, mean)))
    im.crop((520, 742, 800, 867)).resize((1120, 500), Image.LANCZOS).save(os.path.join(SRC, name + ".png"))


frame("121926_213916", "after_full")
frame("121926_214036", "after_low")
crop("121926_214036", (846, 706, 1076, 809), "after_buttons", (1096, 490))
crop("122226_162134", (1175, 497, 1460, 703), "trinket_menu", (1140, 824))


def box_art(name, kind):
    """The game's own Edit Mode box, blue ("highlight") or yellow ("selected"), as one picture for border-image"""
    to = os.path.join(SRC, name + ".png")
    if os.path.exists(to):
        return
    casc = game_art.Casc("wowf")
    atlas = game_art.atlases(casc)

    def piece(n):
        f, *box = atlas[n % ("editmode-actionbar-%s-nineslice" % kind)]
        return game_art.picture(casc.get(f)).crop(box)

    out, corner = Image.new("RGBA", (48, 48)), piece("%s-corner")
    for x, y, im in ((0, 0, corner), (32, 0, corner.transpose(Image.FLIP_LEFT_RIGHT)), (0, 32, corner.transpose(Image.FLIP_TOP_BOTTOM)),
                     (32, 32, corner.transpose(Image.ROTATE_180)), (16, 0, piece("_%s-edgetop")), (16, 32, piece("_%s-edgebottom")),
                     (0, 16, piece("!%s-edgeleft")), (32, 16, piece("!%s-edgeright")), (16, 16, piece("%s-center"))):
        out.paste(im, (x, y))
    out.save(to)


box_art("edit_blue", "highlight")
box_art("edit_yellow", "selected")


# ---- parts ---------------------------------------------------------------------------------------------------------
def at(x, y, inner, style=""):
    return '<div class=abs style="left:%.1fpx;top:%.1fpx;%s">%s</div>' % (x, y, style, inner)


def shot(name, x, y, w, h):
    """A real picture in the game's bronze frame (16 pixels of it on each side)"""
    return '<img class="shot abs" src=%s.png style="left:%dpx;top:%dpx;width:%dpx;height:%dpx">' % (name, x, y, w, h)


def lab(text, x, y, w, size=25, style=""):
    return '<div class="abs lab" style="left:%.1fpx;top:%.1fpx;width:%dpx;font-size:%dpx;text-align:center;%s">%s</div>' % (x, y, w, size, style, text)


def icons(names, z, gap):
    return '<span class=row style="display:inline-flex;gap:%dpx">%s</span>' % (gap, "".join(icon(n, z) for n in names))


def bar(names, y, z=76, gap=11, key=KEY, cx=CX):
    """Your missing buffs as the "row" layout has them: in the middle, the key on the one it casts next (the first)"""
    w = len(names) * z + (len(names) - 1) * gap
    return at(cx - w / 2, y, '<div class=row style="gap:%dpx">%s</div>' % (gap, "".join(icon(n, z, key if i == 0 else "") for i, n in enumerate(names))))


def member(n, hp, mana, s=1.0, name=None):
    """A party member in the game's own frame (its art is 240x98), the class icon for a portrait."""
    fill = lambda art, x, y, w, h, full: ('<div class=abs style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;background:url(%s.png) left/%.1fpx 100%% no-repeat"></div>'
                                          % (x * s, y * s, w * s * full / 100, h * s, art, w * s))
    return ('<div style="position:relative;flex:none;width:%.1fpx;height:%.1fpx">' % (240 * s, 98 * s)
            + '<div class=abs style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;border-radius:50%%;background:url(%s.png) center/cover"></div>' % (8 * s, 7 * s, 73 * s, 73 * s, n)
            + '<img class=abs src=ui_party.png style="left:0;top:0;width:%.1fpx;height:%.1fpx">' % (240 * s, 98 * s)
            + '<div class="abs name" style="left:%.1fpx;top:%.1fpx;font-size:%.1fpx;color:%s;text-shadow:1px 2px 0 #000">%s</div>' % (95 * s, 13 * s, 16 * s, COLOR[n], name or n)
            + fill("ui_health", 88, 37, 142, 20, hp) + (fill("ui_mana", 89, 61, 140, 14, mana) if mana else "") + '</div>')


def swipe(share, turn=False):
    """The dark of a cooldown over a button: `share` of it is left. turn: as on a buff, darker as it runs out."""
    a = 360 * share
    dark = "conic-gradient(#0000 %.0fdeg,#000a %.0fdeg)" % (360 - a, 360 - a) if not turn else "conic-gradient(#000a %.0fdeg,#0000 %.0fdeg)" % (360 - a, 360 - a)
    return '<b style="position:absolute;inset:6%%;background:%s"></b>' % dark


def timed(name, z, seconds, share, turn=False):
    return icon(name, z, swipe(share, turn) + '<s style="color:#fff;font-size:%dpx">%d</s>' % (z * .42, seconds))


C = {}

# ---- 01: the promise, and every class in the first picture
LOGO = '<img src=../../../media/BuffUpForever_logo.png style="display:block;width:300px;height:300px;object-fit:contain;margin:-30px 0 2px 18px;mix-blend-mode:screen;mask-image:linear-gradient(90deg,#0000 3%,#000 24%,#000 76%,#0000 97%),linear-gradient(#0000 2%,#000 10%,#000 92%,#0000);mask-composite:intersect">'
HERO9 = [("Priest", "fortitude spirit innerfire"), ("Paladin", "might wisdom devotion"), ("Druid", "wild omen thorns"),
         ("Shaman", "lightning windfury ankh"), ("Warlock", "demonarmor imp healthstone"), ("Hunter", "hawk trueshot callpet"),
         ("Mage", "arcane icearmor barrier"), ("Rogue", "instant deadly flash"), ("Warrior", "shout pie mongoose")]
C["01_hero"] = card("Every missing<br>buff, on one key", "For all nine classes.", "",
    art=at(476, 44, "".join('<div style="text-align:center">%s<div style="font-size:25px;margin:5px 0 6px;color:%s;text-shadow:0 2px 4px #000">%s</div>%s</div>'
                            % (icon(n, 66), COLOR[n], n, icons(t.split(), 36, 7)) for n, t in HERO9),
           "width:590px;display:grid;grid-template-columns:repeat(3,1fr);gap:15px 0")).replace("<h1>", LOGO + '<h1 style="font-size:44px">')

# ---- 02: a priest's presses (Parser.nextNeed: your own first, in their order, then the group's)
OWN = ["fortitude", "spirit", "innerfire"]
PRESS = [1.0, 2.1, 3.2, 4.3, 5.4]
SAYS = ["Three buffs missing on you", "1. Fortitude on you", "2. Divine Spirit on you", "3. Inner Fire on you", "4. Fortitude on the druid", "5. Fortitude on the warrior"]


def one_key(t):
    n = sum(t >= p + .12 for p in PRESS)
    down = any(p <= t < p + .3 for p in PRESS)
    x = ""
    for i, (who, hp, mana) in enumerate((("Druid", 92, 80), ("Warrior", 100, 0))):
        x += at(452, 48 + 88 * i, '<div class=row style="gap:8px">%s%s</div>' % (member(who, hp, mana, .82), icon("fortitude", 42, "", "bare") if n < 4 + i else ""))
    if n < 3:
        x += bar(OWN[n:], 376)
    x += lab(SAYS[n], 740, 60, 330, 29) if n < 5 or t < 6.1 else lab("Nothing is missing:<br>nothing on your screen", 740, 60, 330, 29)
    x += at(CX - 115, 466, red("CTRL-Spacebar", 44, down, "width:230px"))
    return card("One key,<br>every buff", "Each press casts the next one that is missing.", "First yours, then your group's. Any key, or the mouse wheel.",
                scene="durotar.jpg", light=.78, art=x, note=NOTE)


C["02_one_key"] = Film(one_key, 7.4, 1.6, fps=10)


# ---- 03: a mage's fight in the "row" layout: the button, then the shield (right) and Frigid Power (left) big over it, their
# middle on its middle; the shield gone, the button stands in its place with its cooldown (Buttons.lua: placeShown, seatShown)
def barrier(t):
    cast, broken, ready, again = 1.2, 3.8, 5.3, 6.3
    big, small, gap, y = 112, 78, 9, 386
    right, left = CX + gap / 2, CX - gap / 2 - big
    down = cast <= t < cast + .3 or again <= t < again + .3
    x, say = "", "A fight starts: it is there"
    if t < cast + .12:
        x = at(CX - small / 2, y + (big - small) / 2, icon("barrier", small, KEY))
    else:
        since = t - again - .12 if t >= again + .12 else (t - cast - .12) * (19 / (broken - cast)) if t < broken else 19 + (t - broken) * (11 / (ready - broken)) if t < ready else 30 + (t - ready)
        since = max(0, since)
        x = at(left, y, timed("frigid", big, math.ceil(60 - since), 1 - since / 60, True))
        if t < broken or t >= again + .12:
            x += at(right, y, timed("barrier", big, math.ceil(60 - since), 1 - since / 60, True))
            say = "The shield and Frigid Power, with their time" if t < broken else "And on again"
        elif t < ready:
            x += at(right + (big - small) / 2, y + (big - small) / 2, icon("barrier", small, swipe(1 - since / 30) + '<s style="color:#fff">%d</s>' % math.ceil(30 - since)))
            say = "The shield breaks: its cooldown counts"
        else:
            x += at(right + (big - small) / 2, y + (big - small) / 2, icon("barrier", small, KEY))
            say = "Ready again: press the key"
    x += lab(say, CX - 270, 52, 540, 28) + at(900, 446, red("CTRL-Spacebar", 38, down, "width:170px;padding:0"))
    return card("Ice Barrier,<br>always ready", "One place tells a mage what matters next, through the whole fight.", "Fire Ward, Frost Ward and Mana Shield show beside it. Frigid Power is WoW Forever's.",
                scene="canyon.jpg", light=1.25, art=x, note=NOTE + ", the seconds run faster")


C["03_fight"] = Film(barrier, 7.8, 2.4, fps=10)


# ---- 04
def pair(a, b, x, title, text):
    return at(x, 158, '<div class=row style="gap:14px;justify-content:center">%s%s</div><div class="lab gold" style="font-size:29px;margin-top:22px">%s</div><div class=lab style="margin-top:6px;font-size:24px">%s</div>'
              % (icon(a, 118), icon(b, 118), title, text), "width:290px;text-align:center")


C["04_food_water"] = card("Eat and drink<br>in one press", "The best food and water in your bags, by themselves.", "After all your buffs, so you sit down only once. Nothing to set up.",
                          art=pair("food", "water", 462, "Not Well Fed", "Food for your class, and water beside it") + pair("water", "cheese", 772, "After a fight", "Water and plain food. Your buff food is kept."), note=NOTE)

# ---- 05: a priest's party
STATES = [("Druid", 92, 80, icon("fortitude", 54, "", "bare"), "Missing: click it"), ("Hunter", 74, 100, icon("fortitude", 54, "", "bare off"), "Out of reach: faded"),
          ("Warlock", 100, 60, icon("fortitude", 54, '<s style="font-size:22px;color:#fff">4m</s>', "bare"), "Ends soon: time left"), ("Warrior", 88, 0, '<span style="width:54px"></span>', "Has it: no icon")]
C["05_party"] = card("Your party's<br>buffs", "An icon beside a frame: that player misses your buff. Click it.", "Your target stays as it is. A low level friend gets the rank they can take.",
    art=at(478, 52, "".join('<div class=row style="gap:20px;height:112px">%s%s<span class=lab style="font-size:26px;white-space:nowrap">%s</span></div>' % (member(n, hp, m, 1.08), b, s) for n, hp, m, b, s in STATES)), note=NOTE)

# ---- 06: a priest's raid
random.seed(5)
RAID = ["Warrior", "Paladin", "Hunter", "Rogue", "Priest", "Mage", "Warlock", "Druid"]
who = [COLOR[RAID[(i * 5 + i // 5) % 8]] for i in range(40)]
miss = {2, 8, 13, 19, 22, 30, 37}
grid = "".join('<span style="width:66px;height:38px;background:url(ui_raid.png),%s;background-blend-mode:multiply;%s"></span>'
               % (who[i], "outline:0;border:4px solid #0000;border-image:url(ui_target.png) 3 stretch;background-origin:border-box" if i in miss else "filter:brightness(.42) saturate(.7)")
               for i in range(40))
C["06_raid"] = card("40 players,<br>one button", "It counts who misses the buff. Every click goes to the next one in reach.", "Three or more, and you carry the reagent? The group version is cast.",
    art=at(478, 62, grid, "display:grid;grid-template-columns:repeat(8,66px);gap:7px")
    + at(478, 336, '<div class=row style="gap:26px">%s<div><div style="font-size:33px;text-shadow:0 2px 4px #000">Power Word: Fortitude</div><div class=lab style="margin-top:6px;color:#ff8a70;font-size:28px">7 missing</div></div></div>' % icon("fortitude", 128, KEY + "<u>7</u>")), note=NOTE)

# ---- 07: a shaman's buttons in the four layouts
SMALL = [("windfury", "Windfury Weapon", "3:48", "#ff9933"), ("food", "Grilled Squid", "", ""), ("water", "Morning Glory Dew", "mana not full", "#ffd98a")]
ALL4 = ["lightning"] + [s[0] for s in SMALL]
line = lambda k, n, s, c, gold="#fff": ('<div class=row style="width:300px;height:50px;gap:15px;background:linear-gradient(90deg,#0000 25px,#000a 25px,#0000)">%s<div class=name style="text-align:left;text-shadow:1px 2px 0 #000">'
                                        '<div style="font-size:21px;color:%s">%s</div>%s</div></div>' % (icon(k, 50), gold, n, s and '<div style="font-size:17px;margin-top:3px;color:%s">%s</div>' % (c, s)))
look = lambda x, w, title, text, inner: at(x, 176, '<div style="height:246px;display:grid;place-items:center">%s</div><div class="lab gold" style="font-size:29px;margin-top:14px">%s</div><div class=lab style="font-size:22px">%s</div>'
                                           % (inner, title, text), "width:%dpx;text-align:center" % w)
C["07_layouts"] = card("Four layouts", "One for your buffs, one for your group's.", kind="top", note=NOTE, art=
    look(62, 260, "Row", "Over your action bars", '<div class=row style="gap:8px">%s</div>' % "".join(icon(k, 58, KEY if i == 0 else "") for i, k in enumerate(ALL4)))
    + look(326, 150, "Column", "At your side", '<div style="display:grid;gap:7px">%s</div>' % "".join(icon(k, 55, KEY if i == 0 else "") for i, k in enumerate(ALL4)))
    + look(476, 240, "Next first", "The next one big", '<div style="text-align:center"><div class=name style="font-size:21px;margin-bottom:9px;text-shadow:1px 2px 0 #000">Lightning Shield</div>%s<div class=row style="gap:7px;margin-top:9px;justify-content:center">%s</div></div>'
           % (icon("lightning", 106, KEY), "".join(icon(k, 45) for k in ALL4[1:])))
    + look(738, 320, "List", "Names, and who or how long", '<div style="display:grid;gap:8px">%s</div>' % (line("lightning", "Lightning Shield", "", "", "#ffd100") + "".join(line(*s) for s in SMALL))))

# ---- 08
C["08_skins"] = card("Two skins", "Both are the game's own look, from 50% to 150% in size.", "", kind="top", art="".join(
    shot(f, x, 192, 470, 226) + lab('<span class=gold style="font-size:29px">%s</span><br>%s' % (t, s), x, 430, 470, 24)
    for x, f, t, s in ((80, "skin_game", "Game", "The bronze frame of the bag buttons"), (570, "skin_cooldown", "Cooldown", "The look of the Cooldown Manager"))))

# ---- 09
C["09_items"] = card("Elixirs, oils, poisons", "Click one in your bags: it gets a button while its buff is missing.", "Main hand, off hand or both. Everywhere, not in cities, or only in dungeons.",
                     art=shot("win_items", 452, 74, 612, 410), note=NOTE)

# ---- 10: the nine classes. A * is off until the player ticks it.
ROWS = [("Priest", "Fortitude, Divine Spirit, Inner Fire, Shadow Protection*, Fear Ward*", "fortitude spirit innerfire shadowprot fearward"),
        ("Paladin", "Blessings by class, aura, Righteous Fury*, Symbol of Divinity*", "might wisdom devotion fury divinity"),
        ("Druid", "Mark of the Wild, Omen of Clarity (Classic Era), Thorns*, Rebirth seed", "wild omen thorns seed"),
        ("Shaman", "Lightning Shield, weapon imbues, Ankh, Water Walking*", "lightning windfury ankh waterwalk"),
        ("Warlock", "Armors, demon, Healthstone, Soulstone, Unending Breath*", "demonarmor imp healthstone soulstone breath"),
        ("Hunter", "Aspects, Trueshot Aura, pet", "hawk trueshot callpet"),
        ("Mage", "Arcane Intellect, armors, Ice Barrier, mana gem, Dampen Magic*", "arcane icearmor barrier citrine dampen"),
        ("Rogue", "Poisons, Flash Powder, Blinding Powder*", "instant deadly flash blinding"),
        ("Warrior", "Battle Shout*", "shout")]
C["10_classes"] = card("All nine classes", "It knows your buffs, ranks and reagents as you log in.", kind="top", note="* off until you tick it", art=at(62, 172, "".join(
    '<div class=row style="height:36px;border-top:1px solid #a07c3a55;gap:12px;font-size:22px;white-space:nowrap;text-shadow:0 2px 4px #000">%s<span style="width:88px;font-size:24px;color:%s">%s</span><span style="flex:1">%s</span>'
    '<span style="width:182px">%s</span></div>' % (icon(n, 30), COLOR[n], n, t, icons(i.split(), 29, 8)) for n, t, i in ROWS), "width:996px"))

# ---- 11
C["11_settings"] = card("Only what<br>you want", "Tick your buffs, pick a look, choose a key.", "It can hide while you ride and in cities. Each character has its own settings.",
                        art=shot("win_buffs", 482, 36, 566, 228) + shot("win_general", 482, 270, 566, 228), note=NOTE)

# ---- 12: the window's third tab (windows.py draws it from the addon's own code)
C["12_who"] = card("Who has what", '<span style="color:#5fd35f">Green</span> lasts, <span style="color:#ffd24a">gold</span> ends soon, <span style="color:#ff6a5a">red</span> is missing.', kind="top",
    note=NOTE, art=shot("win_who_group", 62, 172, 580, 302) + shot("win_who", 660, 172, 398, 266)
    + lab("In a group: who misses what", 62, 478, 580) + lab("On your own: all your buffs", 660, 442, 398))

# ---- 13: a priest's rescue buttons: there from the start of the fight, unseen until the health is under 20%, then one after the
# other, each in its own place beside the heal (Rescue.lua)
HITS = [(.8, 24), (1.5, 21), (2.1, 23), (2.7, 17), (5.9, 31)]


def rescue(t):
    drink, stone = 4.6, 7.6  # the two clicks
    hp = 100 - sum(h * part(t, a, a + .2) for a, h in HITS) + 30 * part(t, drink + .1, drink + .7) + 30 * part(t, stone + .1, stone + .7) + 56 * part(t, 8.5, 9.1)
    need, second = hp < 20, t > 5.9
    x = at(CX - 156, 46, member("Priest", hp, 62, 1.3, "You"))
    for a, h in HITS:
        if a <= t < a + .7:
            x += '<div class=num style="left:%dpx;top:%.0fpx;width:120px;font-size:34px;color:#ff5a46;opacity:%.2f">-%d%%</div>' % (CX + 170, 130 - 60 * (t - a), 1 - part(t, a + .4, a + .7), h)
    if need:
        turn, z, gap = "healthstone" if second else "potion", 84, 12
        x += at(CX - (4 * z + 3 * gap) / 2, 384, '<div class=row style="gap:%dpx">%s</div>' % (gap, "".join(
            '<span style="opacity:%d">%s</span>' % (n in ("flashheal", turn), icon(n, z, "<i>F1</i>" if n == turn else "")) for n in ("flashheal", "potion", "healthstone", "prayer"))))
    mx, my = path(t, [(0, 1030, 430), (3.3, 1030, 430), (4.3, CX - 48, 428), (5.0, CX - 48, 428), (5.8, 1030, 430), (6.5, 1030, 430), (7.3, CX + 48, 428), (8.0, CX + 48, 428), (8.9, 1030, 430)])
    say = ("All is well: nothing to see" if t < 1.5 else "Under 20%: the potion first" if need and not second else "It goes wrong..." if t < drink
           else "Hit again: now the Healthstone" if need else "One click, and back to the fight")
    x += lab(say, CX - 230, 184, 460, 28)
    return card("Health low?<br>There it is", "Your best potion first, then your Healthstone, then your abilities.", "Your class's own heal is beside them. One key for all, and with your health full it spends nothing.",
                scene="dungeon.jpg", light=1.7, art=x + mouse(mx, my, 56), note=NOTE)


C["13_rescue"] = Film(rescue, 9.6, 3.4, fps=10)

# ---- 14: a healer's buttons
F = lambda k: "<i>%s</i>" % k
gauge = lambda art, full: ('<div style="width:250px;height:24px;margin:16px auto 0;border:2px solid #000;background:#000a;box-shadow:0 0 0 2px #a07c3a"><div style="width:%d%%;height:100%%;background:url(%s.png) left/246px 100%% no-repeat"></div></div>' % (full, art))
words = '<div class=row style="justify-content:center;gap:12px;margin-top:14px;height:28px">%s</div>' % "".join('<span style="width:92px;text-align:center;font-size:22px">%s</span>' % w for w in ("highest", "middle", "lowest"))
HEAL = [([("flashheal", F("F2")), ("greaterheal", F("F3")), ("renew", F("F4"))], gauge("ui_health", 38), "Your target under 50%", "Your fastest heal shows, or up to four you choose"),
        ([("flashheal", "<u>R4</u>"), ("greaterheal", "<u>R3</u>"), ("renew", "<u>R6</u>")], gauge("ui_mana", 12), "Too little mana for it", "A lower rank you can still pay for shows too"),
        ([("flashheal", F("F2")), ("flashheal", F("S-F2") + "<u>R4</u>"), ("flashheal", F("C-F2") + "<u>R1</u>")], words, "One key, three ranks", "Shift: middle. Ctrl: lowest.")]
C["14_heals"] = card("Healers: the right heal", "For your friendly target, else your focus, else you.", kind="top", note=NOTE, art=at(62, 196, "".join(
    '<div style="width:320px;text-align:center"><div class=row style="gap:12px;justify-content:center">%s</div>%s<div class="lab gold" style="font-size:28px;margin-top:16px">%s</div><div class=lab style="margin-top:6px;font-size:23px">%s</div></div>'
    % ("".join(icon(n, 92, e) for n, e in some), under, title, text) for some, under, title, text in HEAL), "width:996px;display:flex;justify-content:space-between"))

# ---- 15: the Rescue tab, a healer's (windows.py), and the order of a priest's buttons
Image.open(os.path.join(SRC, "win_rescue.png")).crop((0, 0, 1356, 820)).save(os.path.join(SRC, "win_rescue_top.png"))
C["15_rescue_tab"] = card("You say when", "Each kind on or off, at any mark from 10% to 90%, with a key of its own.", "Healers choose their heals here.",
    art=shot("win_rescue_top", 500, 34, 530, 334) + at(500, 380, "".join(
        '<div style="width:%dpx;text-align:center">%s</div>' % ((130, icon(n, 72, e)) if n else (60, '<span class=gold style="font-size:44px;line-height:72px">&rsaquo;</span>'))
        for n, e in (("potion", "<i>F1</i>"), ("", ""), ("healthstone", ""), ("", ""), ("prayer", ""))), "width:530px;display:flex;justify-content:center")
    + lab("One after the other: use one, and the next one comes", 500, 462, 530, 22), note=NOTE)

# ---- 16: after a fight, from the author's screenshots (WoW Forever, the settings as they come but for the key, which uses items too)
AFTER = [("after_full", "The fight starts", "Nothing to eat or drink shows"), ("after_low", "It is over", "195 mana left, health under half"),
         ("after_buttons", "Sit down", "The best water, plain food under it")]
C["16_after_fight"] = card("Fight over? Sit down", "Water comes at a fifth of your mana, food with your health under half.", kind="top", note="Screenshots from a mage", art="".join(
    shot(f, 62 + 340 * i, 206, 316, 162) + lab('<span class=gold style="font-size:28px">%s</span><br>%s' % (t, s), 62 + 340 * i, 384, 316, 24) for i, (f, t, s) in enumerate(AFTER)))

# ---- 17: the trinkets' buttons: nine of the frames, and the menu of the author's own trinket in the game
TRINKETS = (("fire", "hero"), ("storm", "mind"), ("fel", "kiss"), ("stars", "scarab"), ("crystal", "talisman"), ("soulcage", "slayer"),
            ("gears", "flask"), ("keg", "barov"), ("hearth", "tidal"))


def framed(art, item, x, y, w):
    """A trinket in one of the extra button's frames, as Buttons.lua (ornate) puts it: the icon under the art, 49/256 as wide"""
    z, off = w * 49 / 256, w * 1.5 / 256
    return ('<div class=abs style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;filter:drop-shadow(0 4px 7px #000a)">' % (x, y, w, w / 2)
            + '<img class=abs src=t_%s.png style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx">' % (item, w / 2 - z / 2 + off, w / 4 - z / 2 + off, z, z)
            + '<img class=abs src=x_%s.png style="left:0;top:0;width:%.1fpx"></div>' % (art, w))


C["17_trinkets"] = card("Trinkets at hand", "Each one you can use has its own button. One click uses it.", kind="top", note="Drawn illustration, the menu from the game",
    art="".join(framed(f, t, 48 + i % 3 * 212, 160 + i // 3 * 112, 250) for i, (f, t) in enumerate(TRINKETS)) + shot("trinket_menu", 716, 176, 342, 252)
    + lab("Right click: always, in a fight, or hidden", 700, 434, 374, 23))

# ---- 18: Esc, Edit Mode, drag the box to the middle (Snap.lua: it lands there, and a red line shows it), Save. A paladin's buttons.
MENU = ["Options", "AddOns", "Edit Mode", "Support", "Macros"]


def edit(t):
    fades = lambda a, b, end: part(t, a, a + .25) * (1 - part(t, b, end))
    menu, on = fades(.3, 1.75, 1.95), fades(1.9, 6.0, 6.25)
    snap = t >= 4.05
    k = part(t, 3.0, 4.2)
    bx, by = (CX if snap else CX - 170 * (1 - k)), 400 - 96 * (1 - part(t, 3.0, 4.05))
    mx, my = path(t, [(0, 1020, 430), (.5, 1020, 430), (1.4, CX + 40, 271), (2.0, CX + 40, 271), (2.8, CX - 150, 316), (3.0, CX - 150, 316), (4.05, CX + 20, 412),
                      (4.7, CX + 20, 412), (5.5, 985, 103), (6.0, 985, 103), (7.0, 1020, 430)])
    x = ""
    if on > 0:
        x += '<div class=abs style="left:380px;top:9px;width:731px;height:542px;opacity:%.2f;mask-image:linear-gradient(90deg,#0000,#000 25%%);background:repeating-linear-gradient(90deg,#fff5 0 1px,#0000 1px 52px) 26px 0,repeating-linear-gradient(#fff5 0 1px,#0000 1px 52px) 0 29px"></div>' % on
        if 3.95 <= t < 4.75:
            x += '<div class=abs style="left:%dpx;top:9px;width:2px;height:542px;background:#f00"></div>' % (CX - 1)
    x += bar(["might", "devotion"], by - 38, cx=bx)
    if on > 0:
        x += ('<div class="abs name" style="left:%.1fpx;top:%.1fpx;width:196px;height:104px;border:16px solid #0000;border-image:url(edit_%s.png) 16 fill stretch;display:grid;place-items:center;font-size:19px;white-space:nowrap;text-shadow:0 0 5px #000,1px 2px 0 #000;opacity:%.2f">Buff Up Forever</div>'
              % (bx - 98, by - 52, "yellow" if t > 2.85 else "blue", on))
        x += ('<div class="plate abs" style="left:800px;top:34px;width:260px;height:102px;text-align:center;padding-top:12px;opacity:%.2f"><div class=name style="font-size:21px;margin-bottom:7px">HUD Edit Mode</div>%s</div>'
              % (on, red("Save", 42, 5.65 < t < 5.9, "width:190px")))
    if menu > 0:
        x += ('<div class="plate abs" style="left:%dpx;top:118px;width:270px;padding:16px 0 14px;text-align:center;opacity:%.2f"><div class="name gold" style="font-size:22px;margin-bottom:8px">Game Menu</div>%s</div>'
              % (CX - 135, menu, "".join('<div style="height:49px">%s</div>' % red(m, 45, m == "Edit Mode" and 1.5 < t < 1.75, "width:220px") for m in MENU)))
    say = "1. Esc, then Edit Mode" if t < 1.95 else "2. Drag the box" if t < 3.95 else "It lands on the middle" if t < 4.75 else "3. Save" if t < 6.1 else "There they stay"
    x += lab(say, *((CX - 230, 56, 460) if t < 1.95 or t >= 6.2 else (440, 62, 360)), size=28)
    return card("Make it yours", "Put your buttons where you want them, in the game's own Edit Mode.", "They land on the grid, on the middle and beside your bars.",
                scene="camp.jpg", light=1.0, art=x + mouse(mx, my, 56), note=NOTE)


C["18_edit_mode"] = Film(edit, 8.4, 3.6, fps=10)

if __name__ == "__main__":
    render(C)
