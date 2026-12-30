<p align="center"><img src="media/BuffUpForever_logo.png" width="320" alt="Buff Up Forever"></p>

# Buff Up Forever

**English** | [Türkçe](README.tr.md)

**For all nine classes** ([what it tracks for yours](#which-buffs)). The buffs you are missing show as buttons on your
screen. Your party's show beside their party frames, a raid's on one button for each buff. Click one to cast it, or let
one key cast them all in turn. While nothing is missing, nothing is on the screen.

| Game | Client |
|---|---|
| **WoW Forever** | 1.60.1 (interface 16001) |
| **WoW Classic Era** | 1.15.9 (interface 11509) |

Version 0.2.6. Everything runs inside the game.

## Features

### Your own buffs

- **A button for each buff missing on you**, with no frame around it. Click it and it is cast on you. When nothing is
  missing, nothing is on the screen.
- **About to end**: in a buff's last 5 minutes its button comes back with the time left; click it to renew. Choose the
  minutes, or have buttons only once a buff is gone.
- **Stones and reagents**: a button while there is none in your bags. A mage's mana gem, a warlock's Healthstone and
  Soulstone are made with a click; a shaman's Ankh, a druid's Rebirth seed and a rogue's Flash Powder are a reminder to
  buy some.
- **Pets and demons**: a button while a hunter's or a warlock's pet is missing (a hunter: Revive Pet when it is dead).
- **No mana for it**: its button is faded, the one key passes over it, and the best water in your bags shows.
- **Armors, auras, aspects, imbues**: the one you used last is offered.
- **Ice Barrier, an extra for mages**: joins your buttons as a fight starts and stays until it ends. Cast it, and the
  shield and WoW Forever's Frigid Power show there big, with the time each has left. Once the shield is gone, the button
  is seen with its cooldown. Fire Ward, Frost Ward and Mana Shield show beside them in the same way. A click still casts.

### One key for everything

<p align="center"><img src="media/shot_one_key.png" alt="The key on the General tab, written on the button it casts next"></p>

- **Each press casts the next missing buff**: first yours (a mage's Ice Barrier before the rest), then those of your group
  within reach, then the ones about to end. Your stones, elixirs, scrolls and oils come after all buffs, food and water
  last. The key is written on the button it casts next.
- A mouse wheel works too, and so does `/click BuffUpForeverNext` in a macro. (In a fight use a key: there the button runs a
  macro of its own, and the game lets no macro press another one.)
- In a fight it casts each buff of yours that was missing as the fight began, once; for your group click the buttons beside
  their frames. A mage's presses go in turn: one tries Ice Barrier, the next one casts one of the others. While Ice Barrier
  is on cooldown, press once more.
- **While you eat or drink it casts nothing**, so pressing it does not have you stand up. If you only eat, it has you drink
  too.

### In a fight: health and mana low

- **Your health under 20%**: what helps shows, one after the other. First the best healing potion in your bags, then the
  Healthstone, then what has a cooldown, and last a paladin's Lay on Hands or a mage's Ice Block. What you used goes and
  the next one comes; your class's own heal stands beside them. Click them, or use one key for all: it goes in the same
  order, and casts your heal with each item. Lay on Hands is not on the key.
- **A mark for each button**: "Separate marks" on the Rescue tab opens a list of them. The potion can show under 35% and
  Divine Shield only under 15%, for example; one you leave alone goes by the mark for all. The key for your health cannot
  read your health: it uses what has the higher mark first, the rest with the next presses.
- **Your own abilities after the potions**, for every class: up to four, chosen with a click on the Rescue tab. A paladin's Divine
  Shield, a rogue's Evasion, a warrior's Shield Wall, a hunter's Feign Death, your race's own, or any other spell you drag
  there from your spellbook. They are cast on you, whoever your target is; one like Hammer of Justice goes at your target. A
  warrior in another stance presses twice: the first press takes the stance. Until you choose, a paladin, a rogue, a
  warrior, a hunter, a priest and a druid have one there already. Tick the box beside them and the key for your health casts
  them too, after the potion and the Healthstone.
- **Your trinkets**: each one you wear that can be used has a button of its own on the screen, always or in a fight only. One
  click uses it, and it glows for as long as its effect lasts. Around each is one of the frames of the game's extra button,
  another one with each login. The two are apart: drag each with Alt held, or choose its place and size in the game's Edit
  Mode. One frame for good, or none, is chosen there or on the Look tab of the settings. Right click one for its menu: always shown, shown in a fight, or hidden (the Rescue
  tab brings it back). The key for your health leaves them alone, unless you tick on that tab that it uses them after the potion.
- **Poison, bleeding, disease, curse**: while you have one on you, what takes it off shows as a button and glows until it is
  gone. A spell of your class comes first (Purify, Cleanse, Cure Poison, Cure Disease, Remove Curse and so on), then First
  Aid's Anti-Venoms, tourniquets and poultices, then a dwarf's Stoneform or an orc's Shatter Curse, then potions such as the
  Purification Potion. An item your level is too low for is passed over, and so is one that did not help. In a fight you see it for a
  poison, a disease and a curse; the tourniquets and poultices cannot be used in one, so their button comes when it is
  over. Drag it with Alt held, or use Edit Mode; a right click, or the box on the Rescue tab, turns it off. In a fight the
  button is in its place even while you see none: a click there may use it.
- **A mage's mana under 10%**: the best mana gem in your bags. With the mana gone, or no gem left, Evocation shows too.
  Their key uses the gem, and casts Evocation only once that went off: with full mana the game refuses the gem, so
  neither is wasted. With no gem it takes a second press. You can also keep Evocation off the key, or have it with every
  second press. Evocation's button takes two clicks, so that a stray one does not start it.
- **Healers**: your fastest heal, or up to four you choose, each with a key of its own. It goes on your friendly target,
  else your focus, else you, and shows when their health is under 50% (yours: under 35%). With too little mana for the
  highest rank, the button of a lower one you can pay for shows next to it (R4). With the key, Shift casts the middle
  rank and Ctrl the lowest.
- **None cuts off another**: each has its own place, no cast is stopped, and neither the mana buttons nor the one key break
  off Evocation.
- All on the window's **Rescue** tab: turn each on or off, choose the marks and the keys. They stand right over the
  buttons of your missing buffs. The keys for your health and mana do nothing out of a fight. The key and the buttons
  for your health do nothing while it is not low (a click goes to the game world): they go by the game's own low health
  warning (under 35%), as the game does not tell addons your health in a fight. A box turns that off; with the warning
  off in the game's settings, or your own mark above 35%, they always work. With Alt held they work at any health. In
  the game's Edit Mode they have a box of their own: put them anywhere, with their own size, side, and a row or a
  column. Reset Position takes them back over your buffs.

<p align="center"><img src="media/shot_rescue.png" width="480" alt="The Rescue tab of a healer: the marks, the keys, and the heals that are buttons"><br>
<sub>Drawn from the addon's own window.</sub></p>

### Your party and raid

- **Your party's**: small icons beside each one's own party frame. Click one and it is cast on that player. Faded while
  out of reach. A low level player gets the highest rank that lands on them. Someone behind a wall does not hold up the
  others: the key goes on with the next one. In Edit Mode drag them where you like: every member's go to the same place by
  that one's frame.
- **A raid's**: one button for each buff, with how many players miss it. Each click goes to the next one within reach;
  the tooltip has their names. Your party can be shown this way too.
- **Group versions**: when three or more miss a buff and its reagent is in your bags, Arcane Brilliance, Prayer of
  Fortitude, Gift of the Wild or a Greater Blessing is cast instead.
- **Paladins**: a blessing for each class, chosen by itself or by you. A blessing another paladin already gave is left
  alone, and the next one that is missing is offered, also where you chose that one.
- **More than one paladin**: those who have the addon agree by themselves, and each gives a class another blessing. Nobody
  has to lead or set anything, and what you choose stays yours. It also works with paladins who use PallyPower: theirs
  stays as assigned, you give what is missing, and their leader can assign you a blessing for a class (not for a single
  player).
- **Who has what**: alone, each of your buffs and items with the time left in a bar; in a group, a table with a bar
  for each buff of each player, and who misses what under it.

<p align="center"><img src="media/shot_who_group.png" width="480" alt="Who has what, in a group: each player's buffs with the time left, and who misses what">
<img src="media/shot_who.png" width="480" alt="Who has what, on your own: your buffs, your items and what others gave you"><br>
<sub>Drawn from the addon's own window, with example players.</sub></p>

### Food, elixirs, scrolls, poisons, oils

<p align="center"><img src="media/shot_items.png" width="480" alt="The Items tab: the items you track, and those in your bags"></p>

- **Food by itself**: while you are not Well Fed, the food in your bags is offered: the one you ate last, else the best
  one for your class. Food and drinks always come last, so you sit down when everything else is on.
- **Water beside it**: a class with mana gets the best water in its bags next to the food while its mana is not full. One
  press of the food or the one key starts both.
- **Low mana**: with a fifth of your mana left, that water shows by itself, out of a fight. With a twentieth left it comes
  first: the one key (when it uses your items too) has you drink, then it casts your buffs.
- **Food for your health**: with your health under half out of a fight, the best plain food in your bags shows; a buff food
  only when you have no plain one. With your mana not full the water goes with it, in one press. WoW Forever hides your health:
  there this is so once the game's own low health warning is on (about a third). Between that and half the game itself shows
  the food's button: click it. The one key eats it there only while you drink (it may do so a little above half as well).
  While your health or mana still rises, that button is there unseen, and a left click on its place uses it.
- **The ones you choose**: click an elixir, a scroll, a poison, a weapon oil or a food in your bags, or drag it into the
  list. Its button shows while its buff is missing and it is in your bags. The order is yours to drag.
- **Main hand, off hand or both** for weapon oils, poisons and WoW Forever's scrolls that imbue a weapon. Two that would
  wipe each other (two oils, two scrolls) are never both offered: the second waits until you have none of the first.
- **What you cannot use now is passed over**: an item your level is too low for, or a stone that does not go on your weapon.
  It stays grey on your list and comes back by itself once you can use it.
- They show everywhere, not in cities and inns, or only in dungeons, as you like. The one key can use them too: it asks once,
  at the first press with only items left.

### Four layouts, two skins

<p align="center"><img src="media/gallery/07_layouts.jpg" width="640" alt="The four layouts: row, column, next first and list"></p>
<p align="center"><img src="media/gallery/08_skins.jpg" width="640" alt="The two skins: Game and Cooldown"></p>

- **Layouts**, one for yours and one for the group's: a row; a column; a list with each buff's name and under it the time
  left, who in your group misses it, or why it cannot be cast now; or the next one big with its name and the rest small under it.
  That name can be hidden, for yours and the group's apart.
- **Skins**: the bronze frame of the game's bag buttons, or the look of the game's own Cooldown Manager. For all bars at
  once, or another one for each.
- **Size and place**: 50% to 150%, moved with Alt + drag or in the game's Edit Mode. Your buffs, the group's, the icons beside
  the party frames, the rescue buttons, each trinket and the cures are bars of their own: a change of one leaves the others alone. Each layout has a
  place of its own, and so does each Edit Mode layout.
- **Magnets**: in Edit Mode the buttons land on the grid, the middle of the screen and the bars beside them, with the
  game's red line.
- **Left, center or right, and when they show**: pick the buttons in Edit Mode. Always, in a fight, out of a fight, in a
  group or in dungeons and raids.

### Only what you want

<p align="center"><img src="media/shot_buffs.png" width="480" alt="The Buffs tab: whose buffs show, and which are tracked"></p>

- Every buff can be turned on or off, and so can yours, your party's and your raid's. Buffs for special situations start
  off.
- Shift + right click a button: that buff is not tracked any more.
- Hide everything while riding, or in cities and inns. (Ice Barrier's big icons stay in cities.)
- Settings are each character's own. The window is in English and Turkish.

### WoW Forever's own rules

- A camp's buff that is stronger than yours is not nagged about.
- Where the game hides buffs from addons (fights and battlegrounds), nothing is guessed: only what is certain is shown.

## Which buffs

| Class | Tracked |
|---|---|
| Priest | Power Word: Fortitude, Divine Spirit, Inner Fire, Touch of Weakness, Shadowguard · *off at first:* Shadow Protection, Fear Ward |
| Paladin | Blessings, aura · *off:* Righteous Fury, Symbol of Divinity |
| Druid | Mark of the Wild, Omen of Clarity (Classic Era), Rebirth seed · *off:* Thorns |
| Shaman | Lightning Shield, weapon imbue, Ankh · *off:* Water Walking, Water Breathing |
| Warlock | Armor, demon, Healthstone, Soulstone · *off:* Unending Breath, Detect Invisibility |
| Hunter | Aspect, Trueshot Aura, pet |
| Mage | Arcane Intellect, armor, Ice Barrier, mana gem · *off:* Dampen Magic, Amplify Magic |
| Rogue | Poisons (the Items tab), Flash Powder · *off:* Blinding Powder |
| Warrior | *off:* Battle Shout |

Of armors, auras, aspects, imbues and demons, the one you used last is offered. Arcane Intellect and Divine Spirit skip
warriors and rogues.

## Installation

Copy the `BuffUpForever` folder into the game's `Interface\AddOns` folder (`_forever_` or `_classic_era_`) and start the
game. After the first installation a full restart is needed; `/reload` is not enough.

## Commands

| Command | |
|---|---|
| `/bu` | the window |
| `/bu who` | who has what |
| `/bu lock` | locks the buttons' place |
| `/bu reset` | puts the buttons back in their first place |
| `/bu minimap` | shows or hides the minimap button (Shift + left click on it hides it too) |
| `/bu lang tr` · `/bu lang en` | the language |
| `/bu report` | what the addon sees, for a bug report |

Shift + right click a button: that buff is not tracked any more. Alt + drag: move the buttons; they can also be moved,
resized and given another layout in the game's Edit Mode. Layout, skin, size and place are on the window's Look tab.

## What the game does not allow

- An addon cannot cast by itself. Every buff is your own click or key press.
- In a fight no button may appear, move or change. The buttons stay as they were when it started, and the ones you cast
  fade. So the rescue buttons are in their place from the start of the fight, unseen until they are needed, and a left
  click there goes past those you do not need: the health buttons take clicks only while your health is low (unless you
  turned that off, or your mark is above 35%), the heal buttons also while you have a friendly target or focus, at any
  health of theirs. With neither, a heal for you shows under 35% at the soonest. The mana buttons take every click, as
  the game has no sign for low mana (Evocation wants two): if you click there often, put them elsewhere in Edit Mode.
  You can have the next one there all through the fight instead: it takes your click at any health and glows while you
  need it. A left click on the empty place of one that waits for its turn does nothing.
- A key cannot choose a lower rank by itself when your mana is low: the game tries no second spell after one that failed.
  That is what Shift, Ctrl and the buttons of the lower ranks are for.
- On WoW Forever addons are not told how much health or mana anyone has. The game itself shows the rescue buttons at your
  mark. What their keys can go by is on the Rescue tab: the game's own warning for low health, and nothing for low mana.
- On WoW Forever buffs are hidden from addons in fights, and in battlegrounds all along. There the addon goes by what it
  saw last and by your own casts. (The big icons of a mage's shields: the game itself draws those.)
- On a client in another language than English the text of food and elixirs cannot be read. Drag your elixirs into the
  list yourself; of the food it cannot tell the best one for your class.

## For developers

```
BuffUpForever/     the addon: Data.lua (tables), Parser.lua (pure rules), Core.lua (who misses what), Buttons.lua, Rescue.lua
                   (health and mana low in a fight), Window.lua
tools/test/        npm install, npm test: syntax check, unit tests, and a fake game that casts, refuses and hides like the real one
tools/package.ps1  builds .release/BuffUpForever-<version>.zip
tools/make_logo.py draws the logo
```

License: [MIT](LICENSE). Edit Mode support uses [LibEditMode](https://github.com/p3lim-wow/LibEditMode) (its own license
is in its folder).
