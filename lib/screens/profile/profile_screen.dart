import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../models/book.dart';
import '../../models/journal_entry.dart';
import '../../data/social_repository.dart';
import '../../data/stats.dart';
import '../../state/auth_provider.dart';
import '../../state/journal_provider.dart';
import '../../state/reminder_provider.dart';
import '../../state/library_provider.dart';
import '../../state/routine_provider.dart';
import '../../widgets/common.dart';
import '../corner/coffee_corner_screen.dart';
import '../../widgets/app_art.dart';

/// Profil ve istatistikler.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final routine = context.watch<RoutineProvider>();
    final stats = SessionStats(
      routine.sessions,
      today: routine.now,
      journal: context.watch<JournalProvider>().entries,
    );
    final finishedBooks = context
        .watch<LibraryProvider>()
        .byStatus(BookStatus.finished)
        .length;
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
                    user == null || user.name.isEmpty
                        ? '?'
                        : user.name.characters.first.toUpperCase(),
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
                      Text(
                        user?.name ?? '',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      if (user != null)
                        Text(
                          '${DateFormat('MMMM y', 'tr_TR').format(user.createdAt)} tarihinden beri',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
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
          Card(
            child: ListTile(
              key: const Key('profile-corner'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 6,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              leading: const GlyphIcon(
                AppGlyph.calendar,
                color: AppColors.coffee,
              ),
              title: const Text(
                'Kahve köşesi',
                style: TextStyle(
                  fontFamily: AppFonts.serif,
                  fontWeight: FontWeight.w600,
                  fontSize: 17,
                ),
              ),
              subtitle: const Text('Sabah haritan ve fincan rafın'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CoffeeCornerScreen()),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Toplam',
            child: StatGrid(
              children: [
                StatTile(
                  glyph: AppGlyph.cup,
                  value: '${stats.totalSessions}',
                  label: 'Sabah seansı',
                ),
                StatTile(
                  glyph: AppGlyph.timer,
                  value: formatDuration(stats.totalSeconds),
                  label: 'Toplam süre',
                ),
                StatTile(
                  glyph: AppGlyph.flame,
                  value: '${stats.currentStreak}',
                  label: 'Güncel seri',
                ),
                StatTile(
                  glyph: AppGlyph.trophy,
                  value: '${stats.bestStreak}',
                  label: 'En uzun seri',
                ),
                StatTile(
                  glyph: AppGlyph.puzzle,
                  value: '${stats.puzzlesSolved}',
                  label: 'Çözülen bulmaca',
                ),
                StatTile(
                  glyph: AppGlyph.words,
                  value: '${stats.wordsFound}',
                  label: 'Bulunan kelime',
                ),
                StatTile(
                  glyph: AppGlyph.library,
                  value: '${stats.pagesRead}',
                  label: 'Okunan sayfa',
                ),
                StatTile(
                  glyph: AppGlyph.bookmark,
                  value: '$finishedBooks',
                  label: 'Bitirilen kitap',
                ),
                StatTile(
                  glyph: AppGlyph.journal,
                  value: '${stats.journalWords}',
                  label: 'Yazılan kelime',
                ),
                StatTile(
                  glyph: AppGlyph.mood,
                  value: mood == null
                      ? '—'
                      : Mood.fromScore(mood.round()).label,
                  art: mood == null ? null : Mood.fromScore(mood.round()).art,
                  label: 'Ortalama ruh hâli',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _ReminderCard(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            key: const Key('sign-out'),
            onPressed: () => context.read<AuthProvider>().signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Çıkış yap'),
          ),
          TextButton(
            key: const Key('delete-account'),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => ChangeNotifierProvider.value(
                value: context.read<AuthProvider>(),
                child: const _DeleteAccountDialog(),
              ),
            ),
            child: const Text('Hesabı sil'),
          ),
          const SizedBox(height: 4),
          Text(
            context.read<SocialRepository?>() == null
                ? 'Sabah Masası v1.0 · Verilerin bu cihazda saklanır.'
                : 'Sabah Masası v1.0 · Kişisel verilerin bu cihazda, grupların '
                      'bulutta saklanır.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Basit çubuk grafik: son 7 günün seans dakikaları (çubuk üstündeki sayı).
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
                      d.sessions == 0
                          ? ''
                          : (d.minutes == 0 ? '<1' : '${d.minutes}'),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      height: d.sessions == 0
                          ? 4
                          : 10 + 84 * (max == 0 ? 0 : d.minutes / max),
                      decoration: BoxDecoration(
                        color: d.sessions > 0
                            ? AppColors.coffee
                            : AppColors.foam,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('E', 'tr_TR').format(d.day),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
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

/// Hesap silme onayı: geri alınamaz olduğu için şifre yeniden istenir.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final error = await auth.deleteAccount(_password.text);
    if (error == null) {
      navigator.pop();
      return;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Hesap silinsin mi?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Kitaplığın, günlüğün, planların ve seans geçmişin kalıcı olarak '
            'silinir. Bu işlem geri alınamaz.',
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('delete-password'),
            controller: _password,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Onay için şifren',
              errorText: _error,
            ),
            onSubmitted: (_) => _busy ? null : _delete(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          key: const Key('delete-confirm'),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          onPressed: _busy ? null : _delete,
          child: const Text('Kalıcı olarak sil'),
        ),
      ],
    );
  }
}

/// Sabah hatırlatıcısı: aç/kapa ve saat seçimi.
class _ReminderCard extends StatelessWidget {
  const _ReminderCard();

  @override
  Widget build(BuildContext context) {
    final reminder = context.watch<ReminderProvider>();
    // ListTile mürekkep efekti için Material üzerinde çizilir.
    return Material(
      color: AppColors.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.foam),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const GlyphIcon(AppGlyph.alarm, color: AppColors.coffee),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Sabah hatırlatıcısı',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Switch(
                  key: const Key('reminder-switch'),
                  value: reminder.enabled,
                  onChanged: reminder.isSupported
                      ? (v) => context.read<ReminderProvider>().setEnabled(v)
                      : null,
                ),
              ],
            ),
            if (!reminder.isSupported)
              const Padding(
                padding: EdgeInsets.only(bottom: 8, right: 8),
                child: Text(
                  'Bildirimler telefon uygulamasında çalışır; tarayıcıda kapalı.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              )
            else ...[
              ListTile(
                key: const Key('reminder-time'),
                contentPadding: const EdgeInsets.only(left: 36, right: 8),
                dense: true,
                title: const Text('Her gün'),
                trailing: Text(
                  reminder.timeLabel,
                  style: const TextStyle(
                    fontFamily: AppFonts.serif,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.espresso,
                  ),
                ),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: reminder.hour,
                      minute: reminder.minute,
                    ),
                    helpText: 'Hatırlatma saati',
                  );
                  if (picked != null && context.mounted) {
                    await context.read<ReminderProvider>().setTime(
                      picked.hour,
                      picked.minute,
                    );
                  }
                },
              ),
              if (reminder.error != null)
                Padding(
                  padding: const EdgeInsets.only(left: 36, bottom: 8, right: 8),
                  child: Text(
                    reminder.error!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
