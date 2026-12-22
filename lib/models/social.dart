/// Sosyal alanın modelleri: arkadaş grupları, günün skor tablosu, kitap
/// kulübü ve sohbet. Firestore belgelerine ve belgelerden dönüştürülürler.
library;

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../core/date_utils.dart';
import 'session.dart';

/// Gruptaki ortak kitap.
class ClubBook {
  const ClubBook({required this.title, this.author = '', this.pageCount = 0});

  final String title;
  final String author;
  final int pageCount;

  Map<String, dynamic> toMap() => {
    'title': title,
    'author': author,
    'pageCount': pageCount,
  };

  static ClubBook? fromMap(Object? raw) {
    if (raw is! Map) return null;
    return ClubBook(
      title: raw['title'] as String? ?? '',
      author: raw['author'] as String? ?? '',
      pageCount: (raw['pageCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class Group {
  const Group({
    required this.id,
    required this.name,
    required this.code,
    required this.ownerId,
    required this.members,
    this.avatars = const {},
    this.gameRound = 1,
    this.book,
  });

  final String id;
  final String name;

  /// Arkadaşların katılmak için yazdığı 6 haneli davet kodu.
  final String code;
  final String ownerId;

  /// uid → görünen ad, katılma sırasıyla.
  final Map<String, String> members;

  /// uid → seçilen avatarın kodu. Seçmeyenler burada yer almaz.
  final Map<String, String> avatars;

  /// Ortak bulmacanın kaçıncı turu oynanıyor.
  final int gameRound;
  final ClubBook? book;

  factory Group.fromMap(String id, Map<String, dynamic> m) => Group(
    id: id,
    name: m['name'] as String? ?? '',
    code: m['code'] as String? ?? '',
    ownerId: m['ownerId'] as String? ?? '',
    members: _inJoinOrder(m['members'], m['memberIds']),
    avatars: {
      for (final e in (m['avatars'] as Map? ?? const {}).entries)
        if (e.value is String) e.key as String: e.value as String,
    },
    gameRound: (m['gameRound'] as num?)?.toInt() ?? 1,
    book: ClubBook.fromMap(m['book']),
  );

  /// Firestore haritaları sıra korumaz; sırayı `memberIds` listesi verir.
  static Map<String, String> _inJoinOrder(Object? members, Object? ids) {
    final names = Map<String, String>.from(members as Map? ?? const {});
    return {
      for (final id in ids as List? ?? const [])
        if (names.containsKey(id)) id as String: names[id]!,
      ...names,
    };
  }
}

/// Bir üyenin o günkü sabah sonucu.
class DailyScore {
  const DailyScore({
    required this.uid,
    required this.name,
    required this.day,
    required this.puzzles,
    required this.sudokuSeconds,
    required this.minutes,
    this.onPaper = false,
  });

  final String uid;
  final String name;

  /// yyyy-MM-dd
  final String day;

  /// Çözülen bulmaca sayısı (Sudoku, çengel, masa düzeni).
  final int puzzles;

  /// Sudoku çözüldüyse süresi, çözülmediyse 0.
  final int sudokuSeconds;
  final int minutes;
  final bool onPaper;

  /// Bir günün tüm seanslarından tek skor: en iyi bulmaca sayısı, en hızlı
  /// Sudoku ve toplam süre. Aynı gün ikinci tur yapılınca ilk turun daha iyi
  /// sonucu kaybolmaz.
  static DailyScore fromSessions({
    required String uid,
    required String name,
    required String day,
    required Iterable<SessionRecord> sessions,
  }) {
    final today = sessions.where((s) => dayKey(s.startedAt) == day).toList();
    final sudokuTimes = [
      for (final s in today)
        if (s.sudokuSolved && s.sudokuSeconds > 0) s.sudokuSeconds,
    ];
    return DailyScore(
      uid: uid,
      name: name,
      day: day,
      puzzles: today.fold(
        0,
        (m, s) => s.puzzlesSolved > m ? s.puzzlesSolved : m,
      ),
      sudokuSeconds: sudokuTimes.isEmpty
          ? 0
          : sudokuTimes.reduce((a, b) => a < b ? a : b),
      minutes: today.fold(0, (sum, s) => sum + s.activeMinutes),
      onPaper: today.isNotEmpty && today.every((s) => s.onPaper),
    );
  }

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'name': name,
    'day': day,
    'puzzles': puzzles,
    'sudokuSeconds': sudokuSeconds,
    'minutes': minutes,
    'onPaper': onPaper,
  };

  factory DailyScore.fromMap(Map<String, dynamic> m) => DailyScore(
    uid: m['uid'] as String? ?? '',
    name: m['name'] as String? ?? '',
    day: m['day'] as String? ?? '',
    puzzles: (m['puzzles'] as num?)?.toInt() ?? 0,
    sudokuSeconds: (m['sudokuSeconds'] as num?)?.toInt() ?? 0,
    minutes: (m['minutes'] as num?)?.toInt() ?? 0,
    onPaper: m['onPaper'] as bool? ?? false,
  );

  /// Sıralama: çok bulmaca önce; eşitse hızlı Sudoku önce (çözülmemiş sona).
  static int compare(DailyScore a, DailyScore b) {
    final byPuzzles = b.puzzles.compareTo(a.puzzles);
    if (byPuzzles != 0) return byPuzzles;
    int t(DailyScore s) => s.sudokuSeconds == 0 ? 1 << 30 : s.sudokuSeconds;
    final byTime = t(a).compareTo(t(b));
    return byTime != 0 ? byTime : a.name.compareTo(b.name);
  }
}

/// Kitap kulübünde bir üyenin kaldığı sayfa.
class ClubProgress {
  const ClubProgress({
    required this.uid,
    required this.name,
    required this.page,
  });

  final String uid;
  final String name;
  final int page;

  factory ClubProgress.fromMap(String uid, Map<String, dynamic> m) =>
      ClubProgress(
        uid: uid,
        name: m['name'] as String? ?? '',
        page: (m['page'] as num?)?.toInt() ?? 0,
      );
}

/// Kitap kulübü notu. [page] spoiler uyarısı için: o sayfaya gelmemiş
/// üyelere not gizli gösterilir.
class ClubNote {
  const ClubNote({
    required this.id,
    required this.uid,
    required this.name,
    required this.text,
    required this.page,
    required this.createdAt,
  });

  final String id;
  final String uid;
  final String name;
  final String text;
  final int page;
  final DateTime createdAt;

  factory ClubNote.fromMap(String id, Map<String, dynamic> m) => ClubNote(
    id: id,
    uid: m['uid'] as String? ?? '',
    name: m['name'] as String? ?? '',
    text: m['text'] as String? ?? '',
    page: (m['page'] as num?)?.toInt() ?? 0,
    createdAt:
        DateTime.tryParse(m['createdAt'] as String? ?? '') ?? DateTime(2000),
  );
}

/// Grup sohbetindeki bir mesaj.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.uid,
    required this.name,
    required this.text,
    required this.sentAt,
  });

  static const maxLength = 500;

  final String id;
  final String uid;
  final String name;
  final String text;

  /// Sunucu saati. Mesaj henüz sunucuya ulaşmadıysa null.
  final DateTime? sentAt;

  factory ChatMessage.fromMap(String id, Map<String, dynamic> m) => ChatMessage(
    id: id,
    uid: m['uid'] as String? ?? '',
    name: m['name'] as String? ?? '',
    text: m['text'] as String? ?? '',
    sentAt: (m['createdAt'] as Timestamp?)?.toDate(),
  );
}
