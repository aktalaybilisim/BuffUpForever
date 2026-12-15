"""Buff Up Forever's picture cards (CurseForge page, gallery): see gallery.py here and store-page.md in the skill.

    python tools/gallery/cards.py [02 05]   -> media/gallery/*.jpg

src/ holds crops of the author's own screenshots, all taken on a mage, and no character name. So the buttons of the other
classes are drawn here (EMBLEM): most cards show several classes, or say which one they show.
"""
import random
import sys

sys.dont_write_bytecode = True
from gallery import ALL, DARK, LEFT, NOTE, TOP, icon, page, render

LOGO = "../../../media/BuffUpForever_logo.png"  # seen from src/
KEY = "<i>C-Sp</i>"
GLOW = "text-shadow:0 2px 0 #000,0 0 12px #000"

COLOR = dict(Priest="#ffffff", Paladin="#f58cba", Druid="#ff8a2a", Shaman="#3d9bff", Warlock="#a796e0", Hunter="#abd473",
             Mage="#69ccf0", Rogue="#fff569", Warrior="#d0a77c")

# One emblem for each class, our own drawing in a 100 x 100 box: the back's two colours, then the shapes.
EMBLEM = dict(
    Priest=("#fff6d8", "#a9822e", '<path d="M50 10 57 40 88 47 57 54 50 90 43 54 12 47 43 40Z" fill="#fffdf2" stroke="#7d5c17" stroke-width="3"/>'),
    Paladin=("#ffd27a", "#8a4a12", '<path d="M50 12 82 22V50C82 70 68 82 50 90 32 82 18 70 18 50V22Z" fill="#fff0c4" stroke="#5a2d08" stroke-width="4"/>'
             '<path d="M50 24V76M32 44H68" stroke="#c07a1c" stroke-width="10" stroke-linecap="round"/>'),
    Druid=("#e58cff", "#4a1a72", '<g fill="#ffe3ff" stroke="#3a0f5c" stroke-width="3"><ellipse cx="50" cy="66" rx="22" ry="18"/>'
           '<ellipse cx="22" cy="44" rx="9" ry="13" transform="rotate(-24 22 44)"/><ellipse cx="40" cy="27" rx="9" ry="14"/>'
           '<ellipse cx="60" cy="27" rx="9" ry="14"/><ellipse cx="78" cy="44" rx="9" ry="13" transform="rotate(24 78 44)"/></g>'),
    Shaman=("#7fc4ff", "#0d2f7a", '<path d="M58 8 24 54H46L38 92 76 42H53Z" fill="#f2fbff" stroke="#0a2460" stroke-width="4" stroke-linejoin="round"/>'),
    Warlock=("#a46be8", "#1c0b38", '<path d="M50 10C58 28 78 38 78 62 78 80 66 90 50 90 34 90 22 80 22 62 22 48 34 44 34 28 44 34 46 42 46 50 52 42 54 28 50 10Z" '
             'fill="#8dff7a" stroke="#123d0c" stroke-width="4"/><path d="M50 58C56 66 60 70 60 77 60 84 56 87 50 87 44 87 40 84 40 77 40 70 46 67 50 58Z" fill="#f0ffd0"/>'),
    Hunter=("#b9d98a", "#274312", '<path d="M28 14C70 22 80 34 86 72" fill="none" stroke="#5b3411" stroke-width="9" stroke-linecap="round"/>'
            '<path d="M28 14 86 72" stroke="#f3ecd2" stroke-width="3"/><path d="M14 86 70 30" stroke="#f6f0da" stroke-width="7" stroke-linecap="round"/>'
            '<path d="M80 20 74 46 54 26Z" fill="#f6f0da" stroke="#1c300c" stroke-width="3"/>'),
    Rogue=("#8f99a6", "#14181d", '<path d="M78 12 84 18 48 62 36 50Z" fill="#f2f6fa" stroke="#10141a" stroke-width="3"/>'
           '<path d="M26 46 54 74" stroke="#d9b23a" stroke-width="9" stroke-linecap="round"/><path d="M38 62 18 82" stroke="#6b3f1a" stroke-width="11" stroke-linecap="round"/>'
           '<path d="M74 60C80 70 84 75 84 81 84 87 80 91 74 91 68 91 64 87 64 81 64 75 68 70 74 60Z" fill="#7dff5a" stroke="#143d0c" stroke-width="3"/>'),
    Warrior=("#ff9a6a", "#6a1208", '<path d="M18 40 58 24V76L18 60Z" fill="#ffe0b0" stroke="#4a0c04" stroke-width="4" stroke-linejoin="round"/>'
             '<path d="M28 63 34 86H44L40 67" fill="#c9803a" stroke="#4a0c04" stroke-width="4" stroke-linejoin="round"/>'
             '<path d="M68 38 84 28M70 50H90M68 62 84 72" stroke="#fff3d8" stroke-width="7" stroke-linecap="round"/>'),
    Wind=("#bfe9ff", "#1b4b6e", '<g fill="none" stroke="#f6fdff" stroke-width="8" stroke-linecap="round"><path d="M12 38H58C72 38 72 18 58 18 50 18 48 24 48 28"/>'
          '<path d="M12 54H76C92 54 92 76 76 76 68 76 66 70 66 66"/><path d="M12 70H44C56 70 56 88 44 88"/></g>'),
)


