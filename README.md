# ☕ Sabah Masası

> Güne ekrana değil, zihnine bakarak başla.

**Sabah Masası**, sabahın ilk dakikalarını sosyal medya yerine küçük zihin egzersizlerine, okumaya ve yazmaya ayırmak isteyenler için bir **sabah rutini** uygulamasıdır. Uygulama ekran süresini artırmak için değil, sabahın ilk saatini ekrandan geri almak için tasarlandı. Kısa bir seans sunar ve sonunda kullanıcıyı telefonu bırakmaya davet eder.

İstanbul Medeniyet Üniversitesi · Bilgisayar Mühendisliği · Mobil Programlama dersi final projesi (2026 Güz).

| Karşılama | Giriş | Kayıt | Bugün |
|---|---|---|---|
| ![](docs/screenshots/23_intro.png) | ![](docs/screenshots/01_login.png) | ![](docs/screenshots/02_register.png) | ![](docs/screenshots/03_today.png) |

| Seans süresi | Isınma: Sudoku | Isınma: Çengel | Isınma: Masa düzeni |
|---|---|---|---|
| ![](docs/screenshots/04_length.png) | ![](docs/screenshots/05_warmup_sudoku.png) | ![](docs/screenshots/06_warmup_crossword.png) | ![](docs/screenshots/07_warmup_seating.png) |

| Odaklanma | Zirve: Kelime avı | Zirve: Okuma | Soğuma |
|---|---|---|---|
| ![](docs/screenshots/08_focus.png) | ![](docs/screenshots/09_peak_words.png) | ![](docs/screenshots/10_peak_reading.png) | ![](docs/screenshots/11_cooldown.png) |

| Seans özeti | Seans sonrası | Kahve köşesi | Kâğıda geç |
|---|---|---|---|
| ![](docs/screenshots/12_summary.png) | ![](docs/screenshots/13_today_done.png) | ![](docs/screenshots/24_corner.png) | ![](docs/screenshots/21_paper_length.png) |

| Kitaplık | Alıntı defteri | Günlük | Duygu takvimi |
|---|---|---|---|
| ![](docs/screenshots/14_library.png) | ![](docs/screenshots/25_quotes.png) | ![](docs/screenshots/15_journal.png) | ![](docs/screenshots/26_feelings.png) |

| Gruplar | Bugünün masası | Avatar seçimi | Ortak bulmaca |
|---|---|---|---|
| ![](docs/screenshots/16_groups.png) | ![](docs/screenshots/17_group_today.png) | ![](docs/screenshots/27_avatar.png) | ![](docs/screenshots/28_group_game.png) |

| Ortak kitaplık | Grubun kitabı | Sohbet | Profil |
|---|---|---|---|
| ![](docs/screenshots/18_book_club.png) | ![](docs/screenshots/30_club_book.png) | ![](docs/screenshots/29_group_chat.png) | ![](docs/screenshots/19_profile.png) |

| Sabah hatırlatıcısı |
|---|
| <img src="docs/screenshots/20_profile_reminder.png" width="200"> |

**Kâğıda geç** ile oluşan yazdırılabilir menü (4 sayfa A4: Isınma ve Odaklanma, ek bulmacalar, Zirve ve Soğuma, cevaplar):

![](docs/screenshots/22_paper_pdf.png)

> Ekranlardaki kişiler (Elif, Can, Ayşe, Mert), alıntılar ve kayıtlar görüntü için eklenmiş örnek verilerdir. Hatırlatıcı ekranı telefon uygulamasındaki görünümü gösterir; tarayıcı sürümünde bildirimler kapalıdır. Görüntüler `flutter test tool/ekran_goruntuleri_test.dart` ile yeniden üretilir.

---

## APK indirme

Her `main` gönderiminde GitHub Actions testleri çalıştırır ve Android APK'sını derler ([iş akışı](.github/workflows/android.yml)).

