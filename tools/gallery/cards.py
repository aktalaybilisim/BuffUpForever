"""Buff Up Forever's picture cards (CurseForge page, gallery): see gallery.py here and store-page.md in the skill.

    python tools/gallery/cards.py [02 05]   -> media/gallery/*.jpg

src/ holds crops of the author's own screenshots, all taken on a mage, and no character name; the window's tabs are drawn (windows.py). The other classes' buttons
wear the game's own icons and frames (SPELLS, ITEMS, ART: game_art.py): most cards show several classes, or say which one they show.
"""
import os
import random
import sys

sys.dont_write_bytecode = True
from PIL import Image

import game_art
from gallery import ALL, DARK, LEFT, NOTE, SHOTS, SRC, crop, icon, page, render

LOGO = "../../../media/BuffUpForever_logo.png"  # seen from src/
KEY = "<i>C-Sp</i>"
GLOW = "text-shadow:0 2px 0 #000,0 0 12px #000"

COLOR = dict(Priest="#ffffff", Paladin="#f58cba", Druid="#ff8a2a", Shaman="#3d9bff", Warlock="#a796e0", Hunter="#abd473",
             Mage="#69ccf0", Rogue="#fff569", Warrior="#d0a77c")

# The game's own icons, by spell and item ID (game_art.py); the class icons come with them
SPELLS = dict(fortitude=10938, spirit=14752, innerfire=588, shadowprot=976, fearward=6346, wild=1126, omen=16864, thorns=467,
              might=19740, wisdom=19742, devotion=465, fury=25780, lightning=324, windfury=8232, waterwalk=546, waterbreath=131,
              demonarmor=706, imp=688, breath=5697, makestone=6201, hawk=13165, trueshot=19506, callpet=883, arcane=1459,
              icearmor=7302, barrier=11426, dampen=604, shout=6673,
              prayer=13908, flashheal=2061, evocation=12051, greaterheal=2060, renew=139)
ITEMS = dict(seed=17038, divinity=17033, ankh=17030, healthstone=5512, soulstone=16896, citrine=8007, instant=6947, deadly=2892,
             flash=5140, blinding=5530, mongoose=13452, pie=8950,
             potion=13446, ruby=8008, cheese=8932)
ART = dict(ui_party="ui-hud-unitframe-characterframeonparty-portraiton-c60-2x", ui_mana="ui-hud-unitframe-characterframeonparty-portraiton-bar-mana-c60-2x",
           ui_health="ui-hud-unitframe-characterframeonparty-portraiton-bar-health-c60-2x", ui_raid="raidframe-hp-fill", ui_target="raidframe-targetframe")
b = icon
row = lambda names, z, gap: f'<span class=row style="display:inline-flex;gap:{gap}px">' + "".join(b(n, z) for n in names) + '</span>'


def says(text):
    return NOTE.replace("Drawn illustration", text)


C = {}

# ---- 01: the promise, and every class in the first picture
HERO9 = [("Priest", "fortitude spirit innerfire"), ("Paladin", "might wisdom devotion"), ("Druid", "wild omen thorns"),
         ("Shaman", "lightning windfury ankh"), ("Warlock", "demonarmor imp healthstone"), ("Hunter", "hawk trueshot callpet"),
         ("Mage", "arcane icearmor barrier"), ("Rogue", "instant deadly flash"), ("Warrior", "shout pie mongoose")]
C["01_hero"] = page("bg_ruins", "linear-gradient(90deg,#0a090df8 0%,#0a090df2 40%,#0a090db8 62%,#0a090d80 100%)", f'''
<img class="abs logo" src={LOGO} style="left:56px;top:24px;width:620px">
<div class=abs style="left:96px;top:640px;width:820px"><h1>Every missing buff, on one key</h1>
<div style="font-size:54px;line-height:1.1;margin-top:22px;color:#fff;text-shadow:0 3px 8px #000">For all nine classes</div>
<p class=s style="width:800px;margin-top:16px">Your party, raid, food and elixirs too. While nothing is missing, nothing is on your screen.</p></div>
<div class=abs style="left:960px;top:78px;width:880px;display:grid;grid-template-columns:repeat(3,272px);gap:42px 32px">''' + "".join(
    f'<div style="text-align:center">{b(n, 148)}<div style="font-size:38px;margin:14px 0 12px;color:{COLOR[n]};{GLOW}">{n}</div>'
    f'{row(t.split(), 62, 12)}</div>' for n, t in HERO9) + '</div>')

