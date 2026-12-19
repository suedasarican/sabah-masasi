# ☕ Sabah Masası

> Güne ekrana değil, zihnine bakarak başla.

**Sabah Masası**, sabahın ilk dakikalarını sosyal medya yerine küçük zihin egzersizlerine, okumaya ve yazmaya ayırmak isteyenler için bir **sabah rutini** uygulamasıdır. Uygulama ekran süresini artırmak için değil, sabahın ilk saatini ekrandan geri almak için tasarlandı. Kısa bir seans sunar ve sonunda kullanıcıyı telefonu bırakmaya davet eder.

İstanbul Medeniyet Üniversitesi · Bilgisayar Mühendisliği · Mobil Programlama dersi final projesi (2026 Güz).

| Giriş | Bugün | Isınma (Sudoku) | Zirve (Kelime avı) |
|---|---|---|---|
| ![](docs/screenshots/01_login.png) | ![](docs/screenshots/03_today.png) | ![](docs/screenshots/05_warmup.png) | ![](docs/screenshots/07_peak_words.png) |

| Odaklanma | Soğuma | Seans özeti | Günlük |
|---|---|---|---|
| ![](docs/screenshots/06_focus.png) | ![](docs/screenshots/09_cooldown.png) | ![](docs/screenshots/10_summary.png) | ![](docs/screenshots/13_journal.png) |

---

## Özellikler

### Dört aşamalı sabah seansı
Kullanıcı ne kadar vakti olduğunu seçer: **15 dk (Espresso)**, **30 dk (Filtre kahve)** ya da **60 dk (Uzun kahvaltı)**. Seans dört aşamadan oluşur, her aşamanın kendi zamanlayıcısı vardır:

| Aşama | İçerik |
|---|---|
| ☕ **Isınma** | Günün Sudoku'su. Zorluk seans uzunluğuna göre değişir. Hatalı rakamlar kırmızı görünür, ipucu alınabilir. |
| 🎯 **Odaklanma** | Günün sorusu ve **günün 3 işi** (kısa bir niyet listesi). |
| 🔥 **Zirve** | Temalı **kelime avı** ve **okuma bloğu**: kitaplıktaki kitap seçilir, kalınan sayfa girilir. |
| 🌿 **Soğuma** | Ruh hâli seçimi ve **serbest yazım** (günlüğe kaydedilir, yalnızca kullanıcı görür). |

- **Yumuşak zamanlayıcı:** Süre bitince kullanıcı bir sonraki aşamaya zorlanmaz, yalnızca "Süre doldu" bilgisi çıkar. Zamanlayıcı duraklatılabilir.
- **Sakin ekran:** Seans boyunca alt menü yoktur. Yanlışlıkla çıkışa karşı onay sorulur; yarıda çıkılsa da yazılanlar, günün planı ve okunan sayfa kaydedilir.
- **Günün menüsü:** Sudoku, kelime avı teması ve günün sorusu tarihten üretilen bir tohumla (seed) seçilir. Aynı gün herkes aynı menüyü alır. Bu, ileride grupların aynı bulmacayı çözmesinin temelidir.

### Diğer ekranlar
- **Bugün:** saate göre selamlama, günün menüsü, **seri (streak)**, haftalık kahve fincanı göstergesi, günün 3 işinin işaretlenmesi.
- **Kitaplık:** Okunuyor / Okunacak / Bitti listeleri. **Google Books API** ile arama (başarısız olursa otomatik **Open Library** yedeği), elle ekleme, ilerleme çubuğu ve kaydırıcı. Son sayfaya gelince kitap otomatik "Bitti" olur.
- **Günlük:** serbest yazım sayfaları, ruh hâli, okuma ve silme. Seans dışında da yeni sayfa yazılabilir.
- **Profil:** son 7 günün grafiği ve toplam istatistikler (seans, süre, güncel/en uzun seri, Sudoku, kelime, sayfa, bitirilen kitap, ortalama ruh hâli).
- **Hesap:** kayıt ol / giriş yap / çıkış / **hesabı sil** (şifre onayıyla, tüm veriler silinir). Form doğrulamaları var, şifreler tuzlanıp **SHA-256** ile özetlenir. Her kullanıcının verisi ayrı tutulur.

---

## Teknolojiler

| Alan | Seçim | Neden |
|---|---|---|
| Çatı | **Flutter 3.50 / Dart 3.14** | Tek kod tabanıyla Android, iOS ve web |
| Arayüz | `material_ui` (Material 3) | Flutter 3.47'den itibaren Material bileşenleri bu pakette |
| Durum yönetimi | **Provider** (`ChangeNotifier`) | Derste işlenen, sade ve test edilebilir yapı |
| Yerel veri | `shared_preferences` (JSON) | İnternetsiz çalışma (offline-first) |
| Ağ | `http` + **Google Books API** / **Open Library API** | Kitap arama, `FutureBuilder` ile yükleniyor/hata/sonuç durumları |
| Güvenlik | `crypto` (SHA-256 + tuz) | Şifreler düz metin saklanmaz |
| Yazı tipleri | Lora + Nunito (OFL, uygulamaya gömülü) | Kâğıt / kitap hissi, internetsiz de doğru görünüm |
| Test | `flutter_test`, `http/testing` | Birim ve uçtan uca arayüz testleri |

