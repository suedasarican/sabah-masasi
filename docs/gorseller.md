# Görseller

Uygulamada emoji kullanılmaz; yerine kendi çizim setimiz vardır.

| Klasör | İçerik | Kod |
|---|---|---|
| `assets/art/` | Renkli çizimler: aşamalar, ruh hâli fincanları, boş ekranlar, madalyalar (SVG) | `AppArt`, `ArtIcon` |
| `assets/icons/` | Tek renkli çizgi ikonlar: alt menü, form, istatistik (SVG) | `AppGlyph`, `GlyphIcon` |
| `assets/scenes/` | Karşılama, giriş ve kayıt sahneleri (WebP, saydam zemin) | `AppScene`, `SceneImage` |

Çizimler Google Gemini ile, uygulamanın paletine göre üretildi. Alev, grup, kapalı
göz ve ruh hâli ikonları sonradan elle düzenlendi; sahnelerin zemini saydamlaştırıldı.

Yeni çizim eklerken: 48x48 tuval, 2 birim `#4A3426` kontur, yuvarlak uçlar, düz dolgu
(`#FBF8F2`, `#D9C3A5`, `#7B5B45`, `#8FA58B`, `#C97B5A`). Çizgi ikonlar 24x24 ve 1,7 birim kontur.
