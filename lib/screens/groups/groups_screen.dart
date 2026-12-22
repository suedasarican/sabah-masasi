import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/social_repository.dart';
import '../../models/social.dart';
import '../../widgets/common.dart';
import 'group_detail_screen.dart';
import '../../widgets/app_art.dart';

/// Gruplar sekmesi: arkadaşlarla kurulan masalar.
class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final social = context.watch<SocialRepository?>();
    return Scaffold(
      appBar: AppBar(title: const Text('Gruplar')),
      body: social == null ? const _Offline() : _GroupList(social: social),
    );
  }
}

class _Offline extends StatelessWidget {
  const _Offline();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      art: AppArt.teapot,
      title: 'Gruplar çevrimiçi çalışır',
      message:
          'Arkadaşlarınla aynı günün bulmacasını çözmek ve kitap kulübü kurmak '
          'için uygulamanın çevrimiçi sürümü gerekiyor. Bu sürüm yalnızca bu '
          'cihazda çalışıyor.',
    );
  }
}

class _GroupList extends StatelessWidget {
  const _GroupList({required this.social});

  final SocialRepository social;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Group>>(
      stream: social.watchGroups(),
      builder: (context, snap) {
        if (snap.hasError) {
          return EmptyState(
            art: AppArt.offline,
            title: 'Gruplar yüklenemedi',
            message: 'Bağlantını kontrol edip tekrar dene.\n(${snap.error})',
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final groups = snap.data!;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const Text(
              'Aynı sabah, aynı bulmacalar. Arkadaşlarınla bir masa kur, '
              'herkes kendi sabahını yaşasın; sonuçlar burada buluşsun.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('group-create'),
                    onPressed: () => _create(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Grup kur'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('group-join'),
                    onPressed: () => _join(context),
                    icon: const GlyphIcon(AppGlyph.key),
                    label: const Text('Koda katıl'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (groups.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Text(
                  'Henüz bir grubun yok. Bir grup kur ve davet kodunu '
                  'arkadaşlarınla paylaş.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            for (final g in groups) _GroupTile(group: g),
          ],
        );
      },
    );
  }

  Future<void> _create(BuildContext context) async {
    final name = await _askText(
      context,
      title: 'Yeni grup',
      label: 'Grubun adı',
      hint: 'ör. Sabahçılar',
      fieldKey: 'group-name',
    );
    if (name == null || !context.mounted) return;
    await _run(context, () => social.createGroup(name));
  }

  Future<void> _join(BuildContext context) async {
    final code = await _askText(
      context,
      title: 'Gruba katıl',
      label: 'Davet kodu',
      hint: '6 karakter',
      fieldKey: 'group-code',
      caps: true,
    );
    if (code == null || !context.mounted) return;
    await _run(context, () => social.joinGroup(code));
  }

  Future<void> _run(BuildContext context, Future<Group> Function() op) async {
    try {
      final group = await op();
      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GroupDetailScreen(groupId: group.id),
        ),
      );
    } on SocialException catch (e) {
      if (context.mounted) showSnack(context, e.message);
    } catch (_) {
      if (context.mounted) {
        showSnack(context, 'Bağlantı kurulamadı. Tekrar dene.');
      }
    }
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context) {
    final book = group.book;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: AppColors.foam,
          child: Text(
            group.name.characters.first.toUpperCase(),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.espresso,
            ),
          ),
        ),
        title: Text(
          group.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${group.members.length} kişi'
          '${book == null ? '' : ' · ${book.title}'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => GroupDetailScreen(groupId: group.id),
          ),
        ),
      ),
    );
  }
}

/// Tek alanlı basit giriş penceresi. Boş girişte null döner.
Future<String?> _askText(
  BuildContext context, {
  required String title,
  required String label,
  required String hint,
  required String fieldKey,
  bool caps = false,
}) async {
  final result = await showDialog<String>(
    context: context,
    builder: (_) => TextPromptDialog(
      title: title,
      label: label,
      hint: hint,
      fieldKey: fieldKey,
      capitalization: caps
          ? TextCapitalization.characters
          : TextCapitalization.sentences,
    ),
  );
  final trimmed = result?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

/// Tek metin alanlı pencere. Denetleyici pencereyle birlikte yaşar; kapanış
/// animasyonu bitmeden atılmaz.
class TextPromptDialog extends StatefulWidget {
  const TextPromptDialog({
    super.key,
    required this.title,
    required this.label,
    required this.fieldKey,
    this.hint,
    this.initial = '',
    this.okKey = 'dialog-ok',
    this.okLabel = 'Tamam',
    this.capitalization = TextCapitalization.sentences,
    this.digitsOnly = false,
  });

  final String title;
  final String label;
  final String? hint;
  final String fieldKey;
  final String initial;
  final String okKey;
  final String okLabel;
  final TextCapitalization capitalization;
  final bool digitsOnly;

  @override
  State<TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<TextPromptDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: Key(widget.fieldKey),
        controller: _controller,
        autofocus: true,
        textCapitalization: widget.capitalization,
        keyboardType: widget.digitsOnly ? TextInputType.number : null,
        inputFormatters: widget.digitsOnly
            ? [FilteringTextInputFormatter.digitsOnly]
            : null,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
        ),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          key: Key(widget.okKey),
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(widget.okLabel),
        ),
      ],
    );
  }
}