# ---- 02: the presses of four classes
PRESS = [("Priest", ("fortitude", "Fortitude on you"), ("innerfire", "Inner Fire on you"), ("fortitude", "Fortitude on your party")),
         ("Paladin", ("might", "A blessing on you"), ("devotion", "Your aura"), ("wisdom", "A blessing on your party")),
         ("Shaman", ("lightning", "Lightning Shield"), ("windfury", "Windfury Weapon"), ("food", "Sit down to eat and drink")),
         ("Warlock", ("demonarmor", "Demon Armor"), ("imp", "Summon your demon"), ("makestone", "Make a Healthstone"))]
cell = lambda i, t: (f'<div class="plate row" style="width:410px;height:108px;gap:20px;padding:0 14px 0 14px">{b(i, 80, KEY)}'
                     f'<span style="font-size:31px;line-height:1.15">{t}</span></div>')
C["02_one_key"] = page("bg_ruins", ALL, f'''<div class=in><h1>One key casts them all, in turn</h1>
<p class=s style="width:1560px">Each press casts the next thing your class is missing. Use any key you like, or the mouse wheel.</p></div>
<div class="abs row" style="left:494px;top:304px;gap:30px">''' + "".join(f'<div class=h2 style="width:410px;text-align:center;font-size:38px">{n} press</div>' for n in ("1st", "2nd", "3rd"))
    + '</div><div class=abs style="left:96px;top:368px;display:flex;flex-direction:column;gap:22px">'
    + "".join(f'<div class=row style="gap:30px"><div class=row style="width:368px;gap:24px">{b(n, 100)}<span style="font-size:42px;color:{COLOR[n]};{GLOW}">{n}</span></div>'
              + "".join(cell(*x) for x in steps) + '</div>' for n, *steps in PRESS)
    + '</div><p class="abs s" style="left:96px;bottom:64px;width:1560px">Food and water come last of all, if you let the key use them. While you eat, it casts nothing, so you stay seated.</p>' + NOTE)

# ---- 03: for mages
FIGHT = [("fight_start", "The fight starts", "Ice Barrier's button is there at once."),
         ("fight_shield", "You cast it", "The shield and Frigid Power show big, with the time they have left."),
         ("fight_cooldown", "The shield is gone", "Its cooldown counts down on the button.")]
C["03_fight"] = page("bg_sand", ALL, '''<div class=in><h1>Extra for mages: Ice Barrier through the whole fight</h1>
<p class=s style="width:1500px">One button stays in one place and always tells a mage what matters next.</p></div>
<div class="abs row" style="left:96px;top:440px;gap:42px;align-items:flex-start">''' + "".join(
    f'<div style="width:548px"><img class=shot src={f}.png style="width:548px;height:245px"><div class=h2 style="margin-top:30px">{t}</div>'
    f'<div class=lab style="margin-top:8px">{s}</div></div>' for f, t, s in FIGHT) + '</div>')

