import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../data/social_repository.dart';
import '../../models/social.dart';
import '../../state/auth_provider.dart';
import '../../state/routine_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/member_avatar.dart';
import 'avatar_picker.dart';
import 'breakfast_table.dart';
import 'group_chat_tab.dart';
import 'group_game_tab.dart';
import 'groups_screen.dart' show TextPromptDialog;
import '../../widgets/app_art.dart';

/// Bir grubun sayfası: bugünün masası (skorlar), ortak bulmaca, kitap
/// kulübü ve sohbet.
class GroupDetailScreen extends StatelessWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    final social = context.read<SocialRepository?>()!;
    return StreamBuilder<Group?>(
      stream: social.watchGroup(groupId),
      builder: (context, snap) {
        final group = snap.data;
        if (group == null) {
          return Scaffold(
            appBar: AppBar(),
            body: snap.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : const EmptyState(
                    art: AppArt.emptyChair,
                    title: 'Grup bulunamadı',
                    message: 'Bu grup silinmiş ya da artık üyesi değilsin.',
                  ),
          );
        }
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(group.name),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Semantics(
                    button: true,
                    label: 'Davet kodu ${group.code}, kopyala',
                    excludeSemantics: true,
                    onTap: () => _copyCode(context, group.code),
                    child: ActionChip(
                      key: const Key('group-invite'),
                      avatar: const Icon(Icons.copy, size: 16),
                      label: Text(group.code),
                      tooltip: 'Davet kodunu kopyala',
                      onPressed: () => _copyCode(context, group.code),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  key: const Key('group-menu'),
                  onSelected: (_) => _leave(context, social, group),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'leave', child: Text('Gruptan ayrıl')),
                  ],
                ),
              ],
              bottom: const TabBar(
                labelPadding: EdgeInsets.symmetric(horizontal: 4),
                tabs: [
                  Tab(text: 'Masa'),
                  Tab(text: 'Oyun'),
                  Tab(text: 'Kitap'),
                  Tab(text: 'Sohbet'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _TodayTab(group: group),
                GroupGameTab(group: group),
                _ClubTab(group: group),
                GroupChatTab(group: group),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _copyCode(BuildContext context, String code) async {
    var copied = true;
    try {
      await Clipboard.setData(ClipboardData(text: code));
    } catch (_) {
      // Tarayıcı pano iznini vermezse kod yine de gösterilir.
      copied = false;
    }
    if (context.mounted) {
      showSnack(
        context,
        copied ? 'Davet kodu kopyalandı: $code' : 'Davet kodu: $code',
      );
    }
  }

  Future<void> _leave(
    BuildContext context,
    SocialRepository social,
    Group group,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gruptan ayrıl'),
        content: Text(
          group.members.length <= 1
              ? 'Gruptaki son kişisin; ayrılırsan grup silinir.'
              : '"${group.name}" grubundan ayrılmak istiyor musun?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            key: const Key('leave-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ayrıl'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final navigator = Navigator.of(context);
    await social.leaveGroup(group.id);
    navigator.pop();
  }
}

class _TodayTab extends StatelessWidget {
  const _TodayTab({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context) {
    final social = context.read<SocialRepository?>()!;
    final me = context.read<AuthProvider>().user!.id;
    final day = dayKey(context.read<RoutineProvider>().now);
    return StreamBuilder<List<DailyScore>>(
      stream: social.watchScores(group.id, day),
      builder: (context, snap) {
        final scores = snap.data ?? const <DailyScore>[];
        final played = scores.map((s) => s.uid).toSet();
        final avatars = groupAvatars(group.members.keys, group.avatars);
        final myAvatar = avatars[me] ?? avatarFor(me);
        final waiting = group.members.entries
            .where((e) => !played.contains(e.key))
            .map((e) => e.value)
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            const Text(
              'Herkes bugün aynı bulmacaları çözüyor. Seansını bitirdiğinde '
              'sonucun bu masaya kendiliğinden gelir.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 16),
            BreakfastTable(
              members: group.members,
              avatars: avatars,
              seated: played,
              me: me,
              onTapMe: () => _changeAvatar(context, social, myAvatar),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                key: const Key('avatar-change'),
                onPressed: () => _changeAvatar(context, social, myAvatar),
                icon: MemberAvatar(avatar: myAvatar, size: 32),
                label: const Text('Avatarını seç'),
              ),
            ),
            const SizedBox(height: 16),
            if (scores.isEmpty)
              const SectionCard(
                child: ArtLine(
                  art: AppArt.emptyChair,
                  size: 56,
                  text: 'Bugün masaya henüz kimse oturmadı. İlk sen ol!',
                  style: TextStyle(color: AppColors.coffee),
                ),
              )
            else
              SectionCard(
                title: 'Bugünün sonuçları',
                padding: const EdgeInsets.fromLTRB(8, 18, 8, 8),
                child: Column(
                  children: [
                    for (var i = 0; i < scores.length; i++)
                      _ScoreRow(
                        rank: i + 1,
                        score: scores[i],
                        name: group.members[scores[i].uid] ?? scores[i].name,
                        avatar:
                            avatars[scores[i].uid] ?? avatarFor(scores[i].uid),
                        isMe: scores[i].uid == me,
                      ),
                  ],
                ),
              ),
            if (waiting.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Henüz masaya oturmayanlar: ${waiting.join(', ')}',
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ],
        );
      },
    );
  }
}

Future<void> _changeAvatar(
  BuildContext context,
  SocialRepository social,
  Avatar current,
) async {
  final picked = await pickAvatar(context, current);
  if (picked == null) return;
  try {
    await social.setAvatar(picked.code);
  } catch (e) {
    debugPrint('Avatar kaydedilemedi: $e');
    if (context.mounted) {
      showSnack(context, 'Avatar kaydedilemedi. Tekrar dene.');
    }
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.rank,
    required this.score,
    required this.name,
    required this.avatar,
    required this.isMe,
  });

  final int rank;
  final DailyScore score;
  final String name;
  final Avatar avatar;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final medal = switch (rank) {
      1 => AppArt.medalGold,
      2 => AppArt.medalSilver,
      3 => AppArt.medalBronze,
      _ => null,
    };
    final details = [
      '${score.puzzles} bulmaca',
      if (score.sudokuSeconds > 0) 'Sudoku ${formatClock(score.sudokuSeconds)}',
      score.minutes > 0 ? '${score.minutes} dk' : '<1 dk',
      if (score.onPaper) 'kâğıtta',
    ].join(' · ');
    return ListTile(
      key: Key('score-${score.uid}'),
      tileColor: isMe ? AppColors.foam : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 32,
            child: Center(
              child: medal == null
                  ? Text('$rank.', style: const TextStyle(fontSize: 18))
                  : ArtIcon(medal, size: 32, label: '$rank. sıra'),
            ),
          ),
          const SizedBox(width: 6),
          MemberAvatar(avatar: avatar, highlighted: isMe),
        ],
      ),
      title: Text(
        isMe ? '$name (sen)' : name,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(details),
    );
  }
}