def b(kind, z, extra="", cls=""):
    """A button: a class's emblem, or one of the game's own from src/ (food, water, intellect)."""
    if kind == "Mage":
        kind = "intellect"
    if kind not in EMBLEM:
        return icon(kind, z, extra, cls)
    light, dark, art = EMBLEM[kind]
    return ('<span class="b %s" style="--z:%dpx;background:radial-gradient(circle at 50%% 42%%,%s 0%%,%s 78%%)">'
            '<svg viewBox="0 0 100 100" style="position:absolute;inset:6%%;width:88%%;height:88%%;filter:drop-shadow(0 2px 3px #0009)">%s</svg>%s</span>'
            % (cls, z, light, dark, art, extra))


def says(text):
    return NOTE.replace("Drawn illustration", text)


C = {}

# ---- 01: the promise, and every class in the first picture
HERO9 = [("Priest", "Fortitude, Inner Fire"), ("Paladin", "Blessings, auras"), ("Druid", "Mark of the Wild"),
         ("Shaman", "Shield, weapon imbue"), ("Warlock", "Armor, demon, stones"), ("Hunter", "Aspect, aura, pet"),
         ("Mage", "Intellect, armor"), ("Rogue", "Poisons, powder"), ("Warrior", "Food, elixirs, shout")]
C["01_hero"] = page("bg_ruins", "linear-gradient(90deg,#0a090df8 0%,#0a090df2 40%,#0a090db8 62%,#0a090d80 100%)", f'''
<img class="abs logo" src={LOGO} style="left:56px;top:24px;width:620px">
<div class=abs style="left:96px;top:640px;width:820px"><h1>Every missing buff, on one key</h1>
<div style="font-size:54px;line-height:1.1;margin-top:22px;color:#fff;text-shadow:0 3px 8px #000">For all nine classes</div>
<p class=s style="width:800px;margin-top:16px">Your party, raid, food and elixirs too. While nothing is missing, nothing is on your screen.</p></div>
<div class=abs style="left:960px;top:112px;width:880px;display:grid;grid-template-columns:repeat(3,272px);gap:44px 32px">''' + "".join(
    f'<div style="text-align:center">{b(n, 150, KEY)}<div style="font-size:38px;margin-top:20px;color:{COLOR[n]};{GLOW}">{n}</div>'
    f'<div class=lab style="font-size:27px">{t}</div></div>' for n, t in HERO9) + '</div>' + NOTE)

# ---- 02: the presses of four classes
PRESS = [("Priest", "Fortitude on you", "Inner Fire on you", "Fortitude on your party"),
         ("Paladin", "A blessing on you", "Your aura", "A blessing on your party"),
         ("Shaman", "Lightning Shield", "Windfury Weapon", "Sit down to eat and drink"),
         ("Warlock", "Demon Armor", "Summon your demon", "Make a Healthstone")]
cell = lambda t: f'<div class=plate style="width:410px;height:92px;display:grid;place-items:center;font-size:31px;box-shadow:none">{t}</div>'
C["02_one_key"] = page("bg_ruins", ALL, f'''<div class=in><h1>One key casts them all, in turn</h1>
<p class=s style="width:1560px">Each press casts the next thing your class is missing. Use any key you like, or the mouse wheel.</p></div>
<div class="abs row" style="left:494px;top:330px;gap:30px">''' + "".join(f'<div class=h2 style="width:410px;text-align:center;font-size:38px">{n} press</div>' for n in ("1st", "2nd", "3rd"))
    + '</div><div class=abs style="left:96px;top:396px;display:flex;flex-direction:column;gap:22px">'
    + "".join(f'<div class=row style="gap:30px"><div class=row style="width:368px;gap:24px">{b(n, 100, KEY)}<span style="font-size:42px;color:{COLOR[n]};{GLOW}">{n}</span></div>'
              + "".join(cell(x) for x in steps) + '</div>' for n, *steps in PRESS)
    + '</div><p class="abs s" style="left:96px;bottom:64px;width:1560px">Food and water come last of all, if you let the key use them. While you eat, it casts nothing, so you stay seated.</p>' + NOTE)