### Renk paleti
Krem `#F6F0E6` · Kâğıt `#FBF8F2` · Espresso `#4A3426` · Kahve `#7B5B45` · Latte `#D9C3A5` · Adaçayı `#5F7A5C`

---

## Mimari

Katmanlı bir yapı kullanılır: **Ekranlar → Provider'lar → Repository arayüzleri → Depolama / API**. Ekranlar verinin nereden geldiğini bilmez. Örneğin yerel kimlik doğrulama, ekranlara dokunmadan Firebase Authentication ile değiştirilebilir.

```
lib/
├── main.dart                    # Başlatma (tarih yerelleştirme, depo)
├── app.dart                     # MaterialApp, provider ağacı, oturum yönlendirmesi
├── core/                        # Tema, tarih yardımcıları, form doğrulayıcıları
├── models/                      # AppUser, Book, JournalEntry, DailyPlan, SessionRecord
├── data/
│   ├── local_store.dart         # JSON anahtar-değer deposu
│   ├── auth_repository.dart     # AuthRepository arayüzü + yerel uygulama
│   ├── user_data_repository.dart# Kullanıcı verisi arayüzü + yerel uygulama
│   ├── book_search_service.dart # Google Books + Open Library
│   └── stats.dart               # Seri ve istatistik hesapları (saf mantık)
├── state/                       # Provider'lar: auth, routine, library, journal, session
├── games/
│   ├── sudoku/                  # Üretici/çözücü + oynanabilir tahta
│   └── word_search/             # Üretici + oynanabilir ızgara
├── content/daily_content.dart   # Günün soruları, kelime temaları, yazma ipuçları
├── screens/                     # auth, home, session (+stages), library, journal, profile
└── widgets/                     # Kahve fincanı göstergesi, kartlar, istatistik ızgarası
```

### Öne çıkan algoritmalar
- **Sudoku üretici** (`lib/games/sudoku/sudoku.dart`): Önce geri izleme (backtracking) ile rastgele, tam dolu ve geçerli bir tahta üretilir. Sonra hücreler rastgele sırayla silinir. Her silmeden sonra çözüm sayısı (en az adaylı hücre sezgiseliyle, MRV) sayılır. Birden fazla çözüm çıkarsa hücre geri konur, böylece her bulmacanın **tek çözümü** vardır.
- **Kelime avı üretici** (`lib/games/word_search/word_search.dart`): Kelimeler uzundan kısaya, rastgele yön ve konuma yerleştirilir; kesişen harfler paylaşılabilir. Boş hücreler Türk alfabesiyle doldurulur. Türkçe büyük harf dönüşümü (i→İ, ı→I) ayrıca ele alınır.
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

53 test: Sudoku ve kelime avı motorları, seri/istatistik hesapları, kimlik doğrulama (hesap silme dahil), provider'lar (gece yarısı gün değişimi dahil), kitap arama (sahte HTTP istemcisiyle, yedek servise geçiş dahil), Sudoku ve kelime avı tahtalarının dokunma/sürükleme davranışı ve **uçtan uca arayüz testleri** (kayıt ol → seansı tamamla → sonuçları gör → çıkış/giriş; seanstan yarıda çıkış; hesap silme).

---

## Yol haritası

- [ ] **Firebase Authentication + Cloud Firestore:** Bulut yedekleme ve cihazlar arası senkronizasyon. `AuthRepository` ve `UserDataRepository` arayüzlerinin Firebase uygulamaları yazılacak.
- [ ] **Sabah masası grupları:** Arkadaşlarla grup kurma, gruptakilerin aynı günün menüsünü alması, "bugün kim tamamladı" listesi, ortak seri.
- [ ] **Kitap kulübü:** Aynı kitabı okuyan grup, sayfa ilerlemeleri ve bölüme bağlı, spoiler korumalı yorumlar.
- [ ] **Sabah hatırlatıcısı:** Yerel bildirim.
- [ ] **"Kâğıda geç" modu:** Günün menüsünü yazdırılabilir PDF olarak verip ekran süresini daha da azaltmak.
- [ ] Barkodla (ISBN) kitap ekleme.

## Lisanslar
Lora ve Nunito yazı tipleri SIL Open Font License ile kullanılmıştır (`assets/fonts/OFL-*.txt`).
