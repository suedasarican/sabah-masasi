import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/social_repository.dart';
import '../../models/book.dart';
import '../../models/social.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_art.dart';
import '../../widgets/common.dart';
import '../library/book_cover.dart';
import 'group_shelf_tab.dart';
import 'groups_screen.dart' show TextPromptDialog;

/// Grubun rafındaki bir kitap: durumu, üyelerin kaldığı sayfalar ve notlar.
class ClubBookScreen extends StatefulWidget {
  const ClubBookScreen({
    super.key,
    required this.groupId,
    required this.bookId,
  });

  final String groupId;
  final String bookId;

  @override
  State<ClubBookScreen> createState() => _ClubBookScreenState();
}

class _ClubBookScreenState extends State<ClubBookScreen> {
  late final _social = context.read<SocialRepository?>()!;
  late final _me = context.read<AuthProvider>().user!.id;
  late final _group = _social.watchGroup(widget.groupId);
  late final _books = _social.watchBooks(widget.groupId);
  late final _progress = _social.watchProgress(widget.groupId);

  Future<void> _remove(Book book) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kitap raftan kaldırılsın mı?'),
        content: Text(
          '"${book.title}" gruptaki herkesin rafından kalkar; bu kitaba '
          'yazılan notlar da artık görünmez.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            key: const Key('club-remove-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kaldır'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final removed = await changeShelf(
      context,
      () => _social.removeBook(widget.groupId, book.id),
    );
    if (removed && mounted) Navigator.of(context).pop();
  }

  Future<void> _updatePage(Book book, int? current) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => TextPromptDialog(
        title: 'Kaldığın sayfa',
        label: 'Sayfa',
        fieldKey: 'club-page-field',
        okKey: 'club-page-save',
        okLabel: 'Kaydet',
        initial: current == null || current == 0 ? '' : '$current',
        digitsOnly: true,
      ),
    );
    final typed = int.tryParse(text ?? '');
    if (typed == null || !mounted) return;
    final page = book.pageCount > 0 && typed > book.pageCount
        ? book.pageCount
        : typed;
    await changeShelf(context, () async {
      await _social.updateProgress(widget.groupId, book.id, page);
      // Okumaya başlanan kitap artık sırada beklemiyor.
      if (book.status == BookStatus.toRead && page > 0) {
        await _social.setBookStatus(
          widget.groupId,
          book.id,
          BookStatus.reading,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Group?>(
      stream: _group,
      builder: (context, groupSnap) => StreamBuilder<List<Book>>(
        stream: _books,
        builder: (context, booksSnap) {
          final waiting =
              groupSnap.connectionState == ConnectionState.waiting ||
              booksSnap.connectionState == ConnectionState.waiting;
          final book = groupSnap.data
              ?.shelfWith(booksSnap.data ?? const [])
              .where((b) => b.id == widget.bookId)
              .firstOrNull;
          return Scaffold(
            appBar: AppBar(
              title: Text(groupSnap.data?.name ?? ''),
              actions: [
                if (book != null)
                  IconButton(
                    key: const Key('club-remove'),
                    tooltip: 'Raftan kaldır',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _remove(book),
                  ),
              ],
            ),
            body: waiting
                ? const Center(child: CircularProgressIndicator())
                : book == null
                ? const EmptyState(
                    art: AppArt.books,
                    title: 'Kitap rafta yok',
                    message: 'Bu kitap grubun rafından kaldırılmış.',
                  )
                : _body(groupSnap.data!, book),
          );
        },
      ),
    );
  }

  Widget _body(Group group, Book book) {
    return StreamBuilder<List<ClubProgress>>(
      stream: _progress,
      builder: (context, snap) {
        final readers = [
          for (final p in snap.data ?? const <ClubProgress>[])
            if (p.pages[book.id] case final page?)
              (uid: p.uid, name: group.members[p.uid] ?? p.name, page: page),
        ]..sort((a, b) => b.page.compareTo(a.page));
        final myPage = readers.where((r) => r.uid == _me).firstOrNull?.page;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            _header(book),
            const SizedBox(height: 18),
            SegmentedButton<BookStatus>(
              key: const Key('club-status'),
              segments: [
                for (final s in BookStatus.values)
                  ButtonSegment(value: s, label: Text(s.clubLabel)),
              ],
              selected: {book.status},
              onSelectionChanged: (s) => changeShelf(
                context,
                () => _social.setBookStatus(widget.groupId, book.id, s.first),
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Kim nerede?',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (readers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Henüz kimse sayfasını paylaşmadı.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  for (final r in readers)
                    _ProgressRow(
                      name: r.name,
                      page: r.page,
                      pageCount: book.pageCount,
                      isMe: r.uid == _me,
                    ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    key: const Key('club-my-page'),
                    onPressed: () => _updatePage(book, myPage),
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
            _NotesSection(
              groupId: widget.groupId,
              bookId: book.id,
              myPage: myPage ?? 0,
            ),
          ],
        );
      },
    );
  }

  Widget _header(Book book) {
    final finished = book.finishedAt;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookCover(book: book, width: 80),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(book.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                book.authorLine,
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 8),
              Text(
                [
                  if (book.pageCount > 0) '${book.pageCount} sayfa',
                  if (finished != null)
                    'Bitirildi: '
                        '${DateFormat('d MMM y', 'tr_TR').format(finished)}',
                ].join(' · '),
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.name,
    required this.page,
    required this.pageCount,
    required this.isMe,
  });

  final String name;
  final int page;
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
                  isMe ? '$name (sen)' : name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                pageCount > 0 ? '$page / $pageCount' : 's. $page',
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
          if (pageCount > 0) ...[
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: (page / pageCount).clamp(0.0, 1.0),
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
  const _NotesSection({
    required this.groupId,
    required this.bookId,
    required this.myPage,
  });

  final String groupId;
  final String bookId;
  final int myPage;

  @override
  State<_NotesSection> createState() => _NotesSectionState();
}

class _NotesSectionState extends State<_NotesSection> {
  late final _social = context.read<SocialRepository?>()!;
  late final _notes = _social.watchNotes(widget.groupId, widget.bookId);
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
    final ok = await changeShelf(
      context,
      () => _social.addNote(
        widget.groupId,
        widget.bookId,
        text: text,
        page: widget.myPage,
      ),
    );
    // Gönderilemeyen not kaybolmasın.
    if (!ok && mounted && _text.text.isEmpty) _text.text = text;
  }

  @override
  Widget build(BuildContext context) {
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
            stream: _notes,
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
                text: 'Henüz o sayfaya gelmedin. Yine de görmek için dokun.',
                alignment: MainAxisAlignment.start,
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
