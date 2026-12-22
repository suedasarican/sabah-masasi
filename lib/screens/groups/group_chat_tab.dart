import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../core/theme.dart';
import '../../data/social_repository.dart';
import '../../models/social.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_art.dart';
import '../../widgets/common.dart';
import '../../widgets/member_avatar.dart';

/// Grup sohbeti. Bilerek sade: bildirim ve "görüldü" yok, sohbet kullanıcıyı
/// telefona geri çağırmaz.
class GroupChatTab extends StatefulWidget {
  const GroupChatTab({super.key, required this.group});

  final Group group;

  @override
  State<GroupChatTab> createState() => _GroupChatTabState();
}

class _GroupChatTabState extends State<GroupChatTab>
    with AutomaticKeepAliveClientMixin {
  final _text = TextEditingController();
  late final SocialRepository _social = context.read<SocialRepository?>()!;
  late final Stream<List<ChatMessage>> _messages = _social.watchMessages(
    widget.group.id,
  );

  /// Sekme değişince yazılmakta olan mesaj kaybolmasın.
  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    try {
      await _social.sendMessage(widget.group.id, text);
    } catch (e) {
      debugPrint('Mesaj gönderilemedi: $e');
      if (!mounted) return;
      // Bu arada yeni bir şey yazılmadıysa mesajı geri koy.
      if (_text.text.isEmpty) _text.text = text;
      showSnack(context, 'Mesaj gönderilemedi. Tekrar dene.');
    }
  }

  Future<void> _delete(ChatMessage message) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mesajı sil'),
        content: const Text('Bu mesaj gruptaki herkesten silinecek.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            key: const Key('chat-delete-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _social.deleteMessage(widget.group.id, message.id);
    } catch (_) {
      if (mounted) showSnack(context, 'Mesaj silinemedi. Tekrar dene.');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final me = context.read<AuthProvider>().user!.id;
    final avatars = groupAvatars(
      widget.group.members.keys,
      widget.group.avatars,
    );
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<ChatMessage>>(
            stream: _messages,
            builder: (context, snap) {
              if (snap.hasError) {
                debugPrint('Sohbet açılamadı: ${snap.error}');
                return const EmptyState(
                  art: AppArt.offline,
                  title: 'Sohbet açılamadı',
                  message: 'Bağlantını kontrol edip gruba yeniden gir.',
                );
              }
              final messages = snap.data;
              if (messages == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (messages.isEmpty) {
                return const EmptyState(
                  art: AppArt.chat,
                  title: 'Masa sessiz',
                  message: 'İlk günaydını sen de.',
                );
              }
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: messages.length,
                itemBuilder: (_, i) {
                  final m = messages[i];
                  final isMe = m.uid == me;
                  return _Bubble(
                    key: Key('chat-${m.id}'),
                    message: m,
                    avatar: avatars[m.uid] ?? avatarFor(m.uid),
                    isMe: isMe,
                    onLongPress: isMe ? () => _delete(m) : null,
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              key: const Key('chat-field'),
              controller: _text,
              minLines: 1,
              maxLines: 4,
              maxLength: ChatMessage.maxLength,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.send,
              textCapitalization: TextCapitalization.sentences,
              onEditingComplete: _send,
              decoration: InputDecoration(
                hintText: 'Mesaj yaz…',
                counterText: '',
                suffixIcon: IconButton(
                  key: const Key('chat-send'),
                  tooltip: 'Gönder',
                  icon: const Icon(Icons.send),
                  onPressed: _send,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.message,
    required this.avatar,
    required this.isMe,
    this.onLongPress,
  });

  final ChatMessage message;
  final Avatar avatar;
  final bool isMe;
  final VoidCallback? onLongPress;

  static String _time(DateTime? t) {
    if (t == null) return 'gönderiliyor';
    String two(int n) => n.toString().padLeft(2, '0');
    final clock = '${two(t.hour)}:${two(t.minute)}';
    return dayKey(t) == dayKey(DateTime.now())
        ? clock
        : '${two(t.day)}.${two(t.month)} $clock';
  }

  @override
  Widget build(BuildContext context) {
    final face = MemberAvatar(avatar: avatar, highlighted: isMe);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[face, const SizedBox(width: 8)],
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Column(
                crossAxisAlignment: isMe
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Text(
                    '${isMe ? 'Sen' : message.name} · ${_time(message.sentAt)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Material(
                    color: isMe ? AppColors.latte : AppColors.foam,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onLongPress: onLongPress,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Text(
                          message.text,
                          style: const TextStyle(
                            color: AppColors.ink,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isMe) ...[const SizedBox(width: 8), face],
        ],
      ),
    );
  }
}
