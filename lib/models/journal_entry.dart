/// Ruh hâli seçenekleri (Soğuma aşamasında seçilir).
enum Mood {
  low(1, '😔', 'Yorgun'),
  meh(2, '😐', 'Durgun'),
  ok(3, '🙂', 'İdare eder'),
  good(4, '😊', 'İyi'),
  great(5, '🤩', 'Harika');

  const Mood(this.score, this.emoji, this.label);
  final int score;
  final String emoji;
  final String label;

  static Mood fromScore(int score) =>
      Mood.values.firstWhere((m) => m.score == score, orElse: () => Mood.ok);
}

/// Günlük sayfasına iliştirilen duygular. [score], ortalama ruh hâli
/// istatistiğinde [Mood] ile aynı 1-5 ölçeğini kullanır.
enum Feeling {
  happy(5, '😊', 'Mutlu'),
  thoughtful(3, '💭', 'Düşünceli'),
  peaceful(4, '🌿', 'Huzurlu'),
  calm(4, '☕', 'Sakin'),
  sad(1, '😢', 'Hüzünlü'),
  tired(2, '😴', 'Yorgun'),
  hopeful(4, '🌱', 'Umutlu'),
  excited(5, '✨', 'Heyecanlı'),
  melancholic(2, '🌧️', 'Melankolik'),
  anxious(2, '😟', 'Kaygılı');

  const Feeling(this.score, this.emoji, this.label);
  final int score;
  final String emoji;
  final String label;

  /// Ana ekrandaki "Bugün nasıl hissediyorsun?" kartında görünenler.
  static const main = [happy, thoughtful, peaceful, calm, sad, tired];

  /// Bir sayfaya en fazla bu kadar duygu eklenir.
  static const maxPerEntry = 3;
}

/// Serbest yazım günlüğünden bir sayfa.
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.createdAt,
    required this.text,
    this.title = '',
    this.mood,
    this.feelings = const [],
    this.tags = const [],
    this.photos = const [],
    this.favorite = false,
    this.fromSession = false,
    this.prompt,
  });

  final String id;
  final DateTime createdAt;
  final String title;
  final String text;

  /// Seansta seçilen ruh hâli; seçilmediyse null.
  final Mood? mood;
  final List<Feeling> feelings;

  /// "#" işareti olmadan etiketler.
  final List<String> tags;

  /// Fotoğraf deposundaki dosya adları.
  final List<String> photos;
  final bool favorite;

  /// Sabah seansının Soğuma aşamasında mı yazıldı?
  final bool fromSession;
  final String? prompt;

  String get sourceLabel => fromSession ? 'Sabah seansı' : 'Kendi notum';

  int get wordCount =>
      text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;

  bool get isBlank =>
      title.trim().isEmpty && text.trim().isEmpty && photos.isEmpty;

  /// Gösterilecek duygular: seçilen duygular, yoksa seanstaki ruh hâli.
  List<({String emoji, String label})> get moodLabels => [
    for (final f in feelings) (emoji: f.emoji, label: f.label),
    if (feelings.isEmpty && mood != null)
      (emoji: mood!.emoji, label: mood!.label),
  ];

  /// 1-5 arası ruh hâli puanı; hiçbir şey seçilmediyse null.
  double? get moodScore => feelings.isEmpty
      ? mood?.score.toDouble()
      : feelings.fold(0, (s, f) => s + f.score) / feelings.length;

  JournalEntry copyWith({String? id, List<String>? photos, bool? favorite}) =>
      JournalEntry(
        id: id ?? this.id,
        createdAt: createdAt,
        title: title,
        text: text,
        mood: mood,
        feelings: feelings,
        tags: tags,
        photos: photos ?? this.photos,
        favorite: favorite ?? this.favorite,
        fromSession: fromSession,
        prompt: prompt,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'title': title,
    'text': text,
    'mood': mood?.score,
    'feelings': [for (final f in feelings) f.name],
    'tags': tags,
    'photos': photos,
    'favorite': favorite,
    'fromSession': fromSession,
    'prompt': prompt,
  };

  /// Eski sürümün kayıtlarında yalnızca metin, ruh hâli ve ipucu vardır.
  factory JournalEntry.fromJson(Map<String, dynamic> json) => JournalEntry(
    id: json['id'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    title: json['title'] as String? ?? '',
    text: json['text'] as String,
    mood: json['mood'] == null
        ? null
        : Mood.fromScore((json['mood'] as num).toInt()),
    feelings: [
      for (final name in json['feelings'] as List? ?? const [])
        ...Feeling.values.where((f) => f.name == name),
    ],
    tags: (json['tags'] as List? ?? const []).cast<String>().toList(),
    photos: (json['photos'] as List? ?? const []).cast<String>().toList(),
    favorite: json['favorite'] as bool? ?? false,
    // Eski sürümde yalnızca seansta yazılan sayfaların ipucu vardı.
    fromSession: json['fromSession'] as bool? ?? json['prompt'] != null,
    prompt: json['prompt'] as String?,
  );
}
