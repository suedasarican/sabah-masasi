import '../models/session.dart';
import 'stats.dart';

/// Kahve köşesinin rafındaki fincanlar. Her biri bir sabah alışkanlığıyla
/// kazanılır; kazanılan fincan takvimde ve Bugün ekranında kullanılabilir.
enum CupStyle {
  porcelain('Beyaz porselen', 'Masaya ilk oturduğunda hazır'),
  espresso('Espresso fincanı', 'İlk sabah seansını tamamla'),
  kraft('Kraft bardak', 'Bir sabahı kâğıtta geçir'),
  breakfast('Kahvaltı kupası', 'Bir kez 60 dakikalık seans yap'),
  cini('Çini fincan', '7 günlük seriye ulaş'),
  book('Kitap kupası', 'Bir kitabı bitir'),
  puzzle('Bulmaca fincanı', 'Toplam 25 bulmaca çöz'),
  enamel('Emaye kupa', '30 sabah masaya otur'),
  gilded('Yaldızlı fincan', '30 günlük seriye ulaş');

  const CupStyle(this.title, this.condition);
  final String title;
  final String condition;

  static CupStyle? tryParse(String? name) {
    for (final c in values) {
      if (c.name == name) return c;
    }
    return null;
  }
}

/// Seans kayıtlarından hangi fincanların açıldığını hesaplar (saf mantık).
class CupProgress {
  CupProgress._(this._unlocked);

  factory CupProgress.from(
    List<SessionRecord> sessions, {
    required int finishedBooks,
  }) {
    final stats = SessionStats(sessions);
    final open = <CupStyle>{
      CupStyle.porcelain,
      if (sessions.isNotEmpty) CupStyle.espresso,
      if (sessions.any((s) => s.onPaper)) CupStyle.kraft,
      if (sessions.any((s) => s.length == SessionLength.long))
        CupStyle.breakfast,
      if (stats.bestStreak >= 7) CupStyle.cini,
      if (finishedBooks >= 1) CupStyle.book,
      if (stats.puzzlesSolved >= 25) CupStyle.puzzle,
      if (sessions.length >= 30) CupStyle.enamel,
      if (stats.bestStreak >= 30) CupStyle.gilded,
    };
    return CupProgress._(open);
  }

  final Set<CupStyle> _unlocked;

  bool isUnlocked(CupStyle cup) => _unlocked.contains(cup);

  /// Açılan fincanlar, raf sırasıyla.
  List<CupStyle> get unlocked =>
      CupStyle.values.where(_unlocked.contains).toList();
}