class _ClubTab extends StatelessWidget {
  const _ClubTab({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context) {
    final social = context.read<SocialRepository?>()!;
    final me = context.read<AuthProvider>().user!.id;
    final book = group.book;
    if (book == null) {
      return EmptyState(
        art: AppArt.books,
        title: 'Ortak kitap seçilmedi',
        message:
            'Birlikte okuyacağınız kitabı seçin. Herkes kaldığı sayfayı '
            'paylaşır, notlar o sayfaya gelmeyenlerden gizlenir.',
        action: FilledButton.icon(
          key: const Key('club-pick-book'),
          onPressed: () => _pickBook(context, social),
          icon: const GlyphIcon(AppGlyph.library),
          label: const Text('Kitap seç'),
        ),
      );
    }
    return StreamBuilder<List<ClubProgress>>(
      stream: social.watchProgress(group.id),
      builder: (context, progressSnap) {
        final progress = progressSnap.data ?? const <ClubProgress>[];
        final myPage = progress
            .where((p) => p.uid == me)
            .map((p) => p.page)
            .firstOrNull;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            SectionCard(
              title: book.title,
              trailing: IconButton(
                tooltip: 'Kitabı değiştir',
                icon: const Icon(Icons.swap_horiz),
                onPressed: () => _pickBook(context, social),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (book.author.isNotEmpty)
                    Text(
                      book.author,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  const SizedBox(height: 12),
                  for (final p in progress)
                    _ProgressRow(
                      progress: p,
                      pageCount: book.pageCount,
                      isMe: p.uid == me,
                    ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    key: const Key('club-my-page'),
                    onPressed: () => _updatePage(context, social, myPage ?? 0),
                    icon: const GlyphIcon(AppGlyph.bookmark),
                    label: Text(
                      myPage == null
                          ? 'Kaldığım sayfayı paylaş'
                          : 'Kaldığım sayfa: $myPage',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _NotesSection(group: group, myPage: myPage ?? 0),
          ],
        );
      },
    );
  }

  Future<void> _pickBook(BuildContext context, SocialRepository social) async {
    final book = await showDialog<ClubBook>(
      context: context,
      builder: (_) => const _BookDialog(),
    );
    if (book == null || !context.mounted) return;
    try {
      await social.setBook(group.id, book);
    } on SocialException catch (e) {
      if (context.mounted) showSnack(context, e.message);
    }
  }

  Future<void> _updatePage(
    BuildContext context,
    SocialRepository social,
    int current,
  ) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => TextPromptDialog(
        title: 'Kaldığın sayfa',
        label: 'Sayfa',
        fieldKey: 'club-page-field',
        okKey: 'club-page-save',
        okLabel: 'Kaydet',
        initial: current == 0 ? '' : '$current',
        digitsOnly: true,
      ),
    );
    final page = int.tryParse(text ?? '');
    if (page == null) return;
    final max = group.book?.pageCount ?? 0;
    await social.updateProgress(group.id, max > 0 && page > max ? max : page);
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.progress,
    required this.pageCount,
    required this.isMe,
  });

  final ClubProgress progress;
  final int pageCount;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isMe ? '${progress.name} (sen)' : progress.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                pageCount > 0
                    ? '${progress.page} / $pageCount'
                    : 's. ${progress.page}',
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
          if (pageCount > 0) ...[
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: (progress.page / pageCount).clamp(0.0, 1.0),
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              backgroundColor: AppColors.foam,
              color: isMe ? AppColors.terracotta : AppColors.sage,
            ),
          ],
        ],
      ),
    );
  }
}

