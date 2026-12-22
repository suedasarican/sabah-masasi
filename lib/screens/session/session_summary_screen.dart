import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../models/journal_entry.dart';
import '../../models/session.dart';
import '../../state/routine_provider.dart';
import '../../widgets/coffee_cup.dart';
import '../../widgets/common.dart';

/// Seans sonu özeti. Kullanıcıyı uygulamada tutmak yerine telefonu
/// bırakmaya davet eder.
class SessionSummaryScreen extends StatelessWidget {
  const SessionSummaryScreen({super.key, required this.record});

  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<RoutineProvider>().stats;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 12),
            const Center(child: CoffeeCup(fill: 1, size: 150)),
            const SizedBox(height: 12),
            Text(
              'Afiyet olsun!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              stats.currentStreak > 1
                  ? '${stats.currentStreak} gündür sabahları kendine ayırıyorsun. 🔥'
                  : 'Zihnin uyandı. Yarın sabah görüşmek üzere.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            StatGrid(
              children: [
                StatTile(
                  icon: Icons.timer_outlined,
                  value: formatDuration(record.activeSeconds),
                  label: 'Seans süresi',
                ),
                StatTile(
                  icon: Icons.extension_outlined,
                  value: '${record.puzzlesSolved}',
                  label: record.sudokuSolved
                      ? 'Bulmaca · Sudoku ${formatClock(record.sudokuSeconds)}'
                      : 'Çözülen bulmaca',
                ),
                StatTile(
                  icon: Icons.grid_3x3,
                  value: record.sudokuSolved
                      ? formatClock(record.sudokuSeconds)
                      : '—',
                  label: record.sudokuSolved
                      ? 'Sudoku süresi'
                      : 'Sudoku yarım kaldı',
                ),
                StatTile(
                  icon: Icons.search,
                  value: '${record.wordsFound}/${record.wordsTotal}',
                  label: 'Bulunan kelime',
                ),
                StatTile(
                  icon: Icons.menu_book_outlined,
                  value: '${record.pagesRead}',
                  label: 'Okunan sayfa',
                ),
                StatTile(
                  icon: Icons.edit_note,
                  value: '${record.journalWords}',
                  label: 'Yazılan kelime',
                ),
                StatTile(
                  icon: Icons.mood,
                  value: record.moodScore == null
                      ? '—'
                      : Mood.fromScore(record.moodScore!).emoji,
                  label: 'Ruh hâli',
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionCard(
              color: AppColors.sageLight,
              child: Text(
                '🌿 Şimdi telefonu bırakma zamanı. Günün 3 işini "Bugün" '
                'ekranında işaretleyebilirsin; ama önce kahveni bitir.',
                style: TextStyle(height: 1.4),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('summary-done'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Masadan kalk'),
            ),
          ],
        ),
      ),
    );
  }
}
