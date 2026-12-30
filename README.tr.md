<p align="center"><img src="media/BuffUpForever_logo.png" width="320" alt="Buff Up Forever"></p>

# Buff Up Forever

[English](README.md) | **Türkçe**

**Dokuz sınıfın hepsi için** ([seninkinde neleri takip eder](#hangi-bufflar)). Sende eksik olan buff'lar ekranda düğme
olur. Partindekilerin eksikleri kendi parti çerçevelerinin yanında, raid'inkiler her buff için tek düğmede çıkar. Tıkla,
atılsın; ya da tek bir tuş hepsini sırayla atsın. Eksik yoksa ekranda hiçbir şey yoktur.

| Oyun | Sürüm |
|---|---|
| **WoW Forever** | 1.60.1 (interface 16001) |
| **WoW Classic Era** | 1.15.9 (interface 11509) |

Sürüm 0.2.6. Her şey oyunun içinde çalışır.

## Özellikler

### Kendi buff'ların

- **Sende eksik olan her buff bir düğme**, çerçevesiz. Tıkla, kendine atılır. Eksik yoksa ekranda hiçbir şey yoktur.
- **Bitmek üzere olanlar**: son 5 dakikada düğme kalan süresiyle geri gelir; tıkla, yenilensin. Dakikayı sen seçersin;
  istersen yalnız bitince çıkar.
- **Taşlar ve reagent'lar**: çantanda yokken düğmesi çıkar. Mage'in mana taşı, warlock'un Healthstone ve Soulstone'u
  tıklayınca yapılır; shaman'ın Ankh'ı, druid'in Rebirth tohumu ve rogue'un Flash Powder'ı almayı unutma diye çıkar.
- **Pet ve demon**: hunter'ın ya da warlock'un peti yokken düğmesi çıkar (hunter'da ölüyse Revive Pet).
- **Manan yetmiyorsa** düğmesi soluk görünür, tek tuş onu atlar ve çantandaki en iyi su çıkar.
- **Zırh, aura, aspect, silah büyüsü**: en son kullandığın önerilir.
- **Mage'lere ek, Ice Barrier**: savaş başlayınca düğmelerinin arasına girer, savaş bitene kadar durur. Atınca kalkan
  ve WoW Forever'ın Frigid Power'ı orada kalan süreleriyle büyük görünür. Kalkan gidince düğme bekleme süresiyle
  görünür. Fire Ward, Frost Ward ve Mana Shield de aynı şekilde yanlarında çıkar. Tıklayınca yine atılır.

### Her şey için tek tuş

<p align="center"><img src="media/shot_one_key.png" alt="Genel sekmesinde tuş; sıradaki buff'ın düğmesinde de yazar"></p>

- **Her basışta sıradaki eksik buff'ı atar**: önce seninkiler (mage isen en başta Ice Barrier), sonra grubunda menzilde
  olanlar, sonra bitmek üzere olanlar. Taşların, iksir, scroll ve silah yağın bütün buff'lardan sonra, yemek ve su en
  son gelir. Tuş, sırada atacağı düğmenin üstünde yazar.
- Fare tekerleği de olur; makroda `/click BuffUpForeverNext`. (Savaşta tuş kullan: orada düğme kendi makrosunu çalıştırır,
  oyun ise bir makronun ötekine basmasına izin vermez.)
- Savaşta, savaş başında sende eksik olan buff'ların her birini bir kez atar; grubundakiler için çerçevelerinin yanındaki
  düğmelere tıkla. Mage isen basışlar sırayla gider: biri Ice Barrier'ı dener, sonraki ötekilerden birini atar. Ice Barrier
  beklemedeyse bir daha bas.
- **Yiyip içerken büyü atmaz**, yani basarsan ayağa kalkmazsın. Yalnız yiyorsan suyunu da içirir.

### Savaşta: can ve mana azalınca

- **Canın %20'nin altındayken**: işine yarayanlar sırayla çıkar. Önce çantandaki en iyi healing potion, sonra Healthstone,
  sonra bekleme süreli özelliklerin, en son paladin'de Lay on Hands, mage'de Ice Block. Kullandığın gider, sıradaki gelir;
  sınıfının kendi heal'i yanlarında durur. Tıkla ya da hepsi için tek tuş kullan: aynı sırayla gider, her eşyayla birlikte
  heal'ini de atar. Lay on Hands tuşta yoktur.
- **Her düğmeye ayrı sınır**: Acil sekmesindeki "Ayrı sınırlar" düğmesi listesini açar. Örneğin potion %35'in, Divine Shield
  ise ancak %15'in altında çıkar; dokunmadığın düğme ortak sınıra uyar. Acil can tuşu canını okuyamaz: önce sınırı yüksek
  olanı kullanır, ötekileri sonraki basışlarda.
- **Potion'lardan sonra kendi özelliklerin**, her sınıf için: Acil sekmesinde tıklayarak en çok dört tane seçersin. Paladin'in Divine
  Shield'i, rogue'un Evasion'ı, warrior'ın Shield Wall'u, hunter'ın Feign Death'i, ırkının özelliği ya da büyü kitabından
  oraya sürüklediğin başka bir büyü. Hedefin kim olursa olsun sana atılır; Hammer of Justice gibileri hedefine gider.
  Warrior başka duruştaysa iki kez basar: ilk basış duruşa geçirir. Sen seçene kadar paladin, rogue, warrior, hunter,
  priest ve druid'de biri hazır gelir. Yanlarındaki kutuyu işaretlersen acil can tuşu da onları eşyalardan sonra atar.
- **Trinket'lerin**: takılı olup kullanılabilen her birinin kendi düğmesi olur, hep ya da yalnız savaşta görünür. Tek tıklamayla
  kullanılır, etkisi sürdükçe çevresi parlar. Her birinin çevresinde oyunun ekstra düğme çerçevelerinden biri durur, her
  girişte başka biri. İkisi birbirinden ayrıdır: her birini Alt basılıyken sürükle ya da yerini ve boyutunu oyunun Düzen
  Modu'nda seç. Hep aynı kalacak çerçevesini (ya da hiçbirini) orada veya ayarların Görünüm sekmesinde seçersin. Sağ
  tıklayınca menüsü açılır: her zaman göster, savaşta göster ya da gizle (gizlediğin Acil sekmesinden geri gelir). Acil can tuşu onlara dokunmaz; o sekmede işaretlersen onları
  potion'dan sonraki basışlarda kullanır.
- **Zehir, kanama, hastalık, lanet**: üzerinde biri varken onu kaldıran şey düğme olarak çıkar ve geçene kadar parlar. Önce
  sınıfının büyüsü (Purify, Cleanse, Cure Poison, Cure Disease, Remove Curse gibi), sonra First Aid'in Anti-Venom'ları,
  turnikeleri ve lapaları, sonra dwarf'ın Stoneform'u ya da orc'un Shatter Curse'ü, en son Purification Potion gibi
  potion'lar gelir. Seviyenin yetmediği ve işe yaramayan eşya atlanır. Savaşta zehir, hastalık ve lanet için çıkar; turnike ve lapa savaşta kullanılamadığı için
  onların düğmesi savaş bitince gelir. Alt basılıyken sürükle ya da Düzen Modu'nu kullan; sağ tıklayarak ya da Acil
  sekmesindeki kutudan kapatırsın. Savaşta düğme görünmezken de yerinde durur: oraya tıklama onu kullanabilir.
- **Mage'in manası %10'un altındayken**: çantandaki en iyi mana taşı. Manan bitince ya da taş kalmayınca Evocation da
  çıkar. Tuşu taşı kullanır, Evocation'ı ancak taş kullanılınca atar: manan doluyken oyun taşı kullandırmaz, ikisi de
  boşa gitmez. Taşın yoksa ikinci basışta gelir. İstersen Evocation'ı tuştan çıkarabilir ya da her ikinci basışa
  koyabilirsin. Evocation düğmesi iki tıklama ister, yanlış bir tıklama onu başlatmaz.
- **Healer'lar**: en hızlı heal'in ya da seçtiğin en çok dört heal, her birinin kendi tuşuyla. Dost hedefine, o yoksa
  focus'a, o da yoksa sana atılır; canı %50'nin (seninki %35'in) altına inince çıkar. Manan en yüksek rank'a yetmiyorsa
  yanında yettiği bir rank'ın düğmesi çıkar (R4). Tuşla: Shift orta rank'ı, Ctrl en düşüğü atar.
- **Biri ötekini kesmez**: her birinin yeri ayrıdır, hiçbir büyü durdurulmaz; mana düğmeleri de tek tuş da Evocation'ı
  kesmez.
- Hepsi penceredeki **Acil** sekmesinde: her birini aç ya da kapat, sınırları ve tuşları seç. Eksik buff düğmelerinin
  hemen üstünde çıkarlar. Can ve mana tuşları savaş dışında bir şey yapmaz. Can tuşu ve düğmeleri canın az değilken de
  bir şey harcamaz (tıklaman oyun dünyasına gider): oyun canını savaşta eklentilere söylemediği için oyunun kendi düşük
  can uyarısına bakarlar (%35'in altı). Kutusundan kapatılır; o uyarı oyunun ayarlarından kapalıysa ya da kendi sınırın
  %35'ten yüksekse her zaman çalışırlar. Alt basılıyken canın ne olursa olsun çalışırlar. Oyunun Düzen Modu'nda ayrı bir
  kutuları var: istediğin yere taşı; boyutu, hizalaması, sıra ya da sütun olması ayrıca seçilir. Konumu Sıfırla onları
  yine buff'ların üstüne alır.

<p align="center"><img src="media/shot_rescue.png" width="480" alt="Bir healer'ın Acil sekmesi: sınırlar, tuşlar ve düğme olan heal'ler"><br>
<sub>Addonun kendi penceresinden çizildi.</sub></p>

### Partin ve raid'in

- **Partininkiler**: herkesin kendi parti çerçevesinin yanında küçük simgeler. Tıkla, o kişiye atılır. Menzil dışındaysa
  soluk görünür. Düşük seviyeli oyuncuya tutacak en yüksek rütbe atılır. Duvar arkasında kalan biri ötekileri bekletmez:
  tuş sıradakine geçer. Düzen Modu'nda istediğin yere sürükle: her üyeninki kendi çerçevesine göre aynı yere gider.
- **Raid'inkiler**: her buff için tek düğme, üstünde kaç kişide eksik olduğu. Her tıklama menzildeki sıradakine gider;
  isimler ipucunda yazar. İstersen partin de böyle gösterilir.
- **Grup buff'ları**: üç ya da daha fazla kişide eksikse ve reagent'ı çantandaysa yerine Arcane Brilliance, Prayer of
  Fortitude, Gift of the Wild ya da Greater Blessing atılır.
- **Paladin**: her sınıfa bir blessing; kendiliğinden ya da senin seçtiğin. Başka bir paladinin verdiğine karışmaz;
  onu sen seçmiş olsan da eksik olan sıradakini önerir.
- **Birden fazla paladin**: addonu kullananlar kendiliğinden anlaşır, her biri başka bir blessing verir. Lider ya da ayar
  gerekmez; elle seçtiğin sende kalır. PallyPower kullanan paladinlerle de çalışır: onlara atanan onlarda kalır, sen
  eksik olanı verirsin; liderleri sana da sınıf başına atama yapabilir (tek bir oyuncuya özel atamalar okunmaz).
- **Kimde ne var**: tek başınayken her buff'ın ve eşyan, kalan süresi bir çubukta; grupta herkesin buff'ları bir
  tabloda çubuklarla, altında kimde neyin eksik olduğu.

<p align="center"><img src="media/shot_who_group.png" width="480" alt="Kimde ne var, grupta: herkesin buff'ları, kalan süreleri ve eksikler">
<img src="media/shot_who.png" width="480" alt="Kimde ne var, tek başınayken: buff'ların, eşyaların ve başkalarının verdikleri"><br>
<sub>Addonun kendi penceresinden, örnek oyuncularla çizildi.</sub></p>

### Yemek, iksir, scroll, zehir, silah yağı

<p align="center"><img src="media/shot_items.png" width="480" alt="Eşyalar sekmesi: takip ettiklerin ve çantandakiler"></p>

- **Yemek kendiliğinden**: yemek buff'ın yokken çantandaki yemek çıkar: en son yediğin, o yoksa sınıfına en uygun olan.
  Yemek ve içecek hep en sondadır; oturduğunda diğer buff'ların atılmış olur.
- **Yanında su**: manası olan sınıflarda, mana tam değilken çantandaki en iyi su yemeğin hemen yanında çıkar. Yemeğin
  düğmesi ya da tek tuş ikisini birden başlatır.
- **Manan azalınca**: manan beşte bire inince o su kendiliğinden çıkar (savaş dışında). Yirmide bire (%5) inince en öne
  geçer: tek tuş (eşyaları da kullanıyorsa) önce su içirir, sonra buff'larını atar.
- **Canın için yemek**: savaş dışında canın yarının altındaysa çantandaki en iyi düz yemek çıkar; buff yemeği yalnız düz
  yemek yoksa. Manan tam değilse su da aynı basışta içilir. WoW Forever canını eklentilerden gizler: orada oyunun kendi düşük
  can uyarısı açıkken (üçte bir civarı) böyledir. Onunla yarı arasında yemeğin düğmesini oyunun kendisi gösterir: tıkla. Tek
  tuş o arada yalnız su içerken yedirir (canın yarının biraz üstündeyken de olabilir). Canın ya da manan dolarken o düğme
  görünmeden orada durur; yerine sol tıklarsan kullanılır.
- **Senin seçtiklerin**: çantandaki iksir, scroll, zehir, silah yağı ya da yemeğe tıkla ya da listeye sürükle. Buff'ı
  yokken ve çantandayken düğmesi çıkar. Sırayı sürükleyerek değiştirirsin.
- Yağ, zehir ve WoW Forever'ın silaha büyü veren scroll'ları için **ana el, yan el ya da iki el** seçilir.
  Birbirini silen ikisi (iki yağ, iki scroll) birlikte çıkmaz: ikincisi, birincisi çantanda bitince gelir.
- **Şu an kullanamadığın eşya atlanır**: seviyen yetmiyorsa ya da taş silahına sürülmüyorsa. Listende gri durur,
  kullanabileceğin zaman kendiliğinden geri gelir.
- Her yerde, şehir ve han dışında ya da yalnız zindanda çıkarlar; sen seçersin. İstersen tek tuş bunları da kullanır: yalnız
  eşyalar kaldığında ilk basışta bir kez sorar.

### Dört diziliş, iki skin

<p align="center"><img src="media/gallery/07_layouts.jpg" width="640" alt="Dört diziliş: sıra, sütun, sıradaki ve liste"></p>
<p align="center"><img src="media/gallery/08_skins.jpg" width="640" alt="İki skin: Oyun ve Cooldown"></p>

- **Dizilişler**, seninkiler ve grubunkiler için ayrı ayrı: sıra; sütun; her buff'ın adını, altında da kalan süresini,
  grubunda kimde eksik olduğunu ya da şu an neden atılamadığını yazan liste; ya da sıradaki büyük ve adıyla, kalanlar altında küçük.
  Bu ad gizlenebilir, seninkilerde ve grubunkilerde ayrı ayrı.
- **Skinler**: oyunun çanta düğmelerinin bronz çerçevesi ya da oyunun kendi Cooldown Manager'ının görünümü. Bütün barlara
  birden ya da her bara ayrı seçilir.
- **Boyut ve yer**: %50 ile %150 arası; Alt + sürükle ile ya da oyunun Düzen Modu'nda taşınır. Senin buff'ların, grubunkiler,
  parti çerçevelerinin yanındaki simgeler, acil düğmeler, her trinket ve zehir düğmeleri ayrı ayrıdır: birini değiştirince ötekiler olduğu gibi kalır. Her dizilişin
  ve her Düzen Modu düzeninin yeri de ayrıdır.
- **Mıknatıs**: Düzen Modu'nda düğmeler ızgaraya, ekranın ortasına ve yanlarındaki barlara oturur; oyunun kırmızı çizgisi
  nereye oturacağını gösterir.
- **Sol, orta ya da sağ ve ne zaman görünecekleri**: Düzen Modu'nda düğmeleri seç. Her zaman, savaşta, savaş dışında,
  grupta ya da zindan ve raid'de.

### Yalnız istediğin kadarı

<p align="center"><img src="media/shot_buffs.png" width="480" alt="Buff'lar sekmesi: kimin eksikleri çıksın, hangileri takip edilsin"></p>

- Her buff açılıp kapatılır; seninkiler, partininkiler ve raid'inkiler de öyle. Özel durum buff'ları baştan kapalıdır.
- Bir düğmeye Shift + sağ tık: o buff artık takip edilmez.
- Binekteyken ya da şehirde ve handa hepsi gizlenebilir. (Ice Barrier'ın büyük simgeleri şehirde kalır.)
- Ayarlar her karakterin kendisinindir. Pencere Türkçe ve İngilizcedir.

### WoW Forever'ın kendi kuralları

- Seninkinden güçlü bir kamp buff'ı varken uyarmaz.
- Oyunun buff'ları eklentilerden gizlediği yerde (savaşlar ve savaş alanları) tahmin yürütmez, yalnız kesin bildiğini
  gösterir.

## Hangi buff'lar

| Sınıf | Takip edilenler |
|---|---|
| Priest | Power Word: Fortitude, Divine Spirit, Inner Fire, Touch of Weakness, Shadowguard · *baştan kapalı:* Shadow Protection, Fear Ward |
| Paladin | Blessing'ler, aura · *kapalı:* Righteous Fury, Symbol of Divinity |
| Druid | Mark of the Wild, Omen of Clarity (Classic Era), Rebirth tohumu · *kapalı:* Thorns |
| Shaman | Lightning Shield, silah büyüsü, Ankh · *kapalı:* Water Walking, Water Breathing |
| Warlock | Zırh, demon, Healthstone, Soulstone · *kapalı:* Unending Breath, Detect Invisibility |
| Hunter | Aspect, Trueshot Aura, pet |
| Mage | Arcane Intellect, zırh, Ice Barrier, mana taşı · *kapalı:* Dampen Magic, Amplify Magic |
| Rogue | Zehirler (Eşyalar sekmesi), Flash Powder · *kapalı:* Blinding Powder |
| Warrior | *kapalı:* Battle Shout |

Zırh, aura, aspect, silah büyüsü ve demon'larda en son kullandığın önerilir. Arcane Intellect ve Divine Spirit warrior
ve rogue'ları atlar.

## Kurulum

`BuffUpForever` klasörünü oyunun `Interface\AddOns` klasörüne (`_forever_` ya da `_classic_era_`) kopyala ve oyunu başlat.
İlk kurulumdan sonra oyunu tamamen kapatıp açmak gerekir; `/reload` yetmez.

## Komutlar

| Komut | |
|---|---|
| `/bu` | pencere |
| `/bu kim` | kimde ne var |
| `/bu kilit` | düğmelerin yerini kilitler |
| `/bu reset` | düğmeleri ilk yerine koyar |
| `/bu minimap` | minimap düğmesini gösterir ya da gizler (üstüne Shift + sol tık da gizler) |
| `/bu lang tr` · `/bu lang en` | dil |
| `/bu rapor` | eklentinin ne gördüğü, hata bildirirken |
| `/bu harf` | ş, ğ, ı harflerini olduğu gibi yazar (oyunun yazı tipinde yoklar, kutu görünebilirler) |

Bir düğmeye Shift + sağ tık: o buff artık takip edilmez. Alt + sürükle: düğmeler taşınır; oyunun Düzen Modu'nda da
taşınır, boyutlanır ve dizilişleri değişir. Diziliş, skin, boyut ve yer pencerenin Görünüm sekmesindedir.

## Oyunun izin vermedikleri

- Eklenti kendiliğinden büyü atamaz. Her buff senin tıklaman ya da tuşunla atılır.
- Savaşta hiçbir düğme çıkamaz, yer değiştiremez, değişemez. Düğmeler savaş başladığındaki gibi kalır, attıkların solar.
  Bu yüzden acil düğmeler savaşın başından beri yerlerindedir, gerekene kadar görünmezler. Oraya tıklaman gerekmeyenleri
  geçer: can düğmeleri tıklamayı yalnız canın azken alır (bunu kapatmadıysan ve sınırın %35'ten yüksek değilse), heal
  düğmeleri bir de dost hedefin ya da focus'un varken, onun canı ne olursa olsun. İkisi de yokken sana heal en erken
  %35'te görünür. Mana düğmeleri her tıklamayı alır, çünkü oyunda düşük mananın belirtisi yok (Evocation iki tıklama
  ister): sık tıkladığın bir yerdeyseler Düzen Modu'nda başka yere koy. İstersen sıradaki savaş boyunca dursun:
  canın ne olursa olsun tıklanır, gerekince çevresi parlar. Sırası gelmeyenin boş yerine sol tıklama bir şey yapmaz.
- Manan azken tuş kendiliğinden düşük rank'a geçemez: oyun, atılamayan bir büyüden sonra ikincisini denemez. Shift, Ctrl ve
  düşük rank düğmeleri bunun için.
- WoW Forever kimsenin canını ve manasını eklentilere söylemez. Acil düğmeleri senin sınırında oyunun kendisi gösterir;
  tuşları oyunun düşük can uyarısına bakabilir. Düşük mana için oyunda böyle bir uyarı yok.
- WoW Forever'da buff'lar savaşta, savaş alanlarında ise hep eklentilerden gizlidir. Orada eklenti en son gördüğüne ve
  senin attıklarına göre çalışır. (Mage kalkanlarının büyük simgelerini oyunun kendisi çizer.)
- İngilizce olmayan bir istemcide yemek ve iksirlerin metni okunamaz. İksirlerini listeye kendin sürükle; yemeklerden
  hangisinin sınıfına en uygun olduğunu bilemez.

## Geliştiriciler için

```
BuffUpForever/     eklenti: Data.lua (tablolar), Parser.lua (saf kurallar), Core.lua (kimde ne eksik), Buttons.lua, Rescue.lua
                   (savaşta can ve mana), Window.lua
tools/test/        npm install, npm test: yazım denetimi, birim testleri ve gerçeği gibi büyü atan, reddeden, gizleyen sahte oyun
tools/package.ps1  .release/BuffUpForever-<sürüm>.zip dosyasını hazırlar
tools/make_logo.py logoyu çizer
```

Lisans: [MIT](LICENSE). Düzen Modu desteği [LibEditMode](https://github.com/p3lim-wow/LibEditMode) ile (kendi lisansı
klasöründe).