class _NotesSection extends StatefulWidget {
  const _NotesSection({required this.group, required this.myPage});

  final Group group;
  final int myPage;

  @override
  State<_NotesSection> createState() => _NotesSectionState();
}

class _NotesSectionState extends State<_NotesSection> {
  final _text = TextEditingController();
  final _revealed = <String>{};

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    await context.read<SocialRepository?>()!.addNote(
      widget.group.id,
      text: text,
      page: widget.myPage,
    );
  }

  @override
  Widget build(BuildContext context) {
    final social = context.read<SocialRepository?>()!;
    final me = context.read<AuthProvider>().user!.id;
    return SectionCard(
      title: 'Notlar',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('club-note-field'),
            controller: _text,
            minLines: 1,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Bir cümle, bir düşünce… (s. ${widget.myPage})',
              suffixIcon: IconButton(
                key: const Key('club-note-send'),
                tooltip: 'Notu gönder',
                icon: const Icon(Icons.send),
                onPressed: _send,
              ),
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<ClubNote>>(
            stream: social.watchNotes(widget.group.id),
            builder: (context, snap) {
              final notes = snap.data ?? const <ClubNote>[];
              if (notes.isEmpty) {
                return const Text(
                  'Henüz not yok.',
                  style: TextStyle(color: AppColors.muted),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final n in notes) _note(n, me)],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _note(ClubNote note, String me) {
    // Spoiler koruması: notun yazıldığı sayfaya gelmeyen üyede gizli.
    final hidden =
        note.uid != me &&
        note.page > widget.myPage &&
        !_revealed.contains(note.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${note.name} · s. ${note.page}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          if (hidden)
            InkWell(
              key: Key('note-reveal-${note.id}'),
              onTap: () => setState(() => _revealed.add(note.id)),
              child: const ArtLine(
                art: AppArt.spoiler,
                size: 24,
                alignment: MainAxisAlignment.start,
                text: 'Henüz o sayfaya gelmedin. Yine de görmek için dokun.',
                style: TextStyle(
                  color: AppColors.coffee,
                  fontStyle: FontStyle.italic,
                ),
              ),
            )
          else
            Text(note.text, style: const TextStyle(height: 1.4)),
        ],
      ),
    );
  }
}

class _BookDialog extends StatefulWidget {
  const _BookDialog();

  @override
  State<_BookDialog> createState() => _BookDialogState();
}

class _BookDialogState extends State<_BookDialog> {
  final _title = TextEditingController();
  final _author = TextEditingController();
  final _pages = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ortak kitap'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('club-book-title'),
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Kitabın adı'),
          ),
          TextField(
            key: const Key('club-book-author'),
            controller: _author,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Yazar (isteğe bağlı)',
            ),
          ),
          TextField(
            key: const Key('club-book-pages'),
            controller: _pages,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Sayfa sayısı (isteğe bağlı)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          key: const Key('club-book-save'),
          onPressed: () {
            if (_title.text.trim().isEmpty) return;
            Navigator.pop(
              context,
              ClubBook(
                title: _title.text.trim(),
                author: _author.text.trim(),
                pageCount: int.tryParse(_pages.text) ?? 0,
              ),
            );
          },
          child: const Text('Seç'),
        ),
      ],
    );
  }
}
