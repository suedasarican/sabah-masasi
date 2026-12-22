import 'package:flutter/foundation.dart';

import '../content/daily_content.dart';
import '../core/date_utils.dart';
import '../data/stats.dart';
import '../data/user_data_repository.dart';
import '../models/daily_plan.dart';
import '../models/session.dart';

/// Günlük rutin durumu: bugünün planı (günün sorusu + 3 iş) ve
/// tamamlanan seansların geçmişi.
class RoutineProvider extends ChangeNotifier {
  RoutineProvider(
    this._repository, {
    DateTime Function()? clock,
    this.onRecorded,
  }) : _clock = clock ?? DateTime.now;

  /// Seans kaydedildikten sonra, tüm seans geçmişiyle çağrılır (ör. gruplara
  /// günün skorunu göndermek için).
  final Future<void> Function(
    SessionRecord record,
    List<SessionRecord> sessions,
  )?
  onRecorded;

  final UserDataRepository _repository;
  final DateTime Function() _clock;

  List<SessionRecord> _sessions = [];
  DailyPlan? _todayPlan;
  String? _loadedDay;
  bool _loaded = false;

  bool get loaded => _loaded;
  DateTime get now => _clock();
  List<SessionRecord> get sessions => List.unmodifiable(_sessions);
  SessionStats get stats => SessionStats(_sessions, today: now);
  DailyContent get todayContent => DailyContent(dateOnly(now));

  /// Bugünün planı; henüz kaydedilmediyse günün sorusuyla boş bir plan.
  /// Uygulama gece yarısını geçerek açık kalırsa dünün planı gösterilmez.
  DailyPlan get todayPlan {
    final today = dayKey(now);
    final plan = _todayPlan;
    if (plan != null && plan.day == today) return plan;
    return DailyPlan(day: today, question: todayContent.question);
  }

  Future<void> load() async {
    _sessions = await _repository.loadSessions();
    _loadedDay = dayKey(now);
    _todayPlan = await _repository.loadPlan(_loadedDay!);
    _loaded = true;
    notifyListeners();
  }

  /// Uygulama ön plana döndüğünde çağrılır: gün değiştiyse yeni günün
  /// planını yükler ve ekranları (selamlama, seri, menü) yeniler.
  Future<void> refreshIfNewDay() async {
    final today = dayKey(now);
    if (!_loaded || _loadedDay == today) return;
    _loadedDay = today;
    _todayPlan = await _repository.loadPlan(today);
    notifyListeners();
  }

  Future<void> savePlan({
    required String answer,
    required List<String> taskTitles,
  }) async {
    final existing = todayPlan.tasks;
    final tasks = <PlanTask>[];
    for (final title
        in taskTitles.map((t) => t.trim()).where((t) => t.isNotEmpty)) {
      // Önceden işaretlenmiş işler işaretli kalsın.
      final old = existing.where((t) => t.title == title);
      tasks.add(old.isEmpty ? PlanTask(title: title) : old.first);
      if (tasks.length == DailyPlan.maxTasks) break;
    }
    _todayPlan = todayPlan.copyWith(answer: answer.trim(), tasks: tasks);
    notifyListeners();
    await _repository.savePlan(_todayPlan!);
  }

  Future<void> toggleTask(int index) async {
    final plan = todayPlan;
    if (index < 0 || index >= plan.tasks.length) return;
    final tasks = [...plan.tasks];
    tasks[index] = tasks[index].copyWith(done: !tasks[index].done);
    _todayPlan = plan.copyWith(tasks: tasks);
    notifyListeners();
    await _repository.savePlan(_todayPlan!);
  }

  Future<void> recordSession(SessionRecord record) async {
    _sessions = [..._sessions, record];
    notifyListeners();
    await _repository.saveSessions(_sessions);
    await onRecorded?.call(record, sessions);
  }
}
