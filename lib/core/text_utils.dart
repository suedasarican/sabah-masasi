/// Büyük/küçük harf farkını Türkçe I/İ/ı/i dahil yok sayar; arama ve
/// karşılaştırma içindir, ekranda gösterilmez.
String foldTurkish(String s) =>
    s.replaceAll(RegExp('[İIı]'), 'i').toLowerCase().replaceAll('\u0307', '');

/// Türkçe kurallarla küçük harf: "IŞIK" → "ışık", "İYİ" → "iyi".
String lowerTurkish(String s) =>
    s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
