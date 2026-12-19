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

/// Serbest yazım günlüğünden bir sayfa.
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.createdAt,
    required this.text,
    required this.mood,
    this.prompt,
  });

  final String id;
  final DateTime createdAt;
  final String text;
  final Mood mood;
  final String? prompt;

  int get wordCount =>
      text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'text': text,
        'mood': mood.score,
        'prompt': prompt,
      };

  factory JournalEntry.fromJson(Map<String, dynamic> json) => JournalEntry(
        id: json['id'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        text: json['text'] as String,
        mood: Mood.fromScore((json['mood'] as num).toInt()),
        prompt: json['prompt'] as String?,
      );
}
