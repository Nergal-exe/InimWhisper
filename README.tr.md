<p align="center"><img src="assets/logo-512.png" width="200" alt="InimWhisper logosu"></p>

<h1 align="center">InimWhisper — Türkçe kullanım kılavuzu</h1>

<p align="center">
World of Warcraft: Forever sohbetini 26 dilde oku ve yanıtla.<br>
Bir WoW eklentisi (addon) + ücretsiz bir Windows programı.
</p>

<p align="center"><img src="assets/screenshots/game-window.png" width="900" alt="Oyun içindeki InimWhisper penceresi ve yanında programın çeviri kutusu"></p>

**InimWhisper**, oyundan çıkmadan yabancı oyuncularla yazışmanı sağlar. İki
parçadan oluşur:

- **Addon**: oyuna mesajlaşma uygulaması gibi bir pencere ekler (`/iw w`).
  Her fısıltı, Battle.net fısıltısı, grup sohbeti ve kanal ayrı bir konuşma
  olarak durur. Kendi dilinde yazıp **Enter**'a basarsın, çeviri hazır
  olunca **Ctrl+V**'ye basarsın ve mesaj gider.
- **Masaüstü programı** (Windows; macOS için deneme sürümü): çeviriyi yapar. Addon'un ekrana çizdiği
  sohbeti okur, seçtiğin motorlarla çevirir (ücretsizler anahtar istemez) ve
  çevirileri addon penceresinin hemen yanındaki küçük kutuda ya da kendi
  penceresinde gösterir.

Bir İspanyol oyuncu *"hola! vienes a la mazmorra? nos falta tanque"* yazar.
Sen *"Merhaba! zindana gelecek misin? tankımız yok"* okursun, *"geliyorum, 2
dk"* yazıp Enter ve Ctrl+V'ye basarsın; Pedro *"voy, 2 minutos"* alır.

InimWhisper **oyun dosyalarını okumaz veya değiştirmez, oyun belleğine
erişmez, oyuna klavye ya da fare girdisi göndermez ve hiçbir oynanışı
otomatikleştirmez.** Her mesajı sen başlatırsın.

