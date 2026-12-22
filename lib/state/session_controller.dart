import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/session.dart';

/// Devam eden bir sabah seansını yönetir: aşama sırası, aşama zamanlayıcısı
/// ve aşamalarda toplanan sonuçlar.
///
/// Zamanlayıcı yumuşaktır: süre bitince kullanıcı zorla bir sonraki aşamaya
/// atılmaz, yalnızca "süre doldu" bilgisi gösterilir.
class SessionController extends ChangeNotifier {
  SessionController({
    required this.length,
    DateTime Function()? clock,
    bool autoStartTimer = true,
  }) : _clock = clock ?? DateTime.now,
       _autoStart = autoStartTimer {
    startedAt = _clock();
    _resetStageTimer();
  }

  final SessionLength length;
  final DateTime Function() _clock;
  final bool _autoStart;
  late final DateTime startedAt;

  Timer? _timer;
  int _stageIndex = 0;
  int _secondsLeft = 0;
  bool _paused = false;

  // Aşamalarda toplanan sonuçlar.
  bool sudokuSolved = false;
  int sudokuSeconds = 0;
  bool crosswordSolved = false;
  bool seatingSolved = false;
  int wordsFound = 0;
  int wordsTotal = 0;
  int pagesRead = 0;
  int journalWords = 0;
  int? moodScore;

  SessionStage get stage => SessionStage.values[_stageIndex];
  int get stageIndex => _stageIndex;
  bool get isLastStage => _stageIndex == SessionStage.values.length - 1;
  int get secondsLeft => _secondsLeft;
  int get stageTotalSeconds => length.secondsFor(stage);
  bool get timeUp => _secondsLeft <= 0;
  bool get paused => _paused;

  /// Aşamanın ne kadarının geçtiği (0-1).
  double get stageProgress {
    final total = stageTotalSeconds;
    if (total == 0) return 1;
    return (1 - _secondsLeft / total).clamp(0.0, 1.0);
  }

  void togglePause() {
    _paused = !_paused;
    notifyListeners();
  }

  void nextStage() {
    if (isLastStage) return;
    _stageIndex++;
    _resetStageTimer();
    notifyListeners();
  }

  /// Zamanlayıcının bir saniye ilerlemesi. Testlerde elle çağrılabilir.
  @visibleForTesting
  void tick() {
    if (_paused || _secondsLeft <= 0) return;
    _secondsLeft--;
    notifyListeners();
  }

  SessionRecord buildRecord() => SessionRecord(
    id: const Uuid().v4(),
    startedAt: startedAt,
    finishedAt: _clock(),
    length: length,
    sudokuSolved: sudokuSolved,
    sudokuSeconds: sudokuSeconds,
    wordsFound: wordsFound,
    wordsTotal: wordsTotal,
    pagesRead: pagesRead,
    journalWords: journalWords,
    moodScore: moodScore,
    crosswordSolved: crosswordSolved,
    seatingSolved: seatingSolved,
  );

  void _resetStageTimer() {
    _secondsLeft = length.secondsFor(stage);
    _paused = false;
    _timer?.cancel();
    if (_autoStart) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
