import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../data/social_repository.dart';
import '../../models/social.dart';
import '../../state/auth_provider.dart';
import '../../state/routine_provider.dart';
import '../../widgets/app_art.dart';
import '../../widgets/common.dart';
import '../../widgets/member_avatar.dart';
import 'avatar_picker.dart';
import 'breakfast_table.dart';
import 'group_chat_tab.dart';
import 'group_game_tab.dart';
import 'group_shelf_tab.dart';

/// Bir grubun sayfası: bugünün masası (skorlar), ortak bulmaca, ortak
/// kitaplık ve sohbet.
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
                GroupShelfTab(group: group),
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
