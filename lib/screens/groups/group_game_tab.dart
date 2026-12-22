import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/local_store.dart';
import '../../data/social_repository.dart';
import '../../games/crossword/crossword_board.dart';
import '../../games/crossword/group_crossword.dart';
import '../../games/word_search/word_search.dart' show GridPos;
import '../../models/social.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_art.dart';
import '../../widgets/common.dart';
import '../../widgets/member_avatar.dart';

/// Grubun ortak bulmacası. Sıra ve süre yoktur: isteyen istediği zaman girer,
/// bulduğu kelime avatarının rengine boyanır. Herkesin her bulmacada
/// [hintsPerRound] ipucu hakkı vardır.
class GroupGameTab extends StatelessWidget {
  const GroupGameTab({super.key, required this.group});

  static const hintsPerRound = 3;

  final Group group;

  @override
  Widget build(BuildContext context) =>
      _Round(key: ValueKey(group.gameRound), group: group);
}

class _Round extends StatefulWidget {
  const _Round({super.key, required this.group});

  final Group group;

  @override
  State<_Round> createState() => _RoundState();
}

class _RoundState extends State<_Round> with AutomaticKeepAliveClientMixin {
  late final int _round = widget.group.gameRound;
  late final _puzzle = groupCrossword(widget.group.id, _round);
  late final SocialRepository _social = context.read<SocialRepository?>()!;
  late final _found = _social.watchFoundWords(widget.group.id, _round);

  // Kullanılan ipuçları cihazda, kullanıcının verileriyle durur; gruptan
  // çıkıp girince ne hak yenilenir ne de açılan harf kaybolur.
  late final _store = context.read<LocalStore>();
  late final _hintsKey =
      'u.${context.read<AuthProvider>().user!.id}'
      '.hints.${widget.group.id}.$_round';
  late final Set<GridPos> _hinted = {
    for (final c in _store.readList(_hintsKey))
      GridPos(c['row'] as int, c['col'] as int),
  };

  void _useHint(GridPos cell) {
    if (_hinted.length >= GroupGameTab.hintsPerRound) return;
    setState(() => _hinted.add(cell));
    _store.writeJson(_hintsKey, [
      for (final c in _hinted) {'row': c.row, 'col': c.col},
    ]);
  }

  /// Sekme değişince yarım yazılan harfler kaybolmasın.
  @override
  bool get wantKeepAlive => true;

  Future<bool> _claim(int word) async {
    try {
      await _social.claimWord(widget.group.id, round: _round, word: word);
      return true;
    } catch (e) {
      debugPrint('Kelime kaydedilemedi: $e');
      if (mounted) {
        showSnack(
          context,
          'Kelime kaydedilemedi. Son harfi yeniden yazıp tekrar dene.',
        );
      }
      return false;
    }
  }

  Future<void> _next() async {
    try {
      await _social.startNextRound(widget.group.id, _round);
    } catch (e) {
      debugPrint('Yeni bulmaca açılamadı: $e');
      if (mounted) showSnack(context, 'Yeni bulmaca açılamadı. Tekrar dene.');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final group = widget.group;
    final me = context.read<AuthProvider>().user!.id;
    final avatars = groupAvatars(group.members.keys, group.avatars);
    Avatar avatarOf(String uid) => avatars[uid] ?? avatarFor(uid);
    String nameOf(String uid) => uid == me
        ? 'Sen'
        : group.members[uid]?.trim().split(' ').first ?? 'Eski üye';

    return StreamBuilder<Map<int, String>>(
      stream: _found,
      builder: (context, snap) {
        if (snap.hasError) {
          debugPrint('Oyun açılamadı: ${snap.error}');
          return const EmptyState(
            art: AppArt.offline,
            title: 'Oyun açılamadı',
            message: 'Bağlantını kontrol edip gruba yeniden gir.',
          );
        }
        final found = snap.data;
        if (found == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final counts = <String, int>{};
        for (final uid in found.values) {
          counts[uid] = (counts[uid] ?? 0) + 1;
        }
        final ranking = counts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final done = found.length >= _puzzle.words.length;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ortak bulmaca $_round',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              if (done)
                const ArtLine(
                  art: AppArt.celebrate,
                  text: 'Hep birlikte bitirdiniz!',
                  size: 40,
                  alignment: MainAxisAlignment.start,
                  style: TextStyle(fontWeight: FontWeight.w700),
                )
              else
                Text(
                  'Sıra yok, süre yok. Canın isteyince gir, bulduğun kelime '
                  'senin rengine boyansın. '
                  '${found.length} / ${_puzzle.words.length} bulundu.',
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
              if (ranking.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    for (final e in ranking)
                      Row(
                        key: Key('game-score-${e.key}'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MemberAvatar(
                            avatar: avatarOf(e.key),
                            size: 30,
                            highlighted: e.key == me,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${nameOf(e.key)}: ${e.value}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
              if (done) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('game-next'),
                  onPressed: _next,
                  icon: const GlyphIcon(AppGlyph.puzzle),
                  label: const Text('Yeni bulmaca'),
                ),
              ],
              const SizedBox(height: 16),
              CrosswordGame(
                // Üstüne skor satırı eklenince yazılan harfler kaybolmasın.
                key: const ValueKey('board'),
                puzzle: _puzzle,
                found: {
                  for (final e in found.entries)
                    e.key: (
                      name: nameOf(e.value),
                      color: avatarColors[avatarOf(e.value).color],
                    ),
                },
                onWordFound: _claim,
                hinted: _hinted,
                hintsLeft: GroupGameTab.hintsPerRound - _hinted.length,
                onHint: _useHint,
              ),
            ],
          ),
        );
      },
    );
  }
}