# ---- 04
name = 'font-size:44px;margin-top:28px;' + GLOW
C["04_food_water"] = page("bg_deck", LEFT, f'''<div class=in><div style="width:960px"><h1>Eat and drink with one press</h1>
<p class=s>Not Well Fed? The best food in your bags for your class is offered by itself. Nothing to set up.</p>
<p class=s>If your class has mana and it is not full, the best water you can drink comes right beside it. One press starts both.</p>
<p class=s>They come after all your buffs, so you sit down only once.</p>
<p class=s>Health under half after a fight? The best plain food in your bags comes with the water, and your buff food is kept for later.</p></div></div>
<div class=abs style="left:1200px;top:150px;width:560px;display:flex;flex-direction:column;gap:62px">''' + "".join(
    f'''<div style="text-align:center"><div class=row style="gap:40px;justify-content:center">{b(i, 230, k)}{b("water", 230)}</div><div style="{name}">{t}</div></div>'''
    for i, k, t in (("food", KEY, "Not Well Fed"), ("cheese", "", "Health and mana low"))) + '</div>' + NOTE)


# ---- 16: after a fight, from the author's screenshots (WoW Forever, the settings as they come but for the key, which uses items too)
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
AFTER = [("after_full", "The fight starts", "Full health, plenty of mana: nothing to eat or drink shows."),
         ("after_low", "It is over", "195 mana left, and health under half."),
         ("after_buttons", "Sit down", "The best water in your bags is there, the best plain food under it.")]
C["16_after_fight"] = page("bg_sand", ALL, '''<div class=in><h1>Fight over? Food and water are ready</h1>
<p class=s style="width:1640px">Water comes with a fifth of your mana left, food with your health under half. Both by themselves, and your buff food is kept for later.</p></div>
<div class="abs row" style="left:96px;top:440px;gap:42px;align-items:flex-start">''' + "".join(
    f'<div style="width:548px"><img class=shot src={f}.png style="width:548px;height:245px"><div class=h2 style="margin-top:30px">{t}</div>'
    f'<div class=lab style="margin-top:8px">{s}</div></div>' for f, t, s in AFTER) + '</div><p class="abs s" style="left:96px;bottom:74px;width:1400px">Click them, or let your one key use '
    "them too. In a city or an inn they stay away.</p>" + says("Screenshots from a mage"))


# ---- 05: a priest's party
def member(n, hp, mana, button, text):
    """A party member in the game's own frame (its art at 1.5 times its double size), the class icon for a portrait."""
    bar = lambda art, x, y, w, h, full: (f'<div class=abs style="left:{x * 1.5}px;top:{y * 1.5}px;width:{w * 1.5 * full / 100}px;height:{h * 1.5}px;'
                                         f'background:url({art}.png) left/{w * 1.5}px 100% no-repeat"></div>')
    return (f'<div class=row style="gap:26px;height:154px"><div style="position:relative;width:360px;height:147px">'
            f'<div class=abs style="left:12px;top:11px;width:110px;height:110px;border-radius:50%;background:url({n}.png) center/cover"></div>'
            f'<img class=abs src=ui_party.png style="left:0;top:0;width:360px;height:147px">'
            f'<div class="abs name" style="left:142px;top:20px;font-size:23px;color:{COLOR[n]};text-shadow:1px 2px 0 #000">{n}</div>'
            + bar("ui_health", 88, 37, 142, 20, hp) + (bar("ui_mana", 89, 61, 140, 14, mana) if mana else "")
            + f'</div>{button}<div class=lab style="width:350px">{text}</div></div>')


C["05_party"] = page("bg_ship", "linear-gradient(90deg,#0d0805f5 0%,#0d0805e0 40%,#0d0805b0 100%)", f'''<div class=in><div style="width:780px"><h1>Your party, beside its own frames</h1>
<p class=s>A small icon beside a player's frame means that player misses your buff: a priest's Fortitude, a druid's Mark of the Wild, a paladin's blessing, a mage's Intellect.</p>
<p class=s>Click it and it is cast on them. You never change your target, and a low level friend gets the highest rank they can take.</p></div></div>
<div class=abs style="left:960px;top:190px;display:flex;flex-direction:column;gap:14px">{member("Druid", 92, 80, b("fortitude", 80, "", "bare"), "Missing: click it")}{member("Hunter", 74, 100, b("fortitude", 80, "", "bare off"), "Out of reach: faded")}'''
    + member("Warlock", 100, 60, b("fortitude", 80, "<s>4m</s>", "bare"), "About to end: time left") + member("Warrior", 88, 0, "", "Has it: no icon") + '</div>' + says("Drawn illustration: a priest's view"))

