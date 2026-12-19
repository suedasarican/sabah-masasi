/// "Günün 3 işi" listesindeki bir madde.
class PlanTask {
  const PlanTask({required this.title, this.done = false});

  final String title;
  final bool done;

  PlanTask copyWith({String? title, bool? done}) =>
      PlanTask(title: title ?? this.title, done: done ?? this.done);

  Map<String, dynamic> toJson() => {'title': title, 'done': done};

  factory PlanTask.fromJson(Map<String, dynamic> json) => PlanTask(
        title: json['title'] as String,
        done: json['done'] as bool? ?? false,
      );
}

/// Odaklanma aşamasında oluşturulan günlük plan: günün sorusu, cevabı
/// ve en fazla üç önemli iş.
class DailyPlan {
  const DailyPlan({
    required this.day,
    required this.question,
    this.answer = '',
    this.tasks = const [],
  });

  static const maxTasks = 3;

  /// "yyyy-MM-dd" biçiminde gün anahtarı.
  final String day;
  final String question;
  final String answer;
  final List<PlanTask> tasks;

  int get doneCount => tasks.where((t) => t.done).length;

  DailyPlan copyWith({String? answer, List<PlanTask>? tasks}) => DailyPlan(
        day: day,
        question: question,
        answer: answer ?? this.answer,
        tasks: tasks ?? this.tasks,
      );

  Map<String, dynamic> toJson() => {
        'day': day,
        'question': question,
        'answer': answer,
        'tasks': tasks.map((t) => t.toJson()).toList(),
      };

  factory DailyPlan.fromJson(Map<String, dynamic> json) => DailyPlan(
        day: json['day'] as String,
        question: json['question'] as String,
        answer: json['answer'] as String? ?? '',
        tasks: (json['tasks'] as List? ?? const [])
            .map((e) => PlanTask.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}
