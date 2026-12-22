import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../data/cups.dart';
import '../../data/morning_map.dart';
import '../../models/book.dart';
import '../../models/session.dart';
import '../../state/auth_provider.dart';
import '../../state/cup_provider.dart';
import '../../state/library_provider.dart';
import '../../state/routine_provider.dart';
import '../../widgets/cup_art.dart';
import '../../widgets/common.dart';
import '../corner/coffee_corner_screen.dart';
import '../paper/paper_screen.dart';
import '../session/session_screen.dart';
import '../../widgets/app_art.dart';

/// "Bugün" ekranı: selamlama, seri, günün menüsü ve günün 3 işi.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final routine = context.watch<RoutineProvider>();
    final user = context.watch<AuthProvider>().user;
    final now = routine.now;

    if (!routine.loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text(
            '${greetingFor(now)}, ${user?.firstName ?? ''}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('d MMMM y, EEEE', 'tr_TR').format(now),
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 20),
          _MenuCard(doneToday: routine.stats.doneToday),
          const SizedBox(height: 16),
          _StreakCard(),
          const SizedBox(height: 16),
          const _TasksCard(),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Günün sorusu',
            child: Text(
              routine.todayPlan.question,
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontStyle: FontStyle.italic,
                fontSize: 17,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.doneToday});

  final bool doneToday;

  @override
  Widget build(BuildContext context) {
    final content = context.read<RoutineProvider>().todayContent;
    return Card(
      color: AppColors.espresso,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              doneToday ? 'Bugünkü kahvaltın tamam' : 'Bugünün menüsü',
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontSize: 22,
                color: AppColors.paper,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            for (final stage in SessionStage.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    _StageBadge(stage),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${stage.title} · ${_stageDetail(stage, content.wordTheme.key)}',
                        style: const TextStyle(
                          color: AppColors.foam,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Text(
              doneToday
                  ? 'İstersen bir tur daha yapabilirsin. Ama telefonu bırakmak da bir seçenek.'
                  : 'Telefonunu sessize al, bir fincan hazırla ve başla.',
              style: const TextStyle(color: AppColors.latte, fontSize: 13),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('start-session'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.latte,
                  foregroundColor: AppColors.espresso,
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(doneToday ? 'Bir tur daha' : 'Seansı başlat'),
                onPressed: () => _chooseLength(context),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton.icon(
                key: const Key('go-paper'),
                style: TextButton.styleFrom(foregroundColor: AppColors.latte),
                icon: const GlyphIcon(AppGlyph.paper, size: 18),
                label: const Text('Ekransız mı? Kâğıda geç'),
                onPressed: () => _goPaper(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _stageDetail(SessionStage stage, String theme) =>
      switch (stage) {
        SessionStage.warmup => 'Sudoku, çengel ya da masa düzeni',
        SessionStage.focus => 'Soru + günün 3 işi',
        SessionStage.peak => 'Kelime avı: $theme + okuma',
        SessionStage.cooldown => 'Serbest yazım',
      };

  static Future<SessionLength?> _pickLength(
    BuildContext context, {
    String title = 'Ne kadar vaktin var?',
  }) {
    return showModalBottomSheet<SessionLength>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.paper,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              for (final l in SessionLength.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    key: Key('length-${l.name}'),
                    onPressed: () => Navigator.pop(context, l),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Text(
                            '${l.minutes} dk',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            l.label,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseLength(BuildContext context) async {
    final length = await _pickLength(context);
    if (length == null || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => SessionScreen(length: length),
      ),
    );
  }

  Future<void> _goPaper(BuildContext context) async {
    final length = await _pickLength(
      context,
      title: 'Kâğıtta ne kadar vaktin var?',
    );
    if (length == null || !context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => PaperScreen(length: length)));
  }
}

/// Koyu kartta çizimlerin espresso konturu kaybolmasın diye kâğıt zemin.
class _StageBadge extends StatelessWidget {
  const _StageBadge(this.stage);

  final SessionStage stage;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(11),
    ),
    child: ArtIcon(stage.art, size: 26),
  );
}

class _StreakCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final routine = context.watch<RoutineProvider>();
    final stats = routine.stats;
    final week = stats.lastSevenDays();
    final activeDays = week.where((d) => d.sessions > 0).length;
    final progress = CupProgress.from(
      routine.sessions,
      finishedBooks: context
          .watch<LibraryProvider>()
          .byStatus(BookStatus.finished)
          .length,
    );
    final cup = context.watch<CupProvider>().effective(progress);
    final todayMood = MorningMap(routine.sessions).of(routine.now)?.mood;
    return Card(
      child: InkWell(
        key: const Key('open-corner'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const CoffeeCornerScreen())),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CupArt(
                    style: cup,
                    size: 86,
                    fill: stats.doneToday ? 1 : 0,
                    coffee: coffeeForMood(todayMood),
                    steam: stats.doneToday,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stats.currentStreak == 0
                              ? 'Seri başlamayı bekliyor'
                              : '${stats.currentStreak} günlük seri',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Bu hafta $activeDays / 7 sabah',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (final d in week)
                              Expanded(
                                child: Column(
                                  children: [
                                    Container(
                                      height: 10,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: d.sessions > 0
                                            ? AppColors.sageDark
                                            : AppColors.foam,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      DateFormat('E', 'tr_TR').format(d.day),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kahve köşesi',
                      style: TextStyle(
                        fontFamily: AppFonts.serif,
                        fontWeight: FontWeight.w600,
                        color: AppColors.espresso,
                      ),
                    ),
                  ),
                  Text(
                    'Haritan ve rafın',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  SizedBox(width: 2),
                  Icon(Icons.chevron_right, size: 18, color: AppColors.muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TasksCard extends StatelessWidget {
  const _TasksCard();

  @override
  Widget build(BuildContext context) {
    final routine = context.watch<RoutineProvider>();
    final plan = routine.todayPlan;
    return SectionCard(
      title: 'Günün 3 işi',
      trailing: plan.tasks.isEmpty
          ? null
          : Text(
              '${plan.doneCount}/${plan.tasks.length}',
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
      child: plan.tasks.isEmpty
          ? Text(
              routine.stats.doneToday
                  ? 'Bugün için iş yazmadın. Bir sonraki turun Odaklanma '
                        'aşamasında yazabilirsin.'
                  : 'Odaklanma aşamasında bugünün en önemli üç işini yazacaksın.',
              style: TextStyle(color: AppColors.muted),
            )
          : Column(
              children: [
                for (var i = 0; i < plan.tasks.length; i++)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: plan.tasks[i].done,
                    onChanged: (_) => routine.toggleTask(i),
                    title: Text(
                      plan.tasks[i].title,
                      style: TextStyle(
                        decoration: plan.tasks[i].done
                            ? TextDecoration.lineThrough
                            : null,
                        color: plan.tasks[i].done
                            ? AppColors.muted
                            : AppColors.ink,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