# ---- 03: for mages
FIGHT = [("fight_start", "The fight starts", "Ice Barrier's button is there at once."),
         ("fight_cooldown", "You cast it", "Its cooldown counts down on the button."),
         ("fight_shield", "The cooldown is over", "The shield and Frigid Power show big, with the time they have left.")]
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
<p class=s>They come after all your buffs, so you sit down only once.</p></div></div>
<div class="abs row" style="left:1180px;top:350px;gap:40px"><div style="text-align:center">{b("food", 270, KEY)}<div style="{name}">Food</div></div>
<div style="text-align:center">{b("water", 270)}<div style="{name}">Water</div></div></div>''' + NOTE)


# ---- 05: a priest's party
def member(n, hp, button, text):
    return (f'<div class=row style="gap:26px;height:128px"><div class=plate style="width:430px;height:104px;padding:12px 18px"><div style="font-size:30px;color:{COLOR[n]}">{n}</div>'
            f'<div style="height:30px;margin-top:8px;background:#0c0906;border:1px solid #000"><div style="height:100%;width:{hp}%;background:linear-gradient(#3f9a4a,#1f5a2a)"></div></div></div>'
            f'{button}<div class=lab style="width:360px">{text}</div></div>')


C["05_party"] = page("bg_ship", "linear-gradient(90deg,#0d0805f5 0%,#0d0805e0 40%,#0d0805b0 100%)", f'''<div class=in><div style="width:780px"><h1>Your party, beside its own frames</h1>
<p class=s>A small icon beside a player's frame means that player misses your buff: a priest's Fortitude, a druid's Mark of the Wild, a paladin's blessing, a mage's Intellect.</p>
<p class=s>Click it and it is cast on them. You never change your target, and a low level friend gets the highest rank they can take.</p></div></div>
<div class=abs style="left:960px;top:230px">{member("Druid", 92, b("Priest", 84), "Missing: click it")}{member("Hunter", 74, b("Priest", 84, "", "off"), "Out of reach: faded")}'''
    + member("Warlock", 100, b("Priest", 84, "<u>4m</u>"), "About to end: time left") + member("Warrior", 88, "", "Has it: no icon") + '</div>' + says("Drawn illustration: a priest's view"))

# ---- 06: a priest's raid
random.seed(5)
RAID = ["Warrior", "Paladin", "Hunter", "Rogue", "Priest", "Mage", "Warlock", "Druid"]
who = [COLOR[RAID[(i * 5 + i // 5) % 8]] for i in range(40)]
miss = {2, 8, 13, 19, 22, 30, 37}
grid = "".join(f'<span style="width:74px;height:46px;background:{who[i]};opacity:{1 if i in miss else .28};'
               f'{"outline:4px solid #ffd24a;outline-offset:2px" if i in miss else ""}"></span>' for i in range(40))
C["06_raid"] = page("bg_ship", DARK, f'''<div class=in><h1>A raid of 40 on one button</h1>
<p class=s style="width:1500px">One button for each buff, with how many players miss it. Every click goes to the next one within reach.</p></div>
<div class=abs style="left:96px;top:430px;display:grid;grid-template-columns:repeat(8,74px);gap:18px 20px">{grid}</div>
<div class="abs row" style="left:960px;top:430px;gap:34px">{b("Priest", 190, KEY + "<u>7</u>")}<div><div style="font-size:50px">Power Word: Fortitude</div><div class="lab bad" style="margin-top:6px">7 missing</div></div></div>
<div class="abs lab" style="left:960px;top:676px;width:860px;font-size:33px;line-height:1.42">Three or more miss it and you carry the reagent? Prayer of Fortitude, Gift of the Wild, a Greater Blessing or Arcane Brilliance is cast instead.<br><br>Paladins get a blessing for each class. Another paladin's blessing is left alone.</div>'''
    + says("Drawn illustration: a priest's view"))


# ---- 07: a shaman's buttons in the four layouts
def look(x, y, title, text, inner, h=176):
    return (f'<div class=abs style="left:{x}px;top:{y}px;width:840px"><div style="height:{h}px;display:flex;align-items:center">{inner}</div>'
            f'<div class=h2 style="margin-top:14px">{title}</div><div class=lab>{text}</div></div>')


