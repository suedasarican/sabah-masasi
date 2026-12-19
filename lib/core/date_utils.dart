/// Tarih yardımcıları. Günlük kayıtlar "yyyy-MM-dd" anahtarıyla saklanır,
/// böylece saat dilimi ve saat bilgisi gün karşılaştırmalarını bozmaz.
String dayKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime dateFromKey(String key) {
  final parts = key.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// Günün saatine göre selamlama.
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 12) return 'Günaydın';
  if (h >= 12 && h < 18) return 'İyi günler';
  if (h >= 18 && h < 23) return 'İyi akşamlar';
  return 'İyi geceler';
}

/// Tarihten tekrarlanabilir bir tohum (seed) üretir. Aynı gün aynı bulmaca
/// ve aynı soru gelir; ileride grup üyeleri de aynı menüyü görür.
int daySeed(DateTime date) => date.year * 10000 + date.month * 100 + date.day;

/// Saniyeyi "mm:ss" biçimine çevirir.
String formatClock(int totalSeconds) {
  final s = totalSeconds.abs();
  final m = (s ~/ 60).toString().padLeft(2, '0');
  final r = (s % 60).toString().padLeft(2, '0');
  return '${totalSeconds < 0 ? '-' : ''}$m:$r';
}

/// Süreyi okunur biçimde yazar: "<1 dk", "12 dk", "1 sa 5 dk".
/// Kısa da olsa yapılmış bir seans "0 dk" görünmesin diye saniyeye bakılır.
String formatDuration(int totalSeconds) {
  if (totalSeconds <= 0) return '0 dk';
  if (totalSeconds < 60) return '<1 dk';
  final minutes = (totalSeconds / 60).round();
  if (minutes < 60) return '$minutes dk';
  final h = minutes ~/ 60, m = minutes % 60;
  return m == 0 ? '$h sa' : '$h sa $m dk';
}
