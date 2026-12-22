# Kahve köşesi ve Alıntı defteri — tasarım

Dal: `feature/kahve-kosesi` (main'e dokunulmaz). Canlı masa bu işin kapsamı dışında.

## Amaç
Seriyi tek bir sayıdan çıkarıp bakması keyifli, biriken bir "defter"e dönüştürmek (bullet journal hissi): her sabah içilen kahve köşede bir fincan olarak kalır. Okunan kitaplardan cümleleri saklamak için kişisel bir alıntı defteri.

## Kararlar (kullanıcı)
- Kahve köşesi **Bugün ekranından** açılır (fincan/seri kartına dokununca). 5 sekme korunur; Profil'e ek kısayol.
- Fincan koleksiyonu + sabah haritası Kahve köşesinde birleşir.
- Alıntı defteri eklenir.
- Yeni ekranlarda **emoji yok**, tasarım şık ve uygulamanın paletine (krem, kâğıt, espresso, latte, adaçayı) ve yazı tiplerine (Lora, Nunito) uygun.

## Yaklaşımlar
- (a) Bugün ekranından açılan sayfa — **seçildi**: sekme sınırı korunur, fincan zaten orada.
- (b) Profil yerine "Köşe" sekmesi — Profil'in yeniden düzenlenmesini gerektirir.

## Kahve köşesi
- Noktalı defter kâğıdı zemin, serif başlık.
- **Ay görünümü**: 7 sütunlu takvim. Seans yapılan gün = seçili fincanın küçük çizimi; kahve tonu o günün ruh hâline göre (yoksa orta ton). Boş gün silik nokta, bugün el çizimi halka. Ay ileri/geri. Güne dokununca alt sayfa: seans sayısı, süre, bulmaca, okunan sayfa, ruh hâli (metin), o günün günlüğünden bir satır.
- **Yıl görünümü**: 12 küçük ay ızgarası (ısı haritası); altında o yılki sabah sayısı, en uzun seri, en sık oturulan gün.
- **Raf**: kodla çizilen (CustomPainter) fincanlar; kilitli olanlar kesik çizgili silüet + koşul metni. Açık fincana dokun → "Bunu kullan". Seçili fincan takvimde ve Bugün kartında görünür.
- Fincanlar ve koşulları (öneri, uygulayıcı ince ayar yapabilir): Beyaz porselen (her zaman), Espresso fincanı (ilk seans), Kraft bardak (ilk kâğıt seansı), Uzun kahvaltı kupası (ilk 60 dk seans), Çini fincan (7 günlük seri), Kitap kupası (ilk biten kitap), Bulmaca fincanı (25 bulmaca), Emaye kupa (30 seans), Yaldızlı fincan (30 günlük seri).
- Veri: mevcut seans kayıtlarından türetilir (geçmişe dönük dolar). Yeni saklanan tek şey seçili fincan kimliği (`u.<uid>.cup`).

## Alıntı defteri
- Model: id, bookId, kitap adı, yazar, sayfa (isteğe bağlı), metin, tarih. Yerel depoda `u.<uid>.quotes`.
- Ekleme: kitap detayında "Alıntı ekle"; seansta okuma bloğunda isteğe bağlı "Aklında kalan bir cümle?" alanı.
- Ekran: Kitaplık AppBar'ında "Alıntılar" düğmesi → kâğıt kartlar (italik Lora alıntı, ince çizgi, kitap · sayfa), kitaba göre filtre, uzun basınca silme onayı. Boş durum emoji'siz.
- Gruba paylaşım kapsam dışı.

## Kalite
- Fincan kilit kuralları ve harita verisi saf mantık (`lib/data/`) + birim testleri.
- Alıntı sağlayıcısı için birim testi, iki yeni ekran için arayüz testi.
- `flutter analyze` ve `flutter test` temiz.
- Hesap silme mevcut `u.<uid>.` öneki temizliğiyle yeni verileri de siler.