SMALL = [("Wind", "Windfury Weapon", "3:48"), ("food", "Food", "missing"), ("water", "Water", "mana not full")]
line = lambda k, n, s, c: (f'<div class="row plate" style="width:560px;height:54px;gap:14px;padding:0 16px 0 5px;box-shadow:none">{b(k, 44)}'
                           f'<span style="font-size:27px;color:{c};flex:1">{n}</span><span class=bad style="font-size:25px">{s}</span></div>')
C["07_layouts"] = page("bg_sand", ALL, '<div class=in><h1>Four layouts, for you and for your group</h1></div>'
    + look(96, 260, "Row", "Over your action bars", f'<div class=row style="gap:20px">{b("Shaman", 120, KEY)}' + "".join(b(k, 120) for k, _, _ in SMALL) + '</div>')
    + look(1010, 210, "Next first", "The next one big with its name, the rest small",
           f'<div style="width:420px;text-align:center"><div style="font-size:34px;margin-bottom:10px;{GLOW}">Lightning Shield</div>{b("Shaman", 124, KEY)}'
           f'<div class=row style="gap:12px;margin-top:14px;justify-content:center">' + "".join(b(k, 56) for k, _, _ in SMALL) + '</div></div>', 262)
    + f'<div class="abs row" style="left:96px;top:620px;gap:34px;align-items:flex-start"><div style="display:flex;flex-direction:column;gap:14px">{b("Shaman", 82, KEY)}'
    + "".join(b(k, 82) for k, _, _ in SMALL) + '</div><div style="margin-top:6px"><div class=h2>Column</div><div class=lab>Beside your character</div></div></div>'
    + '<div class=abs style="left:1010px;top:640px;width:840px"><div style="display:flex;flex-direction:column;gap:10px">' + line("Shaman", "Lightning Shield", "missing", "#ffd24a")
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
<img class="shot abs" src=win_items.png style="left:870px;top:210px;width:980px">''')

# ---- 10: the nine classes. A * is off until the player ticks it.
ROWS = [("Priest", "Fortitude, Divine Spirit, Inner Fire, Shadow Protection*, Fear Ward*"), ("Paladin", "Blessings by class, aura, Righteous Fury*, Symbol of Divinity*"),
        ("Druid", "Mark of the Wild, Omen of Clarity (Classic Era), Thorns*, Rebirth seed"), ("Shaman", "Lightning Shield, weapon imbues, Ankh, Water Walking*, Water Breathing*"),
        ("Warlock", "Armors, demon, Healthstone, Soulstone, Unending Breath*"), ("Hunter", "Aspects, Trueshot Aura, pet"),
        ("Mage", "Arcane Intellect, armors, Ice Barrier, mana gem, Dampen Magic*"), ("Rogue", "Poisons, Flash Powder, Blinding Powder*"),
        ("Warrior", "Battle Shout*")]
C["10_classes"] = page("bg_ship", DARK, '''<div class=in><h1>All nine classes, ready when you log in</h1><p class=s style="width:1600px">It knows your buffs, your ranks, your reagents and your stones. Food, elixirs, scrolls and oils work for everyone.</p></div>
<div class=abs style="left:96px;top:356px;width:1728px">''' + "".join(
    f'<div class=row style="height:70px;border-top:1px solid #a07c3a66;gap:24px">{b(n, 52)}<span style="width:220px;font-size:38px;color:{COLOR[n]};text-shadow:0 2px 5px #000">{n}</span>'
    f'<span style="font-size:33px;text-shadow:0 2px 5px #000">{t}</span></div>' for n, t in ROWS) + '</div>' + says("* off until you tick it. The icons are drawn."))

# ---- 11
C["11_settings"] = page("bg_ruins", ALL, '''<div class=in><h1>Only what you want, set in a minute</h1><p class=s style="width:1600px">Tick your buffs, pick a look, give it a key. It can hide while you ride and in cities. Each character has its own settings.</p></div>
<div class=abs style="left:96px;top:400px;width:840px"><img class=shot src=win_buffs.png style="width:840px"><div class=lab style="margin-top:26px;font-size:34px">Your own class's buffs, here a mage's</div></div>
<div class=abs style="left:984px;top:400px;width:840px"><img class=shot src=win_look.png style="width:840px"><div class=lab style="margin-top:26px;font-size:34px">How they look and how big they are</div></div>''')

if __name__ == "__main__":
    render(C)
