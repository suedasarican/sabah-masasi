import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/book.dart';
import '../../models/journal_entry.dart';
import '../../state/auth_provider.dart';
import '../../state/library_provider.dart';
import '../../state/routine_provider.dart';
import '../../widgets/common.dart';

/// Profil ve istatistikler.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final stats = context.watch<RoutineProvider>().stats;
    final finishedBooks = context.watch<LibraryProvider>().byStatus(BookStatus.finished).length;
    final mood = stats.averageMood;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SectionCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.latte,
                  child: Text(
                    user == null || user.name.isEmpty ? '?' : user.name.characters.first.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: AppFonts.serif,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.espresso,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.name ?? '', style: Theme.of(context).textTheme.titleLarge),
                      Text(user?.email ?? '', style: const TextStyle(color: AppColors.muted)),
                      if (user != null)
                        Text(
                          '${DateFormat('MMMM y', 'tr_TR').format(user.createdAt)} tarihinden beri',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Son 7 gün',
            child: _WeekChart(days: stats.lastSevenDays()),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Toplam',
            child: StatGrid(
              children: [
                StatTile(icon: Icons.local_cafe_outlined, value: '${stats.totalSessions}', label: 'Sabah seansı'),
                StatTile(icon: Icons.timer_outlined, value: '${stats.totalMinutes} dk', label: 'Toplam süre'),
                StatTile(icon: Icons.local_fire_department_outlined, value: '${stats.currentStreak}', label: 'Güncel seri'),
                StatTile(icon: Icons.emoji_events_outlined, value: '${stats.bestStreak}', label: 'En uzun seri'),
                StatTile(icon: Icons.grid_3x3, value: '${stats.sudokusSolved}', label: 'Çözülen Sudoku'),
                StatTile(icon: Icons.search, value: '${stats.wordsFound}', label: 'Bulunan kelime'),
                StatTile(icon: Icons.menu_book_outlined, value: '${stats.pagesRead}', label: 'Okunan sayfa'),
                StatTile(icon: Icons.bookmark_added_outlined, value: '$finishedBooks', label: 'Bitirilen kitap'),
                StatTile(icon: Icons.edit_note, value: '${stats.journalWords}', label: 'Yazılan kelime'),
                StatTile(
                  icon: Icons.mood,
                  value: mood == null ? '—' : Mood.fromScore(mood.round()).emoji,
                  label: 'Ortalama ruh hâli',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            key: const Key('sign-out'),
            onPressed: () => context.read<AuthProvider>().signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Çıkış yap'),
          ),
          const SizedBox(height: 12),
          const Text(
            'Sabah Masası v1.0 · Verilerin bu cihazda saklanır.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Basit çubuk grafik: son 7 günün seans dakikaları.
class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.days});

  final List<({DateTime day, int sessions, int minutes})> days;

  @override
  Widget build(BuildContext context) {
    final max = days.fold(0, (m, d) => d.minutes > m ? d.minutes : m);
    return SizedBox(
      height: 140,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final d in days)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      d.minutes == 0 ? '' : '${d.minutes}',
                      style: const TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      height: d.sessions == 0 ? 4 : 10 + 84 * (max == 0 ? 0 : d.minutes / max),
                      decoration: BoxDecoration(
                        color: d.sessions > 0 ? AppColors.coffee : AppColors.foam,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('E', 'tr_TR').format(d.day),
                      style: const TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