# ---- 06: a priest's raid
random.seed(5)
RAID = ["Warrior", "Paladin", "Hunter", "Rogue", "Priest", "Mage", "Warlock", "Druid"]
who = [COLOR[RAID[(i * 5 + i // 5) % 8]] for i in range(40)]
miss = {2, 8, 13, 19, 22, 30, 37}
grid = "".join(f'<span style="width:88px;height:54px;background:url(ui_raid.png),{who[i]};background-blend-mode:multiply;'
               + ("outline:0;border:5px solid #0000;border-image:url(ui_target.png) 3 stretch;background-origin:border-box" if i in miss else "filter:brightness(.42) saturate(.7)")
               + '"></span>' for i in range(40))
C["06_raid"] = page("bg_ship", DARK, f'''<div class=in><h1>A raid of 40 on one button</h1>
<p class=s style="width:1500px">One button for each buff, with how many players miss it. Every click goes to the next one within reach.</p></div>
<div class=abs style="left:96px;top:430px;display:grid;grid-template-columns:repeat(8,88px);gap:8px">{grid}</div>
<div class="abs row" style="left:960px;top:430px;gap:34px">{b("fortitude", 170, KEY + "<u>7</u>")}<div><div style="font-size:50px">Power Word: Fortitude</div><div class="lab bad" style="margin-top:6px">7 missing</div></div></div>
<div class="abs lab" style="left:960px;top:676px;width:860px;font-size:33px;line-height:1.42">Three or more miss it and you carry the reagent? Prayer of Fortitude, Gift of the Wild, a Greater Blessing or Arcane Brilliance is cast instead.<br><br>Paladins get a blessing for each class. Another paladin's blessing is left alone.</div>'''
    + says("Drawn illustration: a priest's view"))


# ---- 07: a shaman's buttons in the four layouts
def look(x, y, title, text, inner, h=176):
    return (f'<div class=abs style="left:{x}px;top:{y}px;width:840px"><div style="height:{h}px;display:flex;align-items:center">{inner}</div>'
            f'<div class=h2 style="margin-top:14px">{title}</div><div class=lab>{text}</div></div>')


SMALL = [("windfury", "Windfury Weapon", "3:48"), ("food", "Food", "missing"), ("water", "Water", "mana not full")]
line = lambda k, n, s, c: (f'<div class="row plate" style="width:600px;height:56px;gap:14px;padding:0 20px 0 9px">{b(k, 42)}'
                           f'<span class=name style="font-size:24px;color:{c};flex:1">{n}</span><span class="bad name" style="font-size:22px">{s}</span></div>')
C["07_layouts"] = page("bg_sand", ALL, '<div class=in><h1>Four layouts, for you and for your group</h1></div>'
    + look(96, 260, "Row", "Over your action bars", f'<div class=row style="gap:20px">{b("lightning", 120, KEY)}' + "".join(b(k, 120) for k, _, _ in SMALL) + '</div>')
    + look(1010, 210, "Next first", "The next one big with its name, the rest small",
           f'<div style="width:420px;text-align:center"><div style="font-size:34px;margin-bottom:10px;{GLOW}">Lightning Shield</div>{b("lightning", 124, KEY)}'
           f'<div class=row style="gap:12px;margin-top:14px;justify-content:center">' + "".join(b(k, 56) for k, _, _ in SMALL) + '</div></div>', 262)
    + f'<div class="abs row" style="left:96px;top:620px;gap:34px;align-items:flex-start"><div style="display:flex;flex-direction:column;gap:14px">{b("lightning", 82, KEY)}'
    + "".join(b(k, 82) for k, _, _ in SMALL) + '</div><div style="margin-top:6px"><div class=h2>Column</div><div class=lab>Beside your character</div></div></div>'
    + '<div class=abs style="left:1010px;top:640px;width:840px"><div style="display:flex;flex-direction:column;gap:10px">' + line("lightning", "Lightning Shield", "missing", "#ffd24a")
    + "".join(line(k, n, s, "#fff") for k, n, s in SMALL) + '</div><div class=h2 style="margin-top:22px">List</div><div class=lab>Names, and what is wrong with each</div></div>'
    + says("Drawn illustration: a shaman's buttons"))

# ---- 08
SKINS = [(96, "skin_game", "Game", "The bronze frame of the game's bag buttons"), (984, "skin_cooldown", "Cooldown", "The look of the game's Cooldown Manager")]
C["08_skins"] = page("bg_sand", ALL, '''<div class=in><h1>Two skins that belong to the game</h1><p class=s style="width:1400px">Your buttons look like part of the interface you already have. From 50% to 150% in size, placed with Alt + drag or in Edit Mode.</p></div>'''
    + "".join(f'<div class=abs style="left:{x}px;top:430px;width:840px"><img class=shot src={f}.png style="width:840px"><div class=h2 style="margin-top:30px">{t}</div>'
              f'<div class=lab style="margin-top:6px">{s}</div></div>' for x, f, t, s in SKINS) + says("Screenshots from a mage"))

# ---- 09
C["09_items"] = page("bg_deck", LEFT.replace("80%", "100%"), '''<div class=in><div style="width:690px"><h1>Elixirs, scrolls, oils, poisons</h1>
<p class=s>Click them in your bags or drag them into the list. Each one gets a button while its buff is missing.</p>
<p class=s>Oils and poisons can go on the main hand, the off hand or both.</p><p class=s>Show them everywhere, not in cities, or only in dungeons.</p></div></div>
<img class="shot abs" src=win_items.png style="left:870px;top:190px;width:980px">''' + says("Drawn illustration: a rogue's window"))

# ---- 10: the nine classes. A * is off until the player ticks it.
ROWS = [("Priest", "Fortitude, Divine Spirit, Inner Fire, Shadow Protection*, Fear Ward*", "fortitude spirit innerfire shadowprot fearward"),
        ("Paladin", "Blessings by class, aura, Righteous Fury*, Symbol of Divinity*", "might wisdom devotion fury divinity"),
        ("Druid", "Mark of the Wild, Omen of Clarity (Classic Era), Thorns*, Rebirth seed", "wild omen thorns seed"),
        ("Shaman", "Lightning Shield, weapon imbues, Ankh, Water Walking*, Water Breathing*", "lightning windfury ankh waterwalk waterbreath"),
        ("Warlock", "Armors, demon, Healthstone, Soulstone, Unending Breath*", "demonarmor imp healthstone soulstone breath"),
        ("Hunter", "Aspects, Trueshot Aura, pet", "hawk trueshot callpet"),
        ("Mage", "Arcane Intellect, armors, Ice Barrier, mana gem, Dampen Magic*", "arcane icearmor barrier citrine dampen"),
        ("Rogue", "Poisons, Flash Powder, Blinding Powder*", "instant deadly flash blinding"),
        ("Warrior", "Battle Shout*", "shout")]
C["10_classes"] = page("bg_ship", DARK, '''<div class=in><h1>All nine classes, ready when you log in</h1><p class=s style="width:1600px">It knows your buffs, your ranks, your reagents and your stones. Food, elixirs, scrolls and oils work for everyone.</p></div>
<div class=abs style="left:96px;top:356px;width:1728px">''' + "".join(
    f'<div class=row style="height:70px;border-top:1px solid #a07c3a66;gap:24px">{b(n, 56)}<span style="width:176px;font-size:38px;color:{COLOR[n]};text-shadow:0 2px 5px #000">{n}</span>'
    f'<span style="font-size:33px;flex:1;text-shadow:0 2px 5px #000">{t}</span><span style="width:290px">{row(i.split(), 50, 10)}</span></div>' for n, t, i in ROWS) + '</div>' + says("* off until you tick it"))

# ---- 11
C["11_settings"] = page("bg_ruins", ALL, '''<div class=in><h1>Only what you want, set in a minute</h1><p class=s style="width:1600px">Tick your buffs, pick a look, give it a key. It can hide while you ride and in cities. Each character has its own settings.</p></div>
<div class=abs style="left:96px;top:400px;width:840px"><img class=shot src=win_buffs.png style="width:840px"><div class=lab style="margin-top:26px;font-size:34px">Your own class's buffs, here a priest's</div></div>
<div class=abs style="left:984px;top:400px;width:840px"><img class=shot src=win_general.png style="width:840px"><div class=lab style="margin-top:26px;font-size:34px">Your key, and when the buttons show</div></div>''' + says("Drawn illustration: a priest's window"))

# ---- 12: the window's third tab (windows.py draws it from the addon's own code)
C["12_who"] = page("bg_ship", DARK, '''<div class=in><h1>Who has what, and for how long</h1><p class=s style="width:1700px"><span style="color:#5fd35f">Green</span> lasts,
<span style="color:#ffd24a">gold</span> ends soon, <span style="color:#ff6a5a">red</span> is missing. Point at a player to see all of their buffs.</p></div>''' + "".join(
    f'<div class=abs style="left:{x}px;top:344px;width:{w}px"><div style="height:512px"><img class=shot src={f}.png style="width:{w}px"></div><div class=h2 style="margin:34px 0 0 10px">{t}</div>'
    f'<div class=lab style="margin:6px 0 0 10px">{s}</div></div>' for x, w, f, t, s in (
        (86, 1000, "win_who_group", "In a group", "Everyone in one table, and who misses what under it"),
        (1118, 716, "win_who", "On your own", "Your buffs, your items, and what others gave you"))) + says("Drawn illustration: a priest's view"))

# ---- 13: the rescue buttons
PANEL = 'style="width:548px;text-align:center"'
bar3 = lambda art, full, color: (f'<div style="width:420px;height:34px;margin:26px auto 0;border:3px solid #000;background:#000a;box-shadow:0 0 0 2px #a07c3a">'
                                 f'<div style="width:{full}%;height:100%;background:url({art}.png) left/420px 100% no-repeat"></div></div>'
                                 f'<div style="font-size:40px;margin-top:14px;color:{color};{GLOW}">')
RESCUE = [("healthstone potion prayer", "ui_health", 18, "Your health under 20%", "Your best Healthstone and potion, your class's own heal"),
          ("ruby evocation", "ui_mana", 9, "A mage's mana under 10%", "The best mana gem, then Evocation"),
          ("flashheal", "ui_health", 46, "A friend's under 50%", "A healer's fastest heal, or up to four you choose")]
C["13_rescue"] = page("bg_ruins", ALL, '''<div class=in><h1>Health low in a fight? Your potion is there</h1>
<p class=s style="width:1640px">Unseen until you need them. Click one, or use a key: with your health full, it spends nothing.</p></div>
<div class="abs row" style="left:96px;top:420px;gap:42px;align-items:flex-start">''' + "".join(
    f'<div {PANEL}><div class=row style="justify-content:center;gap:22px;height:150px">{"".join(b(n, 140) for n in icons.split())}</div>'
    f'{bar3(art, full, "#ffd24a")}{title}</div><div class=lab style="margin:10px auto 0;width:470px;font-size:33px">{text}</div></div>'
    for icons, art, full, title, text in RESCUE) + '</div><p class="abs s" style="left:96px;bottom:74px;width:1640px">Every class has the potion and the Healthstone. Priests, paladins, druids, '
    "shamans, warlocks, warriors and mages have a spell of their own beside them.</p>" + says("Drawn illustration: a priest's, a mage's and a healer's buttons"))

# ---- 14: a healer's buttons
F = lambda k: f"<i>{k}</i>"
tri = lambda names: '<div class=row style="justify-content:center;gap:22px;height:150px">' + names + '</div>'
WORD = 'style="width:140px;text-align:center;font-size:30px;line-height:1.15;text-shadow:0 2px 5px #000"'
HEAL = [(tri(b("flashheal", 140, F("F2")) + b("greaterheal", 140, F("F3")) + b("renew", 140, F("F4"))), "ui_health", 38, "Your target under 50%",
         "Your fastest heal is there from the start. Choose up to four, each with a key."),
        (tri(b("flashheal", 140, "<u>R4</u>") + b("greaterheal", 140, "<u>R3</u>") + b("renew", 140, "<u>R6</u>")), "ui_mana", 12, "Too little mana for it",
         "A lower rank that you can still pay for comes instead."),
        (tri(b("flashheal", 140, F("F2")) + b("flashheal", 140, F("S-F2") + "<u>R4</u>") + b("flashheal", 140, F("C-F2") + "<u>R1</u>")), None, 0, "One key, three ranks",
         "The key casts the highest rank, with Shift a middle one, with Ctrl the lowest.")]
C["14_heals"] = page("bg_ship", DARK, '''<div class=in><h1>Healers: the right heal, even low on mana</h1>
<p class=s style="width:1700px">For your friendly target, else your focus, else you. Set a friend as your focus, and fight on.</p></div>
<div class="abs row" style="left:96px;top:420px;gap:42px;align-items:flex-start">''' + "".join(
    f'<div {PANEL}>{icons}' + (bar3(art, full, "#ffd24a") if art else
    f'<div class=row style="justify-content:center;gap:22px;margin-top:22px;height:35px"><span {WORD}>highest</span><span {WORD}>middle</span><span {WORD}>lowest</span></div>'
    f'<div style="font-size:40px;margin-top:17px;color:#ffd24a;{GLOW}">') + f'{title}</div><div class=lab style="margin:10px auto 0;width:490px;font-size:33px">{text}</div></div>'
    for icons, art, full, title, text in HEAL) + '</div><p class="abs s" style="left:96px;bottom:74px;width:1640px">For priests, paladins, druids and shamans. '
    "The buttons show in a fight, when they are needed. The keys work at any time.</p>" + says("Drawn illustration: a priest's buttons"))

# ---- 15: the Rescue tab, the author's own (a mage's, in the game; src/ keeps the part without the version number), and under
# it the author's buttons in two fights: all fine, then with the mana under the mark the author had set
crop("121926_213916", (886, 881, 1022, 926), "rescue_faint", (1088, 360))
crop("121926_164700", (886, 662, 1022, 707), "rescue_bright", (1088, 360))
REAL = [(850, "rescue_faint", "No need for them", "Faint or unseen: your choice."),
        (1372, "rescue_bright", "Mana under your mark", "The mana gem lights up. Click it, or press its key.")]
C["15_rescue_tab"] = page("bg_sand", ALL, '''<div class=in><div style="width:690px"><h1>You say when they come</h1>
<p class=s>Show them under 20% of your health, or at any mark from 10% to 90%. Turn each kind on or off, and give it a key.</p>
<p class=s>The key for your potion works only while your health is low: a press too many spends nothing.</p>
<p class=s>Healers choose their heals here, each with its own key.</p>
<p class=s>In the game's Edit Mode they have a box of their own: place, size, a row or a column.</p></div></div>
<img class="shot abs" src=rescue_tab.png style="left:850px;top:86px;width:1000px">''' + "".join(
    f'<div class=abs style="left:{x}px;top:584px;width:478px"><img class=shot src={f}.png style="width:478px;height:190px"><div class=h2 style="margin-top:22px">{t}</div>'
    f'<div class=lab style="margin-top:6px">{l}</div></div>' for x, f, t, l in REAL) + says("Screenshots from a mage"))

if __name__ == "__main__":
    game_art.save(SPELLS, ITEMS, ART)
    render(C)
