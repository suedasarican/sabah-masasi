import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../games/sudoku/sudoku.dart';
import '../../games/word_search/word_search.dart';
import '../../models/session.dart';
import '../../state/routine_provider.dart';
import '../../state/session_controller.dart';
import 'session_summary_screen.dart';
import 'stages/cooldown_stage.dart';
import 'stages/focus_stage.dart';
import 'stages/peak_stage.dart';
import 'stages/warmup_stage.dart';

/// Aşama widget'larının, bir sonraki aşamaya geçmeden önce verilerini
/// kaydedebilmesi için kullanılan kanca.
class StageHooks {
  Future<void> Function()? onLeave;
}

/// Sabah seansı: dört aşama, sakin ve dikkat dağıtmayan tam ekran akış.
class SessionScreen extends StatefulWidget {
  const SessionScreen({
    super.key,
    required this.length,
    this.autoStartTimer = true,
  });

  final SessionLength length;

  /// Testlerde gerçek zamanlayıcıyı kapatmak için.
  final bool autoStartTimer;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late final SessionController _controller;
  late final SudokuPuzzle _sudoku;
  late final WordSearchPuzzle _wordSearch;
  late final String _themeName;
  final _hooks = StageHooks();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = SessionController(
      length: widget.length,
      autoStartTimer: widget.autoStartTimer,
    );
    final routine = context.read<RoutineProvider>();
    final today = dateOnly(routine.now);
    final seed = daySeed(today);

    // Aynı gün, aynı uzunlukta herkes aynı bulmacayı alır (günün menüsü).
    final difficulty = switch (widget.length) {
      SessionLength.short => SudokuDifficulty.easy,
      SessionLength.medium => SudokuDifficulty.medium,
      SessionLength.long => SudokuDifficulty.hard,
    };
    _sudoku = SudokuGenerator(Random(seed + difficulty.index))
        .generate(difficulty);

    final theme = routine.todayContent.wordTheme;
    _themeName = theme.key;
    final wordCount = switch (widget.length) {
      SessionLength.short => 6,
      SessionLength.medium => 8,
      SessionLength.long => 10,
    };
    final words = (List.of(
      theme.value,
    )..shuffle(Random(seed))).take(wordCount).toList();
    _wordSearch = WordSearchGenerator(Random(seed)).generate(
      words,
      size: widget.length == SessionLength.short ? 9 : 10,
      allowBackwards: widget.length == SessionLength.long,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Açık aşamanın verisini (plan, kitap ilerlemesi, günlük) kaydeder.
  Future<void> _saveCurrentStage() async {
    final save = _hooks.onLeave;
    _hooks.onLeave = null;
    await save?.call();
  }

  Future<void> _next() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _saveCurrentStage();
      if (_controller.isLastStage) {
        await _finish();
      } else {
        _controller.nextStage();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _finish() async {
    final record = _controller.buildRecord();
    await context.read<RoutineProvider>().recordSession(record);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => SessionSummaryScreen(record: record)),
    );
  }

  Future<bool> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seanstan çıkılsın mı?'),
        content: const Text(
          'Bu seans seriye ve istatistiklere sayılmaz. '
          'Yazdıkların, günün planı ve okuduğun sayfa kaydedilir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Devam et'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Çık'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          if (!await _confirmExit() || !context.mounted) return;
          await _saveCurrentStage();
          if (context.mounted) Navigator.of(context).pop();
        },
        child: Scaffold(
          body: SafeArea(
            child: Consumer<SessionController>(
              builder: (context, c, _) => Column(
                children: [
                  _Header(onClose: () => Navigator.maybePop(context)),
                  Expanded(
                    child: SingleChildScrollView(
                      key: ValueKey(c.stage),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: switch (c.stage) {
                        SessionStage.warmup => WarmupStage(puzzle: _sudoku),
                        SessionStage.focus => FocusStage(hooks: _hooks),
                        SessionStage.peak => PeakStage(
                          hooks: _hooks,
                          puzzle: _wordSearch,
                          themeName: _themeName,
                        ),
                        SessionStage.cooldown => CooldownStage(hooks: _hooks),
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('session-next'),
                        onPressed: _saving ? null : _next,
                        child: Text(
                          c.isLastStage
                              ? 'Seansı bitir'
                              : 'Sonraki: ${SessionStage.values[c.stageIndex + 1].title}',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SessionController>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Seanstan çık',
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
              Expanded(
                child: Text(
                  '${c.stage.emoji}  ${c.stage.title}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              _TimerChip(controller: c),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final s in SessionStage.values)
                  Expanded(
                    child: Container(
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: s.index < c.stageIndex
                            ? AppColors.sageDark
                            : AppColors.foam,
                      ),
                      child: s.index == c.stageIndex
                          ? FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: c.stageProgress,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.coffee,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              c.stage.subtitle,
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  const _TimerChip({required this.controller});

  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final up = controller.timeUp;
    return Tooltip(
      message: controller.paused ? 'Devam et' : 'Duraklat',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: controller.togglePause,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: up ? AppColors.sageLight : AppColors.foam,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                controller.paused ? Icons.play_arrow : Icons.timer_outlined,
                size: 16,
                color: AppColors.espresso,
              ),
              const SizedBox(width: 6),
              Text(
                up ? 'Süre doldu' : formatClock(controller.secondsLeft),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