1. Deponun **Actions** sekmesinde **Android APK** iş akışının en son yeşil çalışmasını aç.
2. Sayfanın altındaki **Artifacts** bölümünden `sabah-masasi-apk` dosyasını indir (GitHub'a giriş gerekir) ve zip'i aç.
3. `app-release.apk` dosyasını telefona at; kurarken "bilinmeyen kaynaklara izin ver" seçeneğini onayla.

---

## Özellikler

### Dört aşamalı sabah seansı
Kullanıcı ne kadar vakti olduğunu seçer: **15 dk (Espresso)**, **30 dk (Filtre kahve)** ya da **60 dk (Uzun kahvaltı)**. Seans dört aşamadan oluşur, her aşamanın kendi zamanlayıcısı vardır:

| Aşama | İçerik |
|---|---|
| ☕ **Isınma** | Üç bulmacadan biri ya da hepsi: **Sudoku** (zorluk seans uzunluğuna göre), **çengel bulmaca** (Türkçe ekran klavyesiyle) ve özgün mantık bulmacası **Masa düzeni** (misafirleri ipuçlarına göre kahvaltı masasına oturt). Hepsinde tek çözüm garanti, ipucu alınabilir. |
| 🎯 **Odaklanma** | Günün sorusu ve **günün 3 işi** (kısa bir niyet listesi). |
| 🔥 **Zirve** | Temalı **kelime avı** ve **okuma bloğu**: kitaplıktaki kitap seçilir, kalınan sayfa girilir. |
| 🌿 **Soğuma** | Ruh hâli seçimi ve **serbest yazım** (günlüğe kaydedilir, yalnızca kullanıcı görür). |

- **Yumuşak zamanlayıcı:** Süre bitince kullanıcı bir sonraki aşamaya zorlanmaz, yalnızca "Süre doldu" bilgisi çıkar. Zamanlayıcı duraklatılabilir.
- **Sakin ekran:** Seans boyunca alt menü yoktur. Yanlışlıkla çıkışa karşı onay sorulur; yarıda çıkılsa da yazılanlar, günün planı ve okunan sayfa kaydedilir.
- **Günün menüsü:** Bulmacalar, kelime avı teması ve günün sorusu tarihten üretilen bir tohumla (seed) seçilir. Aynı gün herkes aynı menüyü alır; gruplar bu sayede aynı bulmacaları çözer.
- **Kâğıda geç:** Günün menüsü 4 sayfalık, yazdırılabilir bir **PDF** olur (bulmacalar, yazı alanları, katlanıp arkaya konan cevap sayfası). Sabah telefonu hiç açmadan kâğıtta yapılır; bitince uygulamada "Kâğıtta tamamladım" ile seriye eklenir.

### Gruplar (Firebase)
- **Grup kur / koda katıl:** Her grubun 6 karakterlik davet kodu vardır (karışan 0/O, 1/I karakterleri kullanılmaz).
- **Bugünün masası:** Herkes kendi avatarını (hayvan, renk, süs) seçer; seansını bitiren masaya oturur, diğerlerinin sandalyesi boş bekler. Seans bitince sonuç gruplara kendiliğinden gönderilir. Skor tablosu çözülen bulmaca sayısı ve Sudoku süresine göre sıralanır; henüz oturmayanlar ayrıca listelenir.
- **Ortak kitaplık:** Grubun okuduğu, sıradaki ve biten kitapları aynı ahşap kitaplığın etiketli raflarında durur; her üye kitap ekleyebilir, durumunu değiştirebilir. Her kitabın kendi sayfasında üyelerin ilerleme çubukları ve notlar vardır. Notlar yazıldığı sayfaya göre **spoiler korumalıdır**: o sayfaya gelmeyen üye notu gizli görür, isterse açar.
- **Ortak bulmaca:** Grubun birlikte çözdüğü büyük bir çengel. Sıra ve süre yoktur; isteyen istediği zaman girer, bulduğu kelime avatarının rengine boyanır. Herkesin her bulmacada 3 ipucu hakkı vardır. Bitince yeni tur açılır.
- **Sohbet:** Üyeler anlık yazışır; herkes yalnızca kendi mesajını silebilir. Uygulama ekranı bıraktırmak için tasarlandığından bildirim ve "görüldü" bilgisi yoktur.
- Firebase ayarlanmamışsa uygulama tamamen **çevrimdışı** çalışır, Gruplar sekmesi bunu açıklar.

### Kahve köşesi
Bugün ekranındaki fincan kartından açılır (Profil'de de kısayolu var). Bullet journal havasında, noktalı kâğıt üzerinde bir sayfa: her sabahın kahvesi burada birikir.
- **Sabah haritası:** Ay görünümünde seans yapılan her gün bir fincan çizimidir; kahvenin tonu o sabahki ruh hâlini gösterir (sütlüden demliye). Bir güne dokununca o sabahın özeti açılır: süre, bulmaca, okunan sayfa, ruh hâli ve günlükten bir satır. Yıl görünümü 12 ayı tek sayfada gösterir; altında o yılın sabah sayısı, en uzun seri ve en sık oturulan gün.
- **Fincan rafı:** Dokuz fincan sabah alışkanlıklarıyla kazanılır (ilk seans, ilk kâğıt seansı, 60 dakikalık seans, 7 ve 30 günlük seri, ilk biten kitap, 25 bulmaca, 30 sabah). Kazanılmayanlar kesik çizgili silüet olarak koşuluyla görünür. Seçilen fincan takvimde ve Bugün ekranında kullanılır. Tüm fincanlar `CustomPainter` ile çizilir, görsel dosyası yoktur.
- Veriler mevcut seans kayıtlarından türetilir, yani geçmiş sabahlar da haritada görünür.

### Alıntı defteri
Kitaplık ekranının üstündeki tırnak simgesinden açılır. Okunan kitaplardan cümleler sayfa numarasıyla saklanır; kitaba göre süzülür, uzun basınca silinir. Alıntı kitabın detayından ya da seanstaki okuma bloğunun sonundaki "Aklında kalan bir cümle?" alanından eklenir.

### Diğer ekranlar
- **Bugün:** saate göre selamlama, günün menüsü, **seri (streak)**, haftalık kahve fincanı göstergesi, günün 3 işinin işaretlenmesi.
- **Kitaplık:** Okunuyor / Okunacak / Bitti sekmelerinin her biri ahşap bir kitaplıktır; kitaplar raflarda sırtları görünecek şekilde durur, kalınlıkları sayfa sayısından, renkleri kapaktan gelir, raflar doldukça yenisi açılır. Dokunulan kitap raftan öne çekilir. **Google Books API** ile arama (başarısız olursa otomatik **Open Library** yedeği), elle ekleme, ilerleme çubuğu ve kaydırıcı. Son sayfaya gelince kitap otomatik "Bitti" olur.
- **Günlük:** tek bir spiral ciltli defter; **her gün bir sayfadır** ve sayfalar çevrilir. Sayfada günün sorusu ve cevabı, seansta yazılanlar ve sonradan eklenen notlar bir arada durur. Yazılarda başlık, duygular, etiketler, fotoğraf ve yazma ipucu. Yazarken **otomatik taslak** saklanır, sayfalar sonradan düzenlenir ve favorilenir. Türkçe arama, duygu/etiket süzgeci, **duygu takvimi** ve aylık dağılım. İsteğe bağlı **PIN kilidi** ve fotoğraflar dahil **dosyaya yedekleme / geri yükleme**.
- **Profil:** son 7 günün grafiği ve toplam istatistikler (seans, süre, güncel/en uzun seri, çözülen bulmaca, kelime, sayfa, bitirilen kitap, ortalama ruh hâli) ve **sabah hatırlatıcısı** (her gün seçilen saatte yerel bildirim).
- **Hesap:** kayıt ol / giriş yap / çıkış / **hesabı sil** (şifre onayıyla, tüm veriler silinir). Firebase ayarlıysa **Firebase Authentication**, değilse cihazda tuzlanmış **SHA-256** özetiyle çalışır. Her kullanıcının verisi ayrı tutulur.

---

## Teknolojiler

| Alan | Seçim | Neden |
|---|---|---|
| Çatı | **Flutter 3.50 / Dart 3.14** | Tek kod tabanıyla Android, iOS ve web |
| Arayüz | `material_ui` (Material 3) | Flutter 3.47'den itibaren Material bileşenleri bu pakette |
| Durum yönetimi | **Provider** (`ChangeNotifier`) | Derste işlenen, sade ve test edilebilir yapı |
| Bulut | **Firebase Authentication** + **Cloud Firestore** (NoSQL) | Hesaplar, gruplar, skorlar ve kitap kulübü; anlık güncellenen `Stream`'ler |
| Yerel veri | `shared_preferences` (JSON) | Kişisel veriler (kitaplık, günlük, seanslar) cihazda; internetsiz çalışma |
| Bildirim | `flutter_local_notifications` + `timezone` | Sabah hatırlatıcısı |
| PDF | `pdf` + `printing` | "Kâğıda geç" çıktısı |
| Ağ | `http` + **Google Books API** / **Open Library API** | Kitap arama, `FutureBuilder` ile yükleniyor/hata/sonuç durumları |
| Fotoğraf ve dosya | `image_picker`, `path_provider`, `file_picker` | Günlük fotoğrafları cihazda; yedek dosyası kaydetme/açma |
| Güvenlik | `crypto` (SHA-256 + tuz) | Şifreler ve günlük PIN'i düz metin saklanmaz |
| Yazı tipleri | Lora + Nunito (OFL, uygulamaya gömülü) | Kâğıt / kitap hissi, internetsiz de doğru görünüm |
| Test | `flutter_test`, `http/testing`, `fake_cloud_firestore`, `firebase_auth_mocks`, Firestore emülatörü | Birim, uçtan uca arayüz ve güvenlik kuralı testleri |

### Çizimler
Uygulamada emoji yerine palete uygun, kendi çizim setimiz kullanılır: aşamalar, ruh hâlleri, duygular, 30 hayvanlı avatarlar ve giriş sahneleri. Ayrıntılar: [docs/gorseller.md](docs/gorseller.md).

### Renk paleti
Krem `#F6F0E6` · Kâğıt `#FBF8F2` · Espresso `#4A3426` · Kahve `#7B5B45` · Latte `#D9C3A5` · Adaçayı `#5F7A5C`

---

## Mimari

Katmanlı bir yapı kullanılır: **Ekranlar → Provider'lar → Repository arayüzleri → Depolama / API**. Ekranlar verinin nereden geldiğini bilmez. Örneğin yerel kimlik doğrulama, ekranlara dokunmadan Firebase Authentication ile değiştirilebilir.

```
lib/
├── main.dart                    # Başlatma; Firebase ayarlıysa çevrimiçi, değilse yerel mod
├── firebase_options.dart        # Firebase proje ayarları (boşsa çevrimdışı)
├── app.dart                     # MaterialApp, provider ağacı, oturum yönlendirmesi
├── core/                        # Tema, tarih yardımcıları, form doğrulayıcıları
├── models/                      # AppUser, Book, JournalEntry, DailyPlan, SessionRecord
├── data/
│   ├── local_store.dart         # JSON anahtar-değer deposu
│   ├── auth_repository.dart     # AuthRepository arayüzü + yerel uygulama
│   ├── firebase_auth_repository.dart # Firebase Authentication uygulaması
│   ├── social_repository.dart   # Gruplar, skorlar, kitap kulübü (Cloud Firestore)
│   ├── user_data_repository.dart# Kullanıcı verisi arayüzü + yerel uygulama
│   ├── book_search_service.dart # Google Books + Open Library
│   └── stats.dart               # Seri ve istatistik hesapları (saf mantık)
├── state/                       # Provider'lar: auth, routine, library, journal, session, reminder
├── services/                    # Bildirim zamanlayıcı (arayüz + gerçek + boş)
├── paper/                       # "Kâğıda geç" PDF menüsü
├── games/
│   ├── sudoku/                  # Üretici/çözücü + oynanabilir tahta
│   ├── word_search/             # Üretici + oynanabilir ızgara
│   ├── crossword/               # Çengel bulmaca üretici + Türkçe klavyeli tahta
│   └── seating/                 # "Masa düzeni" mantık bulmacası
├── content/                     # Günün soruları, kelime temaları, çengel kelime havuzu, günün menüsü
├── screens/                     # auth, home, session (+stages), library, journal, groups, paper, profile
└── widgets/                     # Kahve fincanı göstergesi, kartlar, istatistik ızgarası
```

### Öne çıkan algoritmalar
- **Sudoku üretici** (`lib/games/sudoku/sudoku.dart`): Önce geri izleme (backtracking) ile rastgele, tam dolu ve geçerli bir tahta üretilir. Sonra hücreler rastgele sırayla silinir. Her silmeden sonra çözüm sayısı (en az adaylı hücre sezgiseliyle, MRV) sayılır. Birden fazla çözüm çıkarsa hücre geri konur, böylece her bulmacanın **tek çözümü** vardır.
- **Kelime avı üretici** (`lib/games/word_search/word_search.dart`): Kelimeler uzundan kısaya, rastgele yön ve konuma yerleştirilir; kesişen harfler paylaşılabilir. Boş hücreler Türk alfabesiyle doldurulur. Türkçe büyük harf dönüşümü (i→İ, ı→I) ayrıca ele alınır.
- **Çengel bulmaca üretici** (`lib/games/crossword/crossword.dart`): İlk kelime ortaya yatay konur, sonraki her kelime mevcut harflerle **en çok kesişen** konuma yerleştirilir. Bitişik kelimelerin anlamsız harf dizileri oluşturmaması için komşu hücreler kontrol edilir; ızgara kırpılıp kelimeler satır sırasıyla numaralanır.
- **Masa düzeni üretici** (`lib/games/seating/seating.dart`): Rastgele bir oturma düzeni seçilir, bu düzende doğru olan ipuçları (ör. "Cem uçlarda oturmuyor", "Ayşe, Bora'nın hemen solunda") karıştırılıp olası düzen sayısı **bire inene kadar** eklenir. Sonra gereksiz ipuçları atılır; her ipucu gereklidir ve çözüm tektir. İsimlerin ekleri Türkçe ünlü uyumuyla üretilir.
- **Seri hesabı** (`lib/data/stats.dart`): Bugün henüz seans yapılmadıysa seri dünden itibaren sayılır. Böylece sabah uygulamayı açan kullanıcı serisini "kaybolmuş" görmez.

---

## Kurulum ve çalıştırma

Gereksinim: **Flutter 3.50 veya üzeri** (`flutter --version`). Eski bir sürümünüz varsa önce `flutter upgrade` çalıştırın.

```bash
git clone <depo-adresi>
cd sabah_masasi
flutter pub get
flutter run
```

İsteğe bağlı: Google Books için kendi API anahtarınızla çalıştırma (anahtarsız kullanımın günlük kotası paylaşımlıdır; kota dolarsa uygulama otomatik olarak Open Library'ye geçer):

```bash
flutter run --dart-define=GOOGLE_BOOKS_API_KEY=ANAHTARINIZ
```

### Firebase (Gruplar için)

Uygulama `sabah-masasi` Firebase projesine bağlıdır (Authentication: E-posta/Şifre, Cloud Firestore: `eur3`). Firebase'e ulaşılamazsa uygulama çökmeden yerel modda açılır.

Gerçek projeye karşı uçtan uca deneme (iki geçici hesap açar, grup/skor/kitap kulübü işlemlerini ve kuralların engellediklerini sınar, sonra her şeyi siler):

```bash
cd firestore_test && npm install && npm run live
```

Başka bir Firebase projesine geçmek için:

1. [Firebase konsolunda](https://console.firebase.google.com) proje oluşturun; **Authentication → E-posta/Şifre**'yi açın, **Firestore Database** oluşturun.
2. Proje ayarlarından bir **Web** ve bir **Android** uygulaması ekleyin (paket adı `com.sabahmasasi.sabah_masasi`).
3. Verilen değerleri `lib/firebase_options.dart` içindeki boş sabitlere yazın (`projectId`, `apiKey`, `appId`, `messagingSenderId`). Bu değerler gizli değildir; erişimi güvenlik kuralları korur.
4. Güvenlik kurallarını yükleyin: `firebase deploy --only firestore:rules` (ya da `firestore.rules` içeriğini konsoldaki **Kurallar** sekmesine yapıştırın).

Veri modeli (NoSQL):

```
users/{uid}                       ad, avatar
invites/{kod}                     groupId
groups/{id}                       name, code, ownerId, memberIds[], members{uid: ad}, avatars{uid: kod}, gameRound, book{title, author, pageCount}
groups/{id}/scores/{gün_uid}      puzzles, sudokuSeconds, minutes, onPaper
groups/{id}/progress/{uid}        name, page
groups/{id}/notes/{otomatik}      uid, name, text, page, createdAt
groups/{id}/finds/{tur_kelime}    uid, round, word
groups/{id}/messages/{otomatik}   uid, name, text, createdAt (sunucu saati)
```

### APK alma

```bash
flutter build apk --release
```

Çıktı: `build/app/outputs/flutter-apk/app-release.apk`

> Not: Şu an yayın derlemesi Flutter'ın varsayılan **debug** anahtarıyla imzalanır. Bu, ders teslimi ve telefona kurmak için yeterlidir. Play Store'a yüklemek için ayrı bir imza anahtarı (keystore) oluşturmak gerekir.

### Testler

```bash
flutter analyze
flutter test
```

171 Dart testi: bulmaca motorları (Sudoku, kelime avı, çengel, masa düzeni; yüzlerce tohumla tek çözüm/geçerlilik), tahtaların dokunma davranışı, seri/istatistik, yerel ve Firebase kimlik doğrulama (`firebase_auth_mocks`), gruplar/skor/kitap kulübü deposu (`fake_cloud_firestore`), hatırlatıcı, PDF menüsü, kitap arama ve **uçtan uca arayüz testleri** (kayıt → seans → sonuç; kâğıt modu; koda katılma → skor tablosu → kitap kulübü → spoiler koruması → gruptan ayrılma; ayrılınca ve hesap silinince grup verisinin temizlenmesi).

Firestore **güvenlik kuralları** ayrıca gerçek Firestore emülatöründe 71 senaryoyla sınanır (başkası adına skor yazamama, üye olmayanın grubu görememesi, davet kodlarının listelenememesi vb.):

```bash
cd firestore_test && npm install && npm test
```

---

## Yol haritası

- [x] Firebase Authentication + Cloud Firestore, gruplar, kitap kulübü
- [x] Çengel bulmaca, Masa düzeni
- [x] Sabah hatırlatıcısı
- [x] "Kâğıda geç" PDF modu
- [x] Günlük: defter tasarımı, PIN kilidi, dosyaya yedek
- [ ] Kişisel verilerin (kitaplık, günlük) isteğe bağlı bulut yedeği
- [ ] Barkodla (ISBN) kitap ekleme
- [ ] Grup içinde ortak seri ve haftalık özet

## Lisanslar
Lora ve Nunito yazı tipleri SIL Open Font License ile kullanılmıştır (`assets/fonts/OFL-*.txt`).
