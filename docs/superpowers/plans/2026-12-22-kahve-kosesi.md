# Kahve köşesi ve Alıntı defteri Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bugün ekranından açılan Kahve köşesi (ay/yıl sabah haritası + fincan rafı) ve Kitaplık'tan açılan Alıntı defteri.

**Architecture:** Saf mantık `lib/data/` altında (fincan kuralları, harita verisi), kalıcı veri `UserDataRepository` üzerinden `u.<uid>.*` anahtarlarında, durum `ChangeNotifier` provider'larında (`_UserScope` içinde), çizimler `CustomPainter` ile.

**Tech Stack:** Flutter 3.50, `material_ui`, Provider, shared_preferences (LocalStore), flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-22-kahve-kosesi-design.md`

## Global Constraints
- Dal `feature/kahve-kosesi`; main'e commit yok.
- Yeni ekranlarda emoji yok; ikonlar Material Icons ya da CustomPainter.
- Renkler yalnızca `AppColors`, yazı tipleri `AppFonts` (Lora başlık/alıntı, Nunito gövde).
- Yeni kalıcı anahtarlar: `u.<uid>.quotes`, `u.<uid>.cup`.
- Arayüz metinleri Türkçe.

## Review Focus
- Hiç seansı olmayan kullanıcı: köşe boş takvim + yalnızca "Beyaz porselen" açık, çökme yok.
- Aynı gün birden fazla seans: tek fincan, ruh hâli o günün ortalaması, özet toplamları.
- Ay geçişleri: Pazartesi ile başlayan takvim, 28/29/30/31 günlük aylar ve şubat artık yıl doğru hizalanır.
- Seçili fincan artık kilitliyse (ör. veri silinmiş) varsayılana düşülür.
- Boş/yalnızca boşluk alıntı metni kaydedilmez; sayfa boşsa null.

---

### Task 1: Alıntı modeli, depo ve provider
**Files:** Create `lib/models/quote.dart`, `lib/state/quote_provider.dart`; Modify `lib/data/user_data_repository.dart`, `lib/app.dart`; Test `test/state/quote_provider_test.dart`
**Produces:** `Quote{id, bookId?, bookTitle, author, page?, text, createdAt}` + toJson/fromJson; repo `loadQuotes()/saveQuotes(List<Quote>)`; `QuoteProvider(repo)`: `load()`, `quotes` (yeni en üstte), `add({required String text, required String bookTitle, String author='', String? bookId, int? page}) -> Future<Quote?>` (boş metinde null), `remove(id)`, `forBook(bookId)`, `bookTitles` (filtre için, benzersiz).
- [ ] Test: ekle → yeniden yükle kalıcı; boş metin null; sıralama; kullanıcı ayrımı.
- [ ] Uygula, `flutter test test/state/quote_provider_test.dart` PASS, commit.

### Task 2: Fincan kataloğu ve kilit kuralları + seçili fincan
**Files:** Create `lib/data/cups.dart`, `lib/state/cup_provider.dart`; Modify repo (`loadCup()/saveCup(String)`), `lib/app.dart`; Test `test/data/cups_test.dart`
**Produces:** `enum CupStyle {porcelain, espresso, kraft, breakfast, cini, book, puzzle, enamel, gilded}` (title, condition metni); `CupProgress.from(sessions, finishedBooks, {today})` → `bool isUnlocked(CupStyle)`, `List<CupStyle> unlocked`; kurallar: porcelain her zaman; espresso ≥1 seans; kraft ≥1 onPaper; breakfast ≥1 `SessionLength.long`; cini bestStreak≥7; book finishedBooks≥1; puzzle puzzlesSolved≥25; enamel ≥30 seans; gilded bestStreak≥30. `CupProvider(repo)`: `load()`, `selected`, `select(CupStyle)`, `effective(CupProgress)` (kilitliyse porcelain).
- [ ] Test her kural için eşik altı/üstü; effective düşüşü. PASS, commit.

### Task 3: Sabah haritası verisi
**Files:** Create `lib/data/morning_map.dart`; Test `test/data/morning_map_test.dart`
**Produces:** `DayMark{DateTime day, int sessions, int seconds, int puzzles, int pages, double? mood}`; `MorningMap(sessions)`: `DayMark? of(DateTime)`, `List<DateTime?> monthGrid(int year, int month)` (Pazartesi başlangıçlı, baştaki boşluklar null, 7'nin katına null ile tamamlanır), `YearSummary year(int y)` → `{int mornings, int bestStreak, int? busiestWeekday}` (1=Pzt).
- [ ] Test: aynı gün iki seans birleşir, mood ortalaması; Aralık 2026 grid (1 Aralık Salı → 1 null başta); Şubat 2028 29 gün; boş yıl.
- [ ] PASS, commit.

### Task 4: Fincan çizimleri
**Files:** Create `lib/widgets/cup_art.dart`
**Produces:** `CupArt({required CupStyle style, double size=48, double fill=1, Color? coffee, bool locked=false})` — her stil için ayırt edici silüet/desen (kupa vs fincan, çini motif, kraft bant, yaldız kenar, emaye beneği, kitap çizgisi, bulmaca ızgarası); `locked` kesik çizgili silüet. `coffeeForMood(double? mood) -> Color` (latte→espresso).
- [ ] Widget smoke testi tüm stilleri çizer (cups_test içinde). Commit.

### Task 5: Kahve köşesi ekranı
**Files:** Create `lib/screens/corner/coffee_corner_screen.dart`, `lib/screens/corner/day_sheet.dart`, `lib/widgets/dot_paper.dart`; Modify `today_screen.dart` (`_StreakCard` tıklanır, key `open-corner`, seçili fincanla çizim), `profile_screen.dart` (kısayol kartı); Test `test/widget/coffee_corner_test.dart`
- Ay/Yıl `SegmentedButton`; ay başlığı ‹ ›; takvim hücreleri `CupArt` / nokta / bugün halkası; günü seç → `showDaySheet` (süre, bulmaca, sayfa, ruh hâli etiketi, o günün günlüğünden ilk satır).
- Yıl: 12 mini ay ızgarası + özet satırı.
- Raf: yatay sırada fincanlar, raf çizgisi; kilitli → koşul; açık → "Bunu kullan".
- [ ] Test: Bugün'den aç, bugünkü fincan görünür, rafta kilitli fincan koşulu, fincan seç → seçili. PASS, commit.

### Task 6: Alıntı defteri ekranı ve giriş noktaları
**Files:** Create `lib/screens/quotes/quotes_screen.dart`, `lib/screens/quotes/quote_editor.dart`; Modify `library_screen.dart` (AppBar düğmesi key `open-quotes`), `book_detail_sheet.dart` ("Alıntı ekle"), `peak_stage.dart` (isteğe bağlı alan key `peak-quote`, `_save` içinde kaydedilir); Test `test/widget/quotes_test.dart`
- Kartlar: italik Lora, ince çizgi, "Kitap · s. N"; kitap filtre çipleri; uzun bas → silme onayı; boş durum emoji'siz.
- [ ] Test: ekle → listede, filtre, sil. PASS, commit.

### Task 7: Son kontrol
- [ ] `flutter analyze` temiz, `flutter test` tamamı PASS, README'ye kısa bölüm, commit.
