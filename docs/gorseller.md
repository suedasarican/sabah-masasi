# Görseller

Uygulamada emoji kullanılmaz; yerine kendi çizim setimiz vardır.

| Klasör | İçerik | Kod |
|---|---|---|
| `assets/art/` | Renkli çizimler: aşamalar, ruh hâli fincanları, günlük duyguları, boş ekranlar, madalyalar (SVG) | `AppArt`, `ArtIcon` |
| `assets/avatars/` | Grup avatarları: 30 hayvan ve 11 süs (`charm_*`, SVG) | `AvatarArt`, `MemberAvatar` |
| `assets/icons/` | Tek renkli çizgi ikonlar: alt menü, form, istatistik (SVG) | `AppGlyph`, `GlyphIcon` |
| `assets/scenes/` | Karşılama, giriş ve kayıt sahneleri (WebP, saydam zemin) | `AppScene`, `SceneImage` |

Çizimler Google Gemini ile, uygulamanın paletine göre üretildi. Alev, grup, kapalı
göz, ruh hâli, "Huzurlu" ikonları ile kirpi, ahtapot, yunus ve kruvasan sonradan elle düzenlendi; sahnelerin zemini saydamlaştırıldı.

Avatar seçimleri Firestore'da liste sırasıyla saklanır; `avatarAnimals` ve `avatarCharms`
listelerine yeni çizim yalnızca sona eklenir.

Yeni çizim eklerken: 48x48 tuval, 2 birim `#4A3426` kontur, yuvarlak uçlar, düz dolgu
(`#FBF8F2`, `#D9C3A5`, `#7B5B45`, `#8FA58B`, `#C97B5A`). Çizgi ikonlar 24x24 ve 1,7 birim kontur.
