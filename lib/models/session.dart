/// Sabah seansının dört aşaması.
enum SessionStage {
  warmup('Isınma', 'Zihni uyandıran küçük bir bulmaca', '☕'),
  focus('Odaklanma', 'Günün sorusu ve günün 3 işi', '🎯'),
  peak('Zirve', 'Kelime avı ve okuma bloğu', '🔥'),
  cooldown('Soğuma', 'Serbest yazım ve ruh hâli', '🌿');

  const SessionStage(this.title, this.subtitle, this.emoji);
  final String title;
  final String subtitle;
  final String emoji;
}

/// Seans uzunluğu seçenekleri ve aşamalara ayrılan dakikalar.
enum SessionLength {
  short(15, 'Espresso', {
    SessionStage.warmup: 4,
    SessionStage.focus: 3,
    SessionStage.peak: 5,
    SessionStage.cooldown: 3,
  }),
  medium(30, 'Filtre kahve', {
    SessionStage.warmup: 8,
    SessionStage.focus: 5,
    SessionStage.peak: 12,
    SessionStage.cooldown: 5,
  }),
  long(60, 'Uzun kahvaltı', {
    SessionStage.warmup: 15,
    SessionStage.focus: 10,
    SessionStage.peak: 25,
    SessionStage.cooldown: 10,
  });

  const SessionLength(this.minutes, this.label, this.stageMinutes);
  final int minutes;
  final String label;
  final Map<SessionStage, int> stageMinutes;

  int secondsFor(SessionStage stage) => (stageMinutes[stage] ?? 0) * 60;
}

/// Tamamlanan bir sabah seansının özeti. İstatistikler ve seri (streak)
/// bu kayıtlardan hesaplanır.
class SessionRecord {
  const SessionRecord({
    required this.id,
    required this.startedAt,
    required this.finishedAt,
    required this.length,
    this.sudokuSolved = false,
    this.sudokuSeconds = 0,
    this.wordsFound = 0,
    this.wordsTotal = 0,
    this.pagesRead = 0,
    this.journalWords = 0,
    this.moodScore,
    this.onPaper = false,
    this.crosswordSolved = false,
    this.seatingSolved = false,
  });

  final String id;
  final DateTime startedAt;
  final DateTime finishedAt;
  final SessionLength length;
  final bool sudokuSolved;
  final int sudokuSeconds;
  final int wordsFound;
  final int wordsTotal;
  final int pagesRead;
  final int journalWords;
  final int? moodScore;

  /// "Kâğıda geç" moduyla, ekransız yapılan seans.
  final bool onPaper;

  /// Isınmadaki çengel bulmaca çözüldü mü?
  final bool crosswordSolved;

  /// Isınmadaki "Masa düzeni" bulmacası çözüldü mü?
  final bool seatingSolved;

  /// Isınmada çözülen bulmaca sayısı.
  int get puzzlesSolved =>
      (sudokuSolved ? 1 : 0) +
      (crosswordSolved ? 1 : 0) +
      (seatingSolved ? 1 : 0);

  /// Seansta gerçekten geçen süre (saniye).
  int get activeSeconds => finishedAt.difference(startedAt).inSeconds;

  /// Seansta gerçekten geçen dakika.
  int get activeMinutes => (activeSeconds / 60).round();

  Map<String, dynamic> toJson() => {
    'id': id,
    'startedAt': startedAt.toIso8601String(),
    'finishedAt': finishedAt.toIso8601String(),
    'length': length.name,
    'sudokuSolved': sudokuSolved,
    'sudokuSeconds': sudokuSeconds,
    'wordsFound': wordsFound,
    'wordsTotal': wordsTotal,
    'pagesRead': pagesRead,
    'journalWords': journalWords,
    'moodScore': moodScore,
    'onPaper': onPaper,
    'crosswordSolved': crosswordSolved,
    'seatingSolved': seatingSolved,
  };

  factory SessionRecord.fromJson(Map<String, dynamic> json) => SessionRecord(
    id: json['id'] as String,
    startedAt: DateTime.parse(json['startedAt'] as String),
    finishedAt: DateTime.parse(json['finishedAt'] as String),
    length: SessionLength.values.byName(json['length'] as String),
    sudokuSolved: json['sudokuSolved'] as bool? ?? false,
    sudokuSeconds: (json['sudokuSeconds'] as num?)?.toInt() ?? 0,
    wordsFound: (json['wordsFound'] as num?)?.toInt() ?? 0,
    wordsTotal: (json['wordsTotal'] as num?)?.toInt() ?? 0,
    pagesRead: (json['pagesRead'] as num?)?.toInt() ?? 0,
    journalWords: (json['journalWords'] as num?)?.toInt() ?? 0,
    moodScore: (json['moodScore'] as num?)?.toInt(),
    onPaper: json['onPaper'] as bool? ?? false,
    crosswordSolved: json['crosswordSolved'] as bool? ?? false,
    seatingSolved: json['seatingSolved'] as bool? ?? false,
  );
}
