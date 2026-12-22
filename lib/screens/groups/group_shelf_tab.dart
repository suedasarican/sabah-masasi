import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/social_repository.dart';
import '../../models/book.dart';
import '../../models/social.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_art.dart';
import '../../widgets/common.dart';
import '../library/book_search_screen.dart';
import '../library/bookcase.dart';
import 'club_book_screen.dart';

/// Grubun kitaplığı: okunan, sıradaki ve biten ortak kitaplar aynı ahşap
/// kitaplığın kendi etiketli raflarında durur.
class GroupShelfTab extends StatefulWidget {
  const GroupShelfTab({super.key, required this.group});

  final Group group;

  @override
  State<GroupShelfTab> createState() => _GroupShelfTabState();
}

class _GroupShelfTabState extends State<GroupShelfTab> {
  late final _social = context.read<SocialRepository?>()!;
  late final _me = context.read<AuthProvider>().user!.id;
  late final _books = _social.watchBooks(widget.group.id);
  late final _progress = _social.watchProgress(widget.group.id);

  /// Az önce eklenen, rafına konması canlandırılacak kitap.
  String? _arrivingId;

  Future<void> _add() async {
    final book = await Navigator.of(context).push<Book>(
      MaterialPageRoute(
        builder: (_) => BookSearchScreen(
          addTooltip: 'Grubun rafına ekle',
          statusLabel: (s) => s.clubLabel,
          onAdd: _addToGroup,
        ),
      ),
    );
    if (book == null || !mounted) return;
    setState(() => _arrivingId = book.id);
  }

  Future<Book?> _addToGroup(
    BuildContext context,
    BookSearchResult result,
    BookStatus status,
  ) async {
    Book? added;
    final ok = await changeShelf(
      context,
      () async =>
          added = await _social.addBook(widget.group.id, result, status),
    );
    if (ok && context.mounted) {
      showSnack(context, '"${added!.title}" grubun rafına kondu.');
    }
    return added;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Book>>(
      stream: _books,
      builder: (context, booksSnap) {
        if (booksSnap.hasError) {
          debugPrint('Grup rafı okunamadı: ${booksSnap.error}');
          return const EmptyState(
            art: AppArt.offline,
            title: 'Raf açılamadı',
            message: 'Grubun kitaplarına ulaşılamadı. Biraz sonra tekrar dene.',
          );
        }
        final stored = booksSnap.data;
        if (stored == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return StreamBuilder<List<ClubProgress>>(
          stream: _progress,
          builder: (context, progressSnap) {
            final myPages =
                progressSnap.data
                    ?.where((p) => p.uid == _me)
                    .firstOrNull
                    ?.pages ??
                const <String, int>{};
            // Raftaki kitap kartı, bakan kişinin kendi sayfasını gösterir.
            final books = [
              for (final b in widget.group.shelfWith(stored))
                b.copyWith(currentPage: myPages[b.id] ?? 0),
            ];
            return Stack(
              children: [
                Bookcase(
                  key: PageStorageKey('group-shelf-${widget.group.id}'),
                  sections: [
                    for (final s in const [
                      BookStatus.reading,
                      BookStatus.toRead,
                      BookStatus.finished,
                    ])
                      ShelfSection(
                        s.clubLabel,
                        books.where((b) => b.status == s).toList()
                          ..sort(_shelfOrder),
                      ),
                  ],
                  arrivingId: _arrivingId,
                  onArrived: () => setState(() => _arrivingId = null),
                  onOpen: (book) => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ClubBookScreen(
                        groupId: widget.group.id,
                        bookId: book.id,
                      ),
                    ),
                  ),
                  emptyTitle: 'Grubun rafı henüz boş',
                  emptyMessage:
                      'Birlikte okuyacağınız ilk kitabı sağ alttaki düğmeyle '
                      'rafa koyun.',
                ),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: FloatingActionButton.extended(
                    heroTag: 'club-add-fab',
                    key: const Key('club-add-book'),
                    backgroundColor: AppColors.espresso,
                    foregroundColor: AppColors.paper,
                    onPressed: _add,
                    icon: const Icon(Icons.add),
                    label: const Text('Kitap ekle'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Eskiden yeniye; yeni kitap kendi bölümünün sonuna konur.
  static int _shelfOrder(Book a, Book b) {
    DateTime key(Book b) => b.finishedAt ?? b.addedAt;
    final byDate = key(a).compareTo(key(b));
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }
}

extension ClubStatusLabel on BookStatus {
  /// Grupta "Okunacak" yerine "Sıradaki" denir.
  String get clubLabel => this == BookStatus.toRead ? 'Sıradaki' : label;
}

/// Rafı değiştiren işlemi yapar; olmazsa nedenini gösterip false döner.
Future<bool> changeShelf(
  BuildContext context,
  Future<void> Function() change,
) async {
  try {
    await change();
    return true;
  } on SocialException catch (e) {
    if (context.mounted) showSnack(context, e.message);
  } catch (e) {
    debugPrint('Grup rafı değiştirilemedi: $e');
    if (context.mounted) {
      showSnack(context, 'Kaydedilemedi. Bağlantını kontrol edip tekrar dene.');
    }
  }
  return false;
}