> **Sorumluluk reddi:** InimWhisper bağımsız ve resmî olmayan bir projedir.
> Blizzard Entertainment onu incelemedi ve onaylamadı. Kullanmanın riski sana
> aittir. Blizzard'ın InimWhisper nedeniyle uygulayabileceği uyarı, hesap
> askıya alma ya da ban gibi yaptırımlardan geliştiriciler sorumlu değildir.
> [Metnin tamamı](#sorumluluk-reddi-blizzard-yaptırımları).

English documentation: **[README.md](README.md)**

---

## İçindekiler

- [Hızlı başlangıç](#hızlı-başlangıç)
- [Nasıl çalışır?](#nasıl-çalışır)
- [Oyun içi pencere](#oyun-içi-pencere)
  - [Konuşmalar ve sekmeler](#konuşmalar-ve-sekmeler)
  - [Yanıt yazma ve çevirme](#yanıt-yazma-ve-çevirme)
  - [Eşya, büyü ve görev linkleri](#eşya-büyü-ve-görev-linkleri)
  - [Hazır yanıtlar ve şablonlar](#hazır-yanıtlar-ve-şablonlar)
  - [İlan özeti (ticaret kanalı)](#ilan-özeti-ticaret-kanalı)
  - [Arama](#arama)
  - [Kişiler: not, davet, engelleme](#kişiler-not-davet-engelleme)
  - [Bildirimler](#bildirimler)
  - [Spam filtresi](#spam-filtresi)
  - [Görünüm: tema, sekmeler, düğme simgesi](#görünüm-tema-sekmeler-düğme-simgesi)
  - [Sabitlenen ve etiketlenen mesajlar](#sabitlenen-ve-etiketlenen-mesajlar)
  - [Addon ayarlarının tamamı](#addon-ayarlarının-tamamı)
- [Çeviri kutusu](#çeviri-kutusu)
- [Masaüstü programı](#masaüstü-programı)
- [İsteğe bağlı özellikler](#i̇steğe-bağlı-özellikler)
- [Çeviri motorları](#çeviri-motorları)
- [Oyun içi komutlar](#oyun-içi-komutlar)
- [Kurulum](#kurulum)
- [Güvenlik, gizlilik ve Blizzard kuralları](#güvenlik-gizlilik-ve-blizzard-kuralları)
- [Sorun giderme](#sorun-giderme)
- [Sık sorulanlar](#sık-sorulanlar)

---

## Hızlı başlangıç

1. **Addon'u kur.** [Son sürümdeki](../../releases/latest)
   `InimWhisper-addon.zip` içindeki `InimWhisper` klasörünü
   `World of Warcraft\_forever_\Interface\AddOns\` içine kopyala.
2. **Programı çalıştır.** Aynı sürümden `InimWhisper.exe`'yi indir, kendine
   ait bir klasöre koy ve aç. Ücretsiz Google motoruyla hemen çalışır; oyun
   argosunu daha iyi anlaması için ücretsiz bir Gemini anahtarı ekleyebilirsin.
3. **WoW'u "Pencere" (Windowed) ya da "Pencere (Tam ekran)" modunda aç** ve
   giriş yap. Programın alt çubuğunda **Bağlı** yazar.
4. Oyunda **`/iw w`** yaz (ya da yuvarlak InimWhisper düğmesine tıkla).
5. Biri sana fısıldadığında çevirisi pencerenin yanındaki kutuda belirir.
   Cevabını kendi dilinde yaz, **Enter**'a bas, kutu yeşil olup **"✓ Çeviri
   hazır — Ctrl+V"** deyince **Ctrl+V**'ye bas. Bu kadar.

Bağlantıyı denemek için oyunda `/iw test` yaz: programda dört örnek mesaj
belirir.

## Nasıl çalışır?

WoW addon'ları internete çıkamaz ve oyun açıkken dosya yazamaz. Bu yüzden iki
parça ekran üzerinden konuşur:

1. **Addon** sohbet olaylarını dinler. Her satırı (ve çevirmek istediğin her
   yanıtı) ekranın sol alt köşesinde küçük renkli bloklardan oluşan bir
   şerit olarak çizer (64 × 8 blok, her blok 3 piksel). Şerit yalnızca
   gönderilecek bir şey varken görünür.
2. **Program** yalnızca WoW penceresinin görüntüsünü alır, şeridi bulur,
   sağlama toplamını kontrol eder ve satırı çözer. Zaten senin dilinde olan
   satırlar olduğu gibi gösterilir, diğerleri çevrilir.
3. Yanıtın **pano** üzerinden geri döner: program çeviriyi panoya kopyalar,
   senin **Ctrl+V**'n onu oyuna getirir. Oyuna senin yerine hiçbir şey
   yazılmaz.

Addon tek başına da işe yarar: pencere, linkler, ilan özeti, arama,
engelleme ve spam filtresi programsız çalışır. Yalnızca çeviri için program
gerekir.

## Oyun içi pencere

Aç: **`/iw w`**, haritanın yanındaki yuvarlak **InimWhisper düğmesi**
(istediğin yere sürükleyebilirsin) ya da **Seçenekler → Tuş Atamaları →
AddOns → InimWhisper** altından atadığın bir tuş. Pencereyi başlığından
tutarak taşı, sağ alt köşesinden boyutlandır.

<p align="center"><img src="assets/screenshots/addon-window.png" width="720" alt="Erlik ile fısıltı: başlıkta seviye, ırk, sınıf ve bölge; sağ üstte not; mesajlarda tepkiler"></p>

### Konuşmalar ve sekmeler

- **Üç sekme**: **Fısıltılar** (kişi başına bir konuşma, Battle.net
  fısıltıları dahil; Battle.net arkadaşın karakteriyle yazınca mesaj onun
  Battle.net sohbetine düşer, Ayarlar → Sohbet'ten kapatılabilir), **Grup** (parti, baskın, zindan, lonca, subay; girdiğin
  her grup "Grup · 19.12 23:24" gibi ayrı bir konuşma olur, eski gruplar
  karışmaz; eskisinin sonunda "Bu gruptan 23:40'de ayrıldın" yazar) ve
  **Kanallar** (Genel, Ticaret, LookingForGroup, söyle/bağır ve ilan özeti).
  Her sekme okunmamış mesaj sayısını gösterir.
- Listede sınıf simgeleri ve renkleri, arkadaşların için çevrimiçi
  noktaları, Battle.net ve InimWhisper işaretleri, son mesaj ve ne kadar önce
  geldiği görünür. Sabitlenen konuşmalar en üstte durur.
- Başlıkta kişinin **seviyesi, ırkı, sınıfı ve bulunduğu bölge**, Battle.net
  adı ve çevrimiçi olup olmadığı yazar. Bölge bilgisi arkadaş listesinden,
  Battle.net'ten, lonca listesinden, grubundan ya da kişinin kendi
  InimWhisper'ından gelir.
- Mesajlar baloncuk şeklindedir: seninkiler sağda, onunkiler solda. Grup ve
  kanallarda yazanın adı sınıf renginde görünür. **"Yeni mesajlar"** çizgisi
  okunmamışların nereden başladığını gösterir.
- Yabancı mesajların altında addon, programsız da çalışan kısa **argo
  ipuçları** gösterir (`(satıyorum)`, `(tank)`).
- Listede bir kişinin üzerine gelince çöp kutusu çıkar; iki kez tıklarsan
  konuşma ve geçmişi hem burada hem programda silinir.

### Yanıt yazma ve çevirme

1. Konuşmayı seç ve **kendi dilinde** yaz.
2. Kutunun üstündeki düğmelerle hedef dili seç:
   - **Oto** (varsayılan): kişinin yazdığı dil.
   - **EN, DE, ES, FR, RU…**: sık kullandığın diller. **+** ile 26 dilden
     birini eklersin, düğmeye sağ tıklayınca kaldırılır. Seçim her kişi için
     ayrı hatırlanır.
   - **Çevirme**: çeviri yok, Enter yazdığını olduğu gibi gönderir.
3. **Enter**'a bas. Yandaki kutu sarı olur ("Çevriliyor…").
4. Kutu yeşile dönüp **"✓ Çeviri hazır — Ctrl+V"** deyince (kısa bir ses de
   çalar) **Ctrl+V**'ye bas. Pencere çeviriyi açık konuşmaya hemen gönderir.
   Kutu ayrıca geri çeviriyi (↺) gösterir; ne gittiğini görürsün.

Bilmekte fayda var:

- Uzun çeviriler kelime arasından bölünerek en fazla 255 karakterlik
  parçalar halinde gönderilir.
- Yazma kutusunda **Yukarı / Aşağı** ok tuşları daha önce gönderdiklerini
  geri getirir.
- Kişi çevrimdışı olduğu için fısıltı gitmezse pencere bunu söyler ve
  yazdığını kutuya geri koyar.
- Oyun addon'ların mesaj göndermesine izin vermediğinde (bazı dövüş
  durumları) pencere `/w İsim metin` satırını oyunun kendi sohbet kutusuna
  koyar; Enter'a sen basarsın.
- Yapıştırılan çeviri, yalnızca bu konuşmada az önce istediğin mesaja aitse
  gönderilir; değilse kontrol etmen için kutuda kalır.
- **Fısıldayınca bu pencere açılır.** Arkadaş listesinde "Whisper" dediğinde,
  sohbette bir isme tıkladığında, **R** ile yanıtladığında ya da sohbet
  kutusuna `/w İsim` yazdığında oyunun sohbet kutusu yerine bu pencere o
  kişiyle açılır; oyunun kutusu normal sohbete döner (Ayarlar → Sohbet,
  varsayılan açık). Savaşta bunu yalnızca pencere zaten açıksa yapar.

### Eşya, büyü ve görev linkleri

- Mesajlardaki linkler sohbet penceresindeki gibi çalışır: **üzerine gel**
  bilgi kutusu çıkar, **tıkla** açılır (Shift+tık linkler, Ctrl+tık prova
  eder).
- Yazma kutusunda imleç varken çantandaki bir eşyaya, bir büyüye, bir göreve
  ya da bir linke **Shift+tık** yaparsan link yazma kutusuna girer.
- Linkler çeviriden sağ çıkar: programa yalnızca `[Frog Leg Stew]` gider, ad
  olduğu gibi kalır, pencere göndermeden önce gerçek linki geri koyar.

### Hazır yanıtlar ve şablonlar

Gönder düğmesinin yanındaki konuşma balonu düğmesi bir menü açar:

- **Hazır yanıtlar** ("Geliyorum!", "Bir dakika lütfen.", "Teşekkürler!"…)
  kutuya girer ve yazdığın her şey gibi **çevrilir**. Çevirileri program
  tarafından **diske kaydedilir**; her cümle her dil için yalnızca bir kez
  motora gider.
- **Şablonlar** (grup ve kanallarda, vurgu renginde) hazır ilanlardır:
  `LFM [dungeon], need tank and healer, whisper me` ya da
  `WTS [item], whisper me` gibi. Şablon **çevrilmeden, yazıldığı gibi
  gönderilir**: `[...]` kısımlarını düzenle ve Enter'a bas.

Kendi yanıtlarını ve şablonlarını **Ayarlar → Sohbet** altında yaz; her
birini `;` ile ayır. Alanı boş bırakırsan hazır liste kullanılır.

<p align="center"><img src="assets/screenshots/addon-templates.png" width="720" alt="Grup sohbetinde hazır yanıtlar menüsü: önce mavi şablonlar, sonra hazır yanıtlar"></p>

### İlan özeti (ticaret kanalı)

**Kanallar** sekmesindeki ilk konuşma olan **İlan özeti**, kanallarındaki
son bir saatin **WTS** (satıyorum) ve **WTB** (alıyorum) ilanlarını toplar
ve **eşyaya göre** gruplar:

- `Satan · 2 — [Thorium Bar]  Kael, Mira`: iki kişi Thorium Bar satıyor
  demektir. Eşya linkleri tıklanabilir kalır.
- `WTS`, `WTB`, `selling`, `buying`, `sell`, `buy` ve bunların İspanyolca,
  Almanca, Fransızca karşılıklarını anlar. Link yoksa WTS/WTB'den sonraki
  kelimeler eşya adı sayılır.
- Bir satıra **sağ tıkla**, içindeki kişilerden birine fısılda.

<p align="center"><img src="assets/screenshots/addon-market.png" width="720" alt="İlan özeti: Thorium Bar'ı iki kişi satıyor, Black Lotus'u iki kişi arıyor"></p>

### Arama

Listenin üstündeki kutu, açık sekmede **isimlerde ve mesajların içinde**
arar. Mesajından bulunan konuşma, eşleşen satırı vurgu renginde gösterir;
açtığında eşleşen baloncuklar işaretlidir. Listede olmayan bir isim yazıp
**Enter**'a basarsan o kişiyle yeni fısıltı başlar. Sohbetten: `/iw find lotus`.

<p align="center"><img src="assets/screenshots/addon-search.png" width="720" alt="lotus araması: Ticaret kanalı WTB Black Lotus mesajıyla bulunmuş ve vurgulanmış"></p>

### Kişiler: not, davet, engelleme

Listede bir kişiye (ya da grup sohbetinde yazan birine) sağ tıkla:

| Seçenek | Ne yapar |
|---|---|
| Üste sabitle / Sabitlemeyi kaldır | Konuşmayı en üstte tutar |
| Okundu işaretle | Okunmamış sayısını sıfırlar |
| Not ekle / Notu düzenle | Sohbetin sağ üstünde görünen kısa not ("lonca arkadaşı, şifacı") |
| İsmi kopyala | İsmi seçili gösterir; Ctrl+C'ye bas (addon'lar panoya yazamaz) |
| Fısılda | Grup ya da kanalda yazan kişiyle fısıltı açar |
| Gruba davet et | Bir kişiye sağ tıklamak (listede ya da grup veya kanaldaki mesajında) oyunun kendi oyuncu menüsünü açar; sohbette bir isme sağ tıklayınca çıkan menünün aynısı, InimWhisper seçenekleri en altta. Oradaki "Davet et"i oyun kendisi çalıştırdığı için herkes davet edilebilir: fısıldaştığın biri, grup üyesi, Ticaret ya da Genel kanalda yazan biri. Battle.net arkadaşında şu an oynadığı karakteri Arkadaş listesi gibi Battle.net üzerinden davet eder; başka bir grubun lideriyse katılma isteği gönderir |
| Engelle / Engeli kaldır | Kişiyi her yerde gizler: bu pencere, program ve normal sohbet pencerelerin |
| Konuşmayı sil | Konuşmayı ve geçmişini siler |

Bir mesaja sağ tıklayınca onu kopyalayabilir, ona tepki verebilir (iki
InimWhisper kullanıcısı arasında: kalp, beğeni, gülme…) ya da yazanına
fısıldayabilir, onu davet edebilir veya engelleyebilirsin. İki InimWhisper
kullanıcısı arasında karşı taraf yazarken **"yazıyor…"** da görünür. Bu
paylaşım ayarlardan kapatılabilir.

### Bildirimler

Pencere kapalıyken yuvarlak düğme parlar, okunmamış sayısını ve yanında kısa
bir önizleme gösterir. Ayarlarda:

- **Bildirim gelsin**: herkesten ya da yalnızca arkadaş ve loncadan.
- **Dövüşte sessiz kal** (varsayılan açık) ve **zindan ve baskında sessiz
  kal**. Bu sırada gelenler sonra tek bir bildirimde özetlenir.
- **Kanallarda geçince uyar**: `thorium, black lotus, ZG` gibi kelimeler
  yaz; bunlardan birini içeren kanal satırı vurgulanır ve haber verilir
  (istersen baskın uyarısı sesiyle).
- Yeni fısıltıda ses.

### Spam filtresi

Herkese açık sohbet (kanallar, söyle, bağır) **Ayarlar → Engelleme ve spam**
altında temizlenebilir. Gizlenen satırlar bu pencereden, programdan **ve**
normal sohbet pencerelerinden kaybolur. Fısıltı, parti, baskın ve lonca bu
kurallardan hiç etkilenmez.

| Kural | Varsayılan |
|---|---|
| Boost ve carry satanlar | açık |
| Gold satıcıları (siteler, "cheap gold") | açık |
| Lonca alım ilanları | kapalı |
| Aynı kişinin 5 dakika içinde tekrarladığı aynı satır | açık |
| Kendi kelimelerin (`/iw filter add <metin>`) | — |
| Engellenen oyuncular (sağ tık → Engelle ya da `/iw block <isim>`) | — |

Ayarlardaki **Engellenenler** düğmesi engellediğin herkesi listeler; bir
isme tıklarsan engel kalkar.

### Görünüm: tema, sekmeler, düğme simgesi

- **Altı tema**: InimWhisper, WoW, WoW Gold, ElvUI, Jade ve Warm (`/reload`
  sonrası uygulanır).
- **Sekmeler** listenin içinde ya da pencerenin altında altın renkli WoW
  tarzı sekmeler olarak.
- **Düğme simgesi**: InimWhisper logosu, konuşma balonları (tema renginde ya
  da altın), mektup ya da parşömen.
- Yazı boyutu, mesajlar için ayrı **sohbet yazı boyutu**, arka plan opaklığı,
  çeviri kutusunun genişliği ve yazı boyutu.
- Pencere Arial Narrow yazı tipini kullanır; ş, ğ, ı gibi Türkçe harfler her
  zaman doğru görünür.

<p align="center"><img src="assets/screenshots/addon-gold.png" width="720" alt="WoW Gold teması, sekmeler pencerenin altında"></p>

### Sabitlenen ve etiketlenen mesajlar

Bir mesaja sağ tıklayıp **Sabitle** ya da **Etiketle**'yi seç. İkisi de
isteğe bağlıdır; **Ayarlar → Özellikler**'den kapatılabilir.

- **Sabitle**, mesajı **Kaydedilenler**'e koyar (başlıktaki raptiye düğmesi
  ya da `/iw kaydedilenler`). Kopyada satırın kendisi, çevirisi, yazan, yeri
  ve tarihi durur; konuşmayı silsen ya da eski satırlar silinse de kalır.
  Sabitlemeyi mesajdan ya da Kaydedilenler'den kaldırabilirsin.
- **Etiketler**: Önemli, Arkadaş, Lonca, Ticaret, Zindan, Baskın, Görev, PvP,
  Takip ve Yoksay; artı en fazla 10 kendi etiketin (Ayarlar → Özellikler,
  "a; b"). Bir mesaja birden çok etiket verilebilir; her etiketin rengi
  vardır.
- **Kaydedilenler** önce sabitlenenleri, sonra en yenileri gösterir.
  Sabitlenenlere ya da bir etikete göre süzebilir, konuşmaya gidebilir ya da
  mesajı kaldırabilirsin.
- Etiket ve sabitleme yalnızca o mesaja aittir; hiçbir oyuncuyu işaretlemez.

### Addon ayarlarının tamamı

Ayarlar **ayrı bir pencerede** açılır (başlıktaki dişli düğmesi ya da
`/iw ayarlar`); solda kategoriler vardır. `/iw ayarlar features` bir
kategoriyi doğrudan açar. Pencere taşınabilir, Esc ile kapanır.

| Kategori | Ayarlar |
|---|---|
| Görünüm | Tema; sekmeler listede ya da pencerenin altında; yazı boyutu, **sohbet yazı boyutu** (yalnızca mesajlar, 10–24), arka plan opaklığı |
| Dil | Pencerenin dili (Oto, Türkçe, English); çubuktaki çeviri dilleri |
| Çeviri kutusu | Programın yan kutusunun genişliği ve yazı boyutu |
| Bildirimler | Düğmeyi göster, düğme simgesi, parlama ve önizleme, ses, bildirim kimden gelsin, dövüşte sessiz, zindan/baskında sessiz, kanal kelimeleri ve sesi |
| Sohbet | Fısıldarken bu pencere açılsın, Battle.net ve karakter fısıltılarını birleştir, fısıltıları normal sohbette gizle, grup sohbetlerini kaydet, kanalları kaydet, konuşma başına saklanan mesaj (50–500), tepki ve "yazıyor…" paylaşımı |
| Hazır yanıtlar | Hazır yanıtların ve şablonların |
| Özellikler | Mesaj sabitleme, mesaj etiketleri, kendi etiketlerin; programın özelliklerini nereden açıp kapatacağın |
| Engelleme | Boost/carry satıcıları, gold satıcıları, lonca alımı, tekrarlanan satırlar, engellenenler listesi |

Ayarlar karakter başına
`WTF\Account\<hesap>\<sunucu>\<karakter>\SavedVariables\InimWhisper.lua`
dosyasında, engel listesi ve spam kuralları hesap başına saklanır.

<p align="center"><img src="assets/screenshots/addon-settings.png" width="420" alt="Addon ayarlarının alt yarısı: bildirimler, sohbet, hazır yanıtlar, şablonlar, engelleme ve spam"></p>

## Çeviri kutusu

Program, oyun içi pencerenin hemen yanında küçük bir kutu gösterir:

- açık konuşmanın **çevirileri** geldikçe görünür; grup ve kanallarda her
  satırın başında **yazanın adı sınıf renginde** yazar;
- gönderdiğin yanıtlar ("Sen: …");
- yanıtının durumu: *Çevriliyor…* (sarı), **✓ Çeviri hazır — Ctrl+V** (yeşil,
  kısa bir sesle), *Gönderildi ✓* ya da hata.

Eski satırları okumak için **fare tekerleğiyle kaydır** (200 satıra kadar).
Pencereyi taşıyınca ya da boyutlandırınca onu izler, WoW'dan başka bir
pencereye geçince gizlenir. Klavyeyi ve odağı hiç almaz. WoW **Pencere** ya da
**Pencere (Tam ekran)** modunda olmalıdır.

**Neden ayrı bir kutu?** Addon'lar oyunun dışından bir şey alamaz ve
InimWhisper'ın kuralı programın oyuna hiçbir şey göndermemesidir. Bu yüzden
çeviri addon'un baloncuklarına yazılamaz; program kutuyu baloncukların yanına
çizer.

## Masaüstü programı

Programın kendi penceresi, addon'un gönderdiği her şey için tam bir
mesajlaşma ekranıdır: üstte çeviri, altında asıl metin.

<p align="center"><img src="assets/screenshots/app-reply.png" width="820" alt="Program: Pedro'nun İspanyolca fısıltıları Türkçeye çevrilmiş"></p>

### Okuma

- **Fısıltılar**, **Gruplar** ve **Kanallar** sekmeleri; okunmamış sayıları,
  sınıf renginde isimler, karakterinin adını içeren satırlarda vurgu.
- Her mesajda çeviri ve altında asıl metin ile dil kodu (`ES`, `RU`, `DE`…)
  görünür. Senin dilindeki satırlar bir kez gösterilir.
- Mesajın üzerine gelince **Kopyala**, **Aslını kopyala** ve **Yeniden
  çevir** (istersen başka bir motorla) çıkar.
- Klasik motorlar görmeden önce WoW argosu açılır (`dg → dungeon`,
  `pala → paladín`, `хил → целитель`, `tmm → tamam`…).

### Programdan yanıt verme

1. Konuşmayı aç ve kendi dilinde yaz.
2. Kutunun üstünde karşı tarafın dili zaten seçilidir. Başka birini seç ya da
   çevirmeden göndermek için **Çevirme**'ye tıkla.
3. **Çevir**'e (ya da Enter'a) bas. Yanıt, başında doğru sohbet komutuyla
   (`/w Pedro`, `/p`, `/g`, `/2`…) panoya kopyalanır.
4. Oyunda: **Enter, Ctrl+V, Enter**.

**Aynı anda birkaç dil:** **Tek dil** düğmesine tıklayıp **Çok dil** yap (ya
da dil düğmelerine Ctrl/Shift+tık), ES, DE ve FR'yi seç, Çevir'e bas ve
istediğin kartı kopyala. Her çeviri geri çevrilir (↺), kontrol edebilirsin.

### Arama

**Ctrl+F** isimlerde, takma adlarda, notlarda **ve kayıtlı her mesajın
metninde** (asıl ve çeviri) arar. Mesajından bulunan konuşma 🔍 ile o mesajı
gösterir; açtığında eşleşen mesajlar çerçevelenir.

<p align="center"><img src="assets/screenshots/app-search.png" width="820" alt="Programda tank araması: Pedro'nun tanktan bahseden mesajları çerçevelenmiş"></p>

### Kişiler, geçmiş, dışa aktarma

- Kişiye sağ tık: sabitle, sessize al, takma ad, not, okundu işaretle,
  **sohbeti TXT ya da HTML olarak dışa aktar** (çevirileriyle), sil.
- Fısıltı geçmişi istediğin kadar (1–3.650 gün) ya da hiç saklanmaz. Grup ve
  kanal sohbeti diske yazılmaz; yalnızca senin sabitlediğin ya da
  etiketlediğin mesajlar saklanır.
- Programın kendi 10 hazır yanıtı; gönderilmemiş taslaklar konuşma başına
  saklanır.

### Program ayarları

| Sayfa | Neler ayarlanır |
|---|---|
| Genel | Dilin (ya da otomatik), arayüz dili (Türkçe/English), hangi sohbetlerin çevrileceği, asıl metinler, yapay zekâ bağlamı, yoğun kanallarda yapay zekâ |
| Bağlantı | Bağlantı durumu; program WoW penceresini kendi bulamazsa WoW klasörü; Mac'te Ekran Kaydı ayarlarına kısayol |
| Çeviri motorları | Motorlar açık/kapalı ve sırası, anahtarlar ve modeller, her biri için **Dene** düğmesi, **sadece çevrimdışı** |
| Oyun sözlüğü | Çevrilmeyen kelimeler: arama, kategoriye göre süzme, ekleme, düzenleme, silme, açma/kapama, içe ve dışa aktarma (JSON, CSV) |
| Yanıtlar | Sık kullanılan diller, başa sohbet komutu, geri çeviri, kopyaladıktan sonra WoW'a geçme (varsayılan kapalı), çeviri kutusu ve sesi, hazır yanıtlar |
| Bildirimler | Sesler, grup sohbeti sesleri, görev çubuğunda yanıp sönme |
| Görünüm | Gece (koyu) ve Gündüz temaları, arayüz yazı boyutu, **sohbet yazı boyutu** (yalnızca mesajlar ve çeviriler, %85–175), her zaman üstte, Kanallar sekmesi |
| Özellikler | Mesaj sabitleme, mesaj etiketleri ve renkli kendi etiketlerin, ton ipuçları, motor karşılaştırma, çeviri istatistikleri; her biri kapatılabilir |
| Gizlilik | Fısıltı geçmişini kaydet, kaç gün saklanacağı, geçmişi sil (kayıtlı hazır yanıt çevirilerini de siler) |

<p align="center"><img src="assets/screenshots/app-engines.png" width="820" alt="Ayarlar → Çeviri motorları: sadece çevrimdışı ve motorların sırası"></p>
<p align="center"><img src="assets/screenshots/app-glossary.png" width="820" alt="Ayarlar → Oyun sözlüğü: arama, kategori süzgeci, terim ekleme, düzenleme, silme, içe ve dışa aktarma"></p>

### Klavye ve fare

| Giriş | Ne yapar |
|---|---|
| Yazma kutusunda Enter | Çevir (tek dil modunda kopyalar da) |
| Ctrl+F | Kişi ve mesaj ara |
| Dile Ctrl+tık ya da Shift+tık | Birden çok dil seç |
| Dile sağ tık | Sık kullanılanlardan kaldır |
| Kişiye sağ tık | Sabitle, sessize al, takma ad, not, okundu, dışa aktar, sil |

## İsteğe bağlı özellikler

Programda beş ek özellik var. Her biri **Ayarlar → Özellikler**'den açılıp
kapatılır; kapatılan özellik gizlenir, kaydettikleri silinmez.

### Sabitlenen ve etiketlenen mesajlar (program)

Mesajın üzerine gel; **📌** ile sabitle, **#** ile etiketle. Kişi listesinin
üstündeki yer imi düğmesi **Kaydedilenler**'i açar: önce sabitlenenler,
sabitlenenler ve her etiket için süzgeç, konuşmaya git, kopyala, etiketleri
değiştir, sabitlemeyi kaldır ya da sil.

- Kaydedilen mesajlar geçmişten ayrı, `marks.json` dosyasında durur; geçmişi
  ya da bir konuşmayı silmek onlara dokunmaz. Her birinde asıl metin,
  çeviri, dil, yazan, konuşma ve tarih saklanır.
- On hazır etiket (Önemli, Arkadaş, Lonca, Ticaret, Zindan, Baskın, Görev,
  PvP, Takip, Yoksay) ve renkleriyle en fazla on kendi etiketin.
- Addon'un oyun içinde kendi sabitleme ve etiketleri vardır. Onları oyun
  kaydeder, program okuyamaz; iki liste ayrıdır.

### Ton ipuçları

Gelen mesajların altında küçük, renkli bir ipucu: Samimi, Öfkeli, Alaycı,
Şaka, Kaba, Acil, Kafası karışık, Yardımsever ya da Resmî. Zayıf bir tahmin
"Muhtemel …" der; işaretleri birbirini tutmayan mesaj **Belirsiz** der. Düz
satırlarda ipucu çıkmaz.

- Bilgisayarında, birkaç dildeki kelime listeleri ve metnin biçimiyle
  (büyük harf, "!!!", "???", "haha", ":D") hesaplanır. Asıl metni ve
  çeviriyi okur, hiçbir yere bir şey göndermez.
- Çeviriyi asla değiştirmez ve yalnızca o mesajla ilgilidir: bir oyuncuyu ya
  da konuşmayı asla etiketlemez.

| Mesaj | İpucu |
|---|---|
| Hey mate, need some help? | Samimi |
| WHAT ARE YOU DOING?? | Öfkeli |
| Yeah, great job... | Muhtemel alaycı |
| PLEASE INVITE ME NOW | Acil |

### Motor karşılaştırma

Gelen bir mesajın üzerine gelip **⇄**'ye tıkla. Ayarlı motorlardan iki ile
beş arasını seç, **Karşılaştır**'a bas; çeviriler motor adı ve süresiyle yan
yana çıkar. **Bunu seç** o çeviriyi geçmişe kaydeder; **Varsayılan yap**
motoru listenin başına taşır.

Sen istemedikçe karşılaştırma yapılmaz. Her motor bir istek harcar (o satırı
daha önce çevirdiyse harcamaz); ücretsiz anahtarların günlük limitlerine
dikkat et.

### Çeviri istatistikleri

Kişi listesinin üstündeki grafik düğmesi istatistikleri açar; açıkken birkaç
saniyede bir yenilenir:

- gelen ve çevrilen mesajlar, başarı oranı ve hatalar, aktif konuşmalar (son
  bir saat), bekleyen çeviriler, son çevirinin zamanı;
- gelen diller ve dil çiftleri (TR → EN, EN → TR ve diğerleri);
- motor başına: istek, ortalama süre, başarı oranı, hata, karşılaştırmada kaç
  kez seçildiği ve limit yüzünden dinlenen motorlar;
- son bir dakikadaki istekler ve programın 40'lık üst sınırı, addon
  bağlantısı ve son hatalar;
- Bugün, 7 gün, 30 gün ya da tümü; günlere göre çubuk grafik; **Sıfırla**
  düğmesi.

Sayılar programın zaten yaptığı çevirilerden gelir: panel hiçbir motoru
çağırmaz. Bilgisayarında `stats.json` dosyasında yalnızca sayı olarak tutulur.
Anahtar ya da mesaj metni ne gösterilir ne saklanır; hata mesajlarında
anahtara benzeyen her şey kesilir.

## Çeviri motorları

**Ayarlar → Çeviri motorları** altında motorları aç ve istediğin sıraya
diz. Motorlar yukarıdan aşağı denenir: biri limitine takılırsa 10 dakika, hata
verirse 45 saniye dinlenir ve sıradaki devralır. Her motorun bir **Dene**
düğmesi vardır.

| Motor | Ücret | Ne gerekir | Not |
|---|---|---|---|
| **Gemini** | Ücretsiz katman | [Google AI Studio](https://aistudio.google.com/apikey)'dan ücretsiz anahtar, kart gerekmez | **Önerilen.** Günde yaklaşık 500 istek. Argo, kısaltma ve yazım hatalarını anlar, konuşmayı bağlam olarak kullanır |
| **OpenRouter** | Ücretsiz modeller | [openrouter.ai](https://openrouter.ai/keys) anahtarı | Günde 50 ücretsiz istek |
| **Microsoft Translator** | Ayda 2 milyon karakter ücretsiz | Azure hesabı (F0), anahtar ve bölge | Resmî ve kararlı, Türkçesi çok iyi |
| **Cloudflare Workers AI** | Günde 10.000 nöron | Hesap kimliği ve API anahtarı | |
| **Groq**, **Cerebras**, **Mistral** | Ücretsiz katman | Hesap | Çok hızlı |
| **Ollama**, **LM Studio** | Ücretsiz | Bilgisayarında çalışır | **Çevrimdışı ve gizli**, limit yok |
| **LibreTranslate** | Ücretsiz, açık kaynak | Kendi sunucun | |
| **Google (web)** | Ücretsiz | Hiçbir şey | Varsayılan açık; resmî olmayan adres |
| **MyMemory** | Ücretsiz | Hiçbir şey | Günde 5.000 karakter |
| **DeepL** | Ayda 500.000 karakter ücretsiz | Hesap | |
| **Claude** | Ücretli | Anthropic hesabı | |
| **Özel** | — | İsteğe bağlı anahtar | OpenAI uyumlu herhangi bir sunucu |

**Önerilen düzenler**

- En kolay: **Gemini → Google → MyMemory**.
- Gizli: en üstte **Ollama** ve **Sadece bu bilgisayardaki motorları kullan
  (çevrimdışı)** işaretli; hiçbir mesaj internete gitmez.

**Oyun adları çevrilmez.** Yaklaşık 2.000 sınıf, ırk, uzmanlık, büyü, yetenek,
talent, meslek, şehir, bölge, zindan ve raid adı (Frost Mage, Restoration
Shaman, Stormwind, Blackrock Depths, Enchanter…) ve [köşeli parantezli] eşya
adları iki yönde de oyundaki yazımıyla kalır: "need a tank for Blackrock
Depths" çevirisi "Blackrock Depths için Tank lazım" olur, "su tankı" değil.
Yan yana gelen adlar tek parça kalır.

**Ayarlar → Oyun sözlüğü** listenin tamamını gösterir. Terimlerde arama
yapabilir, kategoriye göre süzebilir, kendi terimlerini ekleyebilir, istediğin
terimi düzenleyip silebilir; korumayı tek bir terim, bütün bir kategori ya da
hepsi için açıp kapatabilirsin. Liste JSON veya CSV olarak dışa ve içe
aktarılır. Günlük cümlelerde de geçen kelimeler (Need, Pass, Fire, LOS…)
yalnızca oyundaki yazımıyla geçerse korunur; böylece "I need help" yine
çevrilir. Değişikliklerin bilgisayarında `glossary.json` dosyasında durur.

**Hazır yanıt çevirileri saklanır.** 80 karakterden kısa yanıtların
çevirileri `phrases.json` dosyasında tutulur; aynı cümle aynı dile bir daha
motora gitmez, ücretsiz kotan korunur.

**Kotan korunur.** Varsayılan olarak yapay zekâ motorları yalnızca fısıltı,
grup, lonca ve kendi yanıtların için kullanılır; yoğun kanallar klasik
motorlara gider. Tüm motorlar birlikte dakikada en fazla 40 istek yapar.

**Anahtarı kaydetmeden kullanmak:** her motor alanı
`INIMWHISPER_<MOTOR>_<ALAN>` ortam değişkeninden gelebilir:

```powershell
[Environment]::SetEnvironmentVariable("INIMWHISPER_GEMINI_KEY", "anahtarın", "User")
```

## Oyun içi komutlar

Oyunun sohbet kutusuna yaz. `/iw` yerine `/inimwhisper` da olur.

| Komut | Ne yapar |
|---|---|
| `/iw` | Tüm komutları listeler |
| `/iw w` | InimWhisper penceresini açar/kapatır |
| `/iw find <metin>` | Pencereyi açar, isimlerde ve mesajlarda arar |
| `/iw ayarlar` | Ayarlar penceresini açar; `/iw ayarlar features` (ya da `look`, `lang`, `box`, `notify`, `chat`, `replies`, `block`) bir kategoriyi açar |
| `/iw kaydedilenler` | Pencereyi sabitlenen ve etiketlenen mesajlarla açar |
| `/iw on` / `/iw off` | Programa göndermeyi açar/kapatır; kapalıyken şerit gizlenir |
| `/iw test` | Bağlantıyı denemek için programa 4 örnek mesaj gönderir |
| `/iw status` | Gönderme durumu, bekleyen satırlar, gizlenen satırlar, şeridin görünürlüğü |
| `/iw lang en` / `/iw lang tr` | Addon mesajlarının ve argo ipuçlarının dili |
| `/iw gloss` | Sohbet penceresindeki argo ipuçlarını açar/kapatır |
| `/iw motor [next / gemini / groq ...] [model]` | Programın çeviri motorunu değiştir (penceredeki **Motor** düğmesi ya da programın altındaki motor adı da olur) |
| `/iw size <2-12>` | Şerit bloklarının piksel boyu (3; Mac'te 6). Program şeridi okuyamıyorsa büyüt |
| `/iw autohide` | Şeridi yalnızca gönderirken göster (varsayılan açık) |
| `/iw move` / `/iw reset` | Şeridi taşı / sol alt köşeye geri koy |
| `/iw channel <tür>` | Bir sohbet türünü aç/kapat: `say`, `yell`, `whisper`, `party`, `raid`, `guild`, `officer`, `instance`, `channel` |
| `/iw block <isim>` (`day` / `week`) | Oyuncuyu kalıcı, bir günlük ya da bir haftalık engeller |
| `/iw unblock <isim>` / `/iw blocks` | Engeli kaldırır / engellenenleri listeler |
| `/iw filter add\|remove\|list <metin>` | Kendi spam kelimelerin |
| `/iw spam sellers\|gold\|recruit` | Hazır spam kurallarını açar/kapatır |

## Kurulum

### Addon

1. [Son sürümden](../../releases/latest) `InimWhisper-addon.zip`'i indir ya
   da bu depodaki `addon/InimWhisper` klasörünü kullan.
2. Sonunda şu dosya olacak şekilde çıkar:
   `World of Warcraft\_forever_\Interface\AddOns\InimWhisper\InimWhisper.toc`.
3. Oyunu başlat. Sohbette `InimWhisper: loaded. Type /iw for options.`
   yazar.

### Program

**Seçenek A — hazır program (Python gerekmez)**

1. [Son sürümden](../../releases/latest) `InimWhisper.exe`'yi indir.
2. Kendine ait bir klasöre koy (ör. `C:\Games\InimWhisper\`). Ayarlarını
   (`config.json`), fısıltı geçmişini (`history.json`) ve hazır yanıt
   çevirilerini (`phrases.json`) ve sözlük değişikliklerini (`glossary.json`)
   yanında tutar.
3. Çalıştır. Exe imzalı olmadığı için Windows SmartScreen ilk seferde uyarabilir:
   **Ek bilgi → Yine de çalıştır**.

**Seçenek B — kaynaktan çalıştırma**

1. [Python 3.12 ya da üstünü](https://www.python.org/downloads/) kur ("Add
   python.exe to PATH" işaretli).
2. `app\start.bat`'ı çalıştır.

Oyunsuz göz atmak için: `InimWhisper.exe --demo`.

### Mac

Mac uygulaması yeni (deneme sürümü): GitHub aynı koddan kendi Mac'lerinde
derliyor, ama henüz pek çok Mac'te denenmedi. Gördüklerini bildir.

1. [Son sürümden](../../releases/latest) indir: Apple Silicon (M1 ve sonrası)
   için `InimWhisper-mac-arm64.zip`, Intel Mac'ler için
   `InimWhisper-mac-intel.zip` ( → Bu Mac Hakkında hangisi olduğunu
   gösterir).
2. Zip'i aç ve **InimWhisper.app**'i **Uygulamalar** klasörüne taşı.
3. Uygulama Apple tarafından imzalı değil; ilk seferde **sağ tık → Aç → Aç**
   de (ya da Sistem Ayarları → Gizlilik ve Güvenlik → "Yine de Aç").
4. Program WoW'u ilk aradığında macOS **Ekran Kaydı** izni ister. **Sistem
   Ayarları → Gizlilik ve Güvenlik → Ekran ve Sistem Sesi Kaydı** altında
   InimWhisper'ı aç, sonra programı kapatıp yeniden başlat. Bu izinle program
   **yalnızca WoW penceresini** görür (OBS'nin pencere yakalaması gibi o
   pencereyi tek başına yakalar) ve addon'un şeridini okur.
5. Görüntü modu serbest: çeviri kutusu, WoW kendi masaüstünde tam ekran
   çalışırken de oyunun üstünde açılır ve seni oyundan çıkarmaz. Kutu
   görünmezse **Pencere** modunu dene (Ayarlar → Sistem → Görüntü Modu).
6. Yanıtlarda Windows'taki Ctrl+V yerine oyunda **Cmd+V**'ye bas. Addon ve
   program Mac'te Cmd+V yazar.
7. Program sürekli **WoW aranıyor** ya da **WoW penceresi bulunamadı** diyorsa
   **Ayarlar → Bağlantı**'yı aç ve WoW'un kurulu olduğu klasörü seç (ör.
   `/Applications/World of Warcraft`). Program o klasörden çalışan oyunu,
   uygulamasının adı ne olursa olsun tanır. Yalnızca yol saklanır; klasördeki
   hiçbir dosya okunmaz. Aynı sayfa Ekran Kaydı ayarlarını da açar ve izin
   eksikse bunu söyler.
8. Hâlâ bağlanmıyorsa WoW açıkken ve şerit görünürken (`/iw move`) aynı
   sayfadaki **Bağlantıyı sına** düğmesine bas. WoW penceresinin yalnızca sol
   alt köşesi `Belgeler/InimWhisper/connection-check.png` olarak, yanında kısa
   bir raporla kaydedilir ve sorunun ne olduğu yazılır.

Mac'te farklı olanlar:

- Ayarlar, geçmiş ve hazır yanıt çevirileri
  `~/Library/Application Support/InimWhisper/` içinde durur.
- API anahtarları **macOS Anahtar Zinciri**'nde tutulur (config.json'da yalnızca
  bir referans olur).
- Program **yalnızca** Ekran Kaydı izni ister. Erişilebilirlik (klavye/fare
  kontrolü) ya da Giriş İzleme izni **istemez**, çünkü hiçbir şey yazmaz ya
  da tıklamaz. Ban riski açısından Windows sürümüyle aynı kurallara uyar.
- Kaynaktan: Python 3.12+ kur ve `bash app/start-mac.command` çalıştır.

## Güvenlik, gizlilik ve Blizzard kuralları

**InimWhisper asla:**

- oyun dosyalarını okumaz veya değiştirmez (program yalnızca WoW penceresinin
  ekran piksellerini görür);
- oyun belleğine erişmez, oyuna kod eklemez. Windows'ta WoW penceresini
  başlığından bulur; ayarlardan WoW klasörünü seçersen pencerenin ait olduğu
  programın yolunu da Windows'a sorar (Görev Yöneticisi'nin gösterdiği yol).
  Bu istek belleğe erişim vermez;
- oyuna tuş, tıklama ya da başka bir girdi göndermez (yanıtlar panoya gider,
  sen yapıştırırsın);
- oynanışı otomatikleştirmez (addon yalnızca sohbet olaylarını dinler,
  şeridi çizer ve penceresini gösterir);
- kendiliğinden mesaj göndermez: mesaj yalnızca sen Ctrl+V'ye (ya da
  "Çevirme" ile Enter'a ya da gönder düğmesine) bastığında, açık konuşmaya
  gider. Oyunun 255 baytlık sınırını aşan metin birkaç mesaja bölünür.

**Addon mesajları:** fısıldaştığın kişiye en fazla 5 dakikada bir görünmez,
küçük bir "InimWhisper kullanıyorum" mesajı (seviye, sınıf, ırk, bölge)
gider. Addon, başkalarından gelen aynı selamı da kendiliğinden, kişi başına en
fazla 5 dakikada bir yanıtlar. Bu selam bu sürümde kapatılamaz. İki InimWhisper
kullanıcısı arasında seçtiğin tepki ve yazarken en fazla 5 saniyede bir
"yazıyor…" da gidebilir; bu ikisi ayarlardan kapatılabilir.
Bunun dışında hiçbir şey gönderilmez.

**Verilerin:** hesap, reklam, analiz ya da telemetri yok. Program yalnızca
açtığın çeviri motorlarına bağlanır. API anahtarları Windows'ta
DPAPI ile şifrelenir, Mac'te macOS Anahtar Zinciri'nde tutulur. Fısıltı geçmişi istediğin süre saklanır ve silinebilir; grup ve
kanal sohbeti kaydedilmez (yalnızca senin sabitlediğin ya da etiketlediğin
mesajlar `marks.json`'a yazılır). İstatistikler (`stats.json`) yalnızca
sayıdır: mesaj metni, isim ya da anahtar içermez. Diğer oyuncuların metni her zaman düz metin olarak
gösterilir, sohbetteki hiçbir şey programa ya da addon'a bir şey yaptıramaz.

**Yayıncılar:** şerit taşıdığı sohbeti (fısıltılar dahil) içerir ve bir
kayıttan çözülebilir. Yayın sırasında `/iw off` ya da
`/iw channel whisper` kullan.

**Blizzard'ın addon kuralları** (ücretsiz, açık kod, sunuculara zarar yok,
reklam yok, bağış isteme yok, uygunsuz içerik yok, Kullanım Koşulları'na
uyum) ve ayrıntılı güvenlik incelemesi için İngilizce
[README](README.md#security-and-privacy)'ye bak.

**Dürüst bir not:** hiçbir üçüncü taraf program risksiz değildir.
Blizzard'ın Kullanım Koşulları, açıkça izin verilmemiş üçüncü taraf
yazılımları genel olarak yasaklar. InimWhisper yalnızca kendi addon'unun
bilerek çizdiği şeyi okur, oyuna dokunmaz. Kesinlik istiyorsan Blizzard'ın
arayüz ekibine (wowui@blizzard.com) sorabilirsin.

### Sorumluluk reddi: Blizzard yaptırımları

Kurallarının neye izin verdiğine ve ne yaptırım uygulayacağına yalnızca
Blizzard karar verir. Blizzard InimWhisper nedeniyle addon'a, programa ya da
hesabına bir yaptırım uygularsa, InimWhisper'ın geliştiricileri ve katkıda
bulunanlar, yasaların izin verdiği ölçüde, bundan sorumlu değildir. Buna
şunlar da dahildir:

- uyarı, hesabın askıya alınması ya da kalıcı ban,
- karakter, eşya, ilerleme, oyun süresi ya da para kaybı,
- addon'un ya da programın artık çalışmaması.

Geliştiriciler Blizzard'ın kararını önleyemez, itiraz edemez, geri aldıramaz
ve tazminat ödemez. InimWhisper'ı kullanarak bu riski kabul etmiş olursun.
Kabul etmiyorsan kullanma.

Yazılım hiçbir garanti olmadan sunulur; [GPL v3](LICENSE) lisansının 15. ve
16. maddelerine bak.

## Sorun giderme

| Sorun | Ne denemeli |
|---|---|
| Program sürekli **WoW aranıyor…** diyor | WoW'u Pencere ya da Pencere (Tam ekran) modunda çalıştır. Addon açık mı (`/iw status` cevap vermeli)? `/iw test` yaz |
| Pencerenin yanında çeviri kutusu yok | Program açık mı, WoW önde mi? Programda Ayarlar → Yanıtlar → çeviri kutusu açık mı? |
| **Hazır · yeni mesaj bekleniyor** yazıyor | Normal: sohbet sessiz olduğu için şerit gizli. Sonraki satır her zamanki gibi gelir |
| Satırlar geç geliyor ya da hiç gelmiyor | WoW penceresinin sol alt köşesini açık tut (üstünde başka pencere olmasın). Şeridi taşıdıysan `/iw reset` |
| Durum çubuğunda "Şerit kayboldu" ya da "şerit görünmüyor" | Üzerine gel, yardım çıkar. Kayboldu: arayüz ölçeği ya da çözünürlük değişti, `/reload` yaz. Görünmüyor: addon'u aç, WoW'u pencere modunda çalıştır |
| Argo tuhaf çevriliyor | Gemini, OpenRouter ya da Ollama'yı aç ve en üste koy |
| Bir motor "dinleniyor" | Ücretsiz limitine takıldı; sıradaki motor devralır |
| Shift+tık linki pencereye koymuyor | Önce InimWhisper'ın yazma kutusuna tıkla (imleç orada olmalı), sonra eşyaya Shift+tıkla |
| Eski mesajlar addon'u silmeme rağmen duruyor | WoW addon verisini `WTF\...\SavedVariables\InimWhisper.lua` içinde tutar; oyun kapalıyken o dosyayı sil ya da konuşmaları pencereden sil |
| Windows SmartScreen exe'yi engelliyor | **Ek bilgi → Yine de çalıştır** ya da kaynaktan çalıştır |
| Günlük dosyası nerede? | Exe'nin yanındaki `inimwhisper.log` |

## Sık sorulanlar

**Program şart mı?** Çeviri için evet. Pencere, linkler, ilan özeti, arama,
engelleme ve spam filtresi yalnızca addon'la çalışır.

**Neden otomatik değil de Ctrl+V?** Addon'lar oyunun dışından bir şey alamaz,
program da oyuna hiçbir şey yazmaz. Program çeviriyi panoya koyar, senin
Ctrl+V'n onu oyuna getirir. Çevirinin başındaki kısa etiket (`[iw:12]`)
pencerenin bunun senin isteğinin cevabı olduğunu anlamasını sağlar ve
göndermeden önce silinir.

**Çeviriler addon baloncuklarının içinde görünebilir mi?** Hayır; bunun için
programın oyuna veri göndermesi gerekirdi. Bunun yerine çeviri kutusu
pencerenin yanına çizilir ve onu izler.

**Ücretsiz mi?** Evet, tamamen (GPLv3). Google (web) ve MyMemory
anahtar istemez; Gemini, OpenRouter, Groq ve diğerlerinin ücretsiz
anahtarları var.

**Desteklenen diller:** Türkçe, İngilizce, İspanyolca, Portekizce, Fransızca,
Almanca, İtalyanca, Rusça, Ukraynaca, Lehçe, Felemenkçe, İsveççe, Danca,
Norveççe, Fince, Romence, Çekçe, Macarca, Bulgarca, Yunanca, Azerbaycan
Türkçesi, Arapça, Çince (Basit ve Geleneksel), Korece ve Japonca. Türkçe
karaktersiz yazılan Türkçe ("merhaba nasilsin") ve Türkçe kısaltmalar (`slm`,
`mrb`, `tmm`, `nbr`, `tşk`, `knk`…) tanınır.

---

InimWhisper özgür yazılımdır ve **GNU Genel Kamu Lisansı v3.0** ile
dağıtılır. Bkz. [LICENSE](LICENSE). World of Warcraft ve Blizzard
Entertainment, Blizzard Entertainment, Inc.'in ticari markalarıdır;
InimWhisper Blizzard ile bağlantılı değildir. Bkz.
[sorumluluk reddi](#sorumluluk-reddi-blizzard-yaptırımları).
