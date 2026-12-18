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

Sürüm 0.1.9. Her şey oyunun içinde çalışır.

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
- **Mage'lere ek, Ice Barrier**: savaş başlayınca düğmelerinin arasına girer, bekleme süresiyle birlikte savaş bitene
  kadar durur. Bekleme süresi bitince kalkan ve WoW Forever'ın Frigid Power'ı orada kalan süreleriyle büyük görünür.
  Tıklayınca yine atılır. Savaş dışında hemen görünürler.

### Her şey için tek tuş

<p align="center"><img src="media/shot_one_key.png" alt="Genel sekmesinde tuş; sıradaki buff'ın düğmesinde de yazar"></p>

- **Her basışta sıradaki eksik buff'ı atar**: önce seninkiler, sonra grubunda menzilde olanlar, sonra bitmek üzere
  olanlar, sonra (mage isen) Ice Barrier. Taşların, iksir, scroll ve silah yağın bütün buff'lardan sonra, yemek ve su en
  son gelir. Tuş, sırada atacağı düğmenin üstünde yazar.
- Fare tekerleği de olur; makroda `/click BuffUpForeverNext`.
- Savaşta, mage isen Ice Barrier'ı atar. O beklemedeyken, savaş başında eksik olan buff'larını birer kez atar.
- **Yiyip içerken büyü atmaz**, yani basarsan ayağa kalkmazsın. Yalnız yiyorsan suyunu da içirir.

### Partin ve raid'in

- **Partininkiler**: herkesin kendi parti çerçevesinin yanında küçük simgeler. Tıkla, o kişiye atılır. Menzil dışındaysa
  soluk görünür. Düşük seviyeli oyuncuya tutacak en yüksek rütbe atılır. Duvar arkasında kalan biri ötekileri bekletmez:
  tuş sıradakine geçer.
- **Raid'inkiler**: her buff için tek düğme, üstünde kaç kişide eksik olduğu. Her tıklama menzildeki sıradakine gider;
  isimler ipucunda yazar. İstersen partin de böyle gösterilir.
- **Grup buff'ları**: üç ya da daha fazla kişide eksikse ve reagent'ı çantandaysa yerine Arcane Brilliance, Prayer of
  Fortitude, Gift of the Wild ya da Greater Blessing atılır.
- **Paladin**: her sınıfa bir blessing; kendiliğinden ya da senin seçtiğin. Başka bir paladinin verdiğine karışmaz.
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
- **Senin seçtiklerin**: çantandaki iksir, scroll, zehir, silah yağı ya da yemeğe tıkla ya da listeye sürükle. Buff'ı
  yokken ve çantandayken düğmesi çıkar. Sırayı sürükleyerek değiştirirsin.
- Yağ, zehir ve WoW Forever'ın silaha büyü veren scroll'ları için **ana el, yan el ya da iki el** seçilir.
  Birbirini silen ikisi (iki yağ, iki scroll) birlikte çıkmaz: ikincisi, birincisi çantanda bitince gelir.
- Her yerde, şehir ve han dışında ya da yalnız zindanda çıkarlar; sen seçersin. İstersen tek tuş bunları da kullanır.

### Dört diziliş, iki skin

<p align="center"><img src="media/gallery/07_layouts.jpg" width="640" alt="Dört diziliş: sıra, sütun, sıradaki ve liste"></p>
<p align="center"><img src="media/gallery/08_skins.jpg" width="640" alt="İki skin: Oyun ve Cooldown"></p>

- **Dizilişler**, seninkiler ve grubunkiler için ayrı ayrı: sıra; sütun; her buff'ın adını ve durumunu yazan liste
  ("eksik", kalan süresi, kaç kişide eksik olduğu); ya da sıradaki büyük ve adıyla, kalanlar altında küçük.
- **Skinler**: oyunun çanta düğmelerinin bronz çerçevesi ya da oyunun kendi Cooldown Manager'ının görünümü.
- **Boyut ve yer**: %50 ile %150 arası; Alt + sürükle ile ya da oyunun Düzen Modu'nda taşınır. Her dizilişin ve her Düzen
  Modu düzeninin yeri ayrıdır.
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
- WoW Forever'da buff'lar savaşta, savaş alanlarında ise hep eklentilerden gizlidir. Orada eklenti en son gördüğüne ve
  senin attıklarına göre çalışır. (Büyük görünen Ice Barrier ve Frigid Power'ı oyunun kendisi çizer.)
- İngilizce olmayan bir istemcide yemek ve iksirlerin metni okunamaz. İksirlerini listeye kendin sürükle; yemeklerden
  hangisinin sınıfına en uygun olduğunu bilemez.

## Geliştiriciler için

```
BuffUpForever/     eklenti: Data.lua (tablolar), Parser.lua (saf kurallar), Core.lua (kimde ne eksik), Buttons.lua, Window.lua
tools/test/        npm install, npm test: yazım denetimi, birim testleri ve gerçeği gibi büyü atan, reddeden, gizleyen sahte oyun
tools/package.ps1  .release/BuffUpForever-<sürüm>.zip dosyasını hazırlar
tools/make_logo.py logoyu çizer
```

Lisans: [MIT](LICENSE). Düzen Modu desteği [LibEditMode](https://github.com/p3lim-wow/LibEditMode) ile (kendi lisansı
klasöründe).
