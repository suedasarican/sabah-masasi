import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/text_utils.dart';
import '../data/user_data_repository.dart';
import '../models/book.dart';

/// Kitaplık durumunu yönetir: ekleme, ilerleme güncelleme, silme.
class LibraryProvider extends ChangeNotifier {
  LibraryProvider(this._repository);

  final UserDataRepository _repository;
  List<Book> _books = [];
  bool _loaded = false;

  /// Durumu elle "Bitti" yapılan kitapların önceki sayfası. Yanlışlıkla
  /// "Bitti"ye dokunulursa geri alınınca kalınan sayfa kaybolmaz.
  final Map<String, int> _pageBeforeFinish = {};

  bool get loaded => _loaded;
  List<Book> get books => List.unmodifiable(_books);

  List<Book> byStatus(BookStatus status) =>
      _books.where((b) => b.status == status).toList()
        ..sort((a, b) => b.addedAt.compareTo(a.addedAt));

  List<Book> get reading => byStatus(BookStatus.reading);

  Book? byId(String id) {
    for (final b in _books) {
      if (b.id == id) return b;
    }
    return null;
  }

  Future<void> load() async {
    _books = [
      for (final b in await _repository.loadBooks())
        // Eski sürümde "Okudum" diye eklenen kitaplar 0. sayfada kalıyordu.
        b.status == BookStatus.finished && b.currentPage < b.pageCount
            ? b.copyWith(currentPage: b.pageCount)
            : b,
    ];
    _loaded = true;
    notifyListeners();
  }

  Future<Book> add({
    required String title,
    List<String> authors = const [],
    int pageCount = 0,
    String? thumbnailUrl,
    String? isbn,
    BookStatus status = BookStatus.reading,
  }) async {
    final now = DateTime.now();
    final finished = status == BookStatus.finished;
    final book = Book(
      id: const Uuid().v4(),
      title: title.trim(),
      authors: authors,
      pageCount: pageCount,
      thumbnailUrl: thumbnailUrl,
      isbn: isbn,
      status: status,
      addedAt: now,
      currentPage: finished ? pageCount : 0,
      finishedAt: finished ? now : null,
    );
    _books = [..._books, book];
    await _persist();
    return book;
  }

  /// Bu kitap zaten kitaplıkta mı? (Aynı kitabın iki kez eklenmesini önler.)
  bool contains({
    String? isbn,
    required String title,
    List<String> authors = const [],
  }) => findExisting(isbn: isbn, title: title, authors: authors) != null;

  /// Kitaplıktaki aynı kitabı bulur: ISBN'i ya da adı ve yazarı aynı olan.
  /// Yazarlardan biri bilinmiyorsa yalnızca ada bakılır.
  Book? findExisting({
    String? isbn,
    required String title,
    List<String> authors = const [],
  }) {
    final wantedTitle = _foldTitle(title);
    final wantedAuthors = authors.map(_foldAuthor).toSet();
    for (final b in _books) {
      if (isbn != null && b.isbn == isbn) return b;
      if (_foldTitle(b.title) != wantedTitle) continue;
      if (wantedAuthors.isEmpty ||
          b.authors.isEmpty ||
          b.authors.map(_foldAuthor).any(wantedAuthors.contains)) {
        return b;
      }
    }
    return null;
  }

  static String _foldTitle(String s) =>
      foldTurkish(s).trim().replaceAll(RegExp(r'\s+'), ' ');

  /// "J.R.R. Tolkien" ile "J. R. R. Tolkien" aynı yazardır.
  static String _foldAuthor(String s) =>
      foldTurkish(s).replaceAll(RegExp(r'[\s.,\-]+'), '');

  /// Okunan sayfayı günceller ve kaç sayfa ilerlendiğini döndürür.
  ///
  /// Durum da sayfaya göre güncellenir: okumaya başlanan "okunacak" kitap
  /// "okunuyor" olur, son sayfaya gelen kitap biter, son sayfadan geri
  /// dönülen kitap yeniden "okunuyor" olur.
  Future<int> updateProgress(String id, int page) async {
    final book = byId(id);
    if (book == null) return 0;
    final maxPage = book.pageCount > 0 ? book.pageCount : math.max(page, 0);
    final newPage = page.clamp(0, maxPage);
    final diff = newPage - book.currentPage;
    final finished = book.pageCount > 0 && newPage >= book.pageCount;

    var status = book.status;
    if (finished) {
      status = BookStatus.finished;
    } else if ((book.status == BookStatus.finished && book.pageCount > 0) ||
        (book.status == BookStatus.toRead && newPage > 0)) {
      status = BookStatus.reading;
    }
    final wasFinished = book.status == BookStatus.finished;
    _pageBeforeFinish.remove(id);

    _replace(
      book.copyWith(
        currentPage: newPage,
        status: status,
        finishedAt: finished && !wasFinished ? DateTime.now() : null,
        clearFinishedAt: status != BookStatus.finished,
      ),
    );
    await _persist();
    return diff > 0 ? diff : 0;
  }

  Future<void> setStatus(String id, BookStatus status) async {
    final book = byId(id);
    if (book == null || book.status == status) return;

    int? page;
    if (status == BookStatus.finished) {
      _pageBeforeFinish[id] = book.currentPage;
      if (book.pageCount > 0) page = book.pageCount;
    } else if (book.status == BookStatus.finished) {
      // Yeniden okunacak kitap son sayfada kalmaz.
      final before = _pageBeforeFinish.remove(id);
      if (book.pageCount > 0) page = before ?? 0;
    }
    _replace(
      book.copyWith(
        status: status,
        currentPage: page,
        finishedAt: status == BookStatus.finished ? DateTime.now() : null,
        clearFinishedAt: status != BookStatus.finished,
      ),
    );
    await _persist();
  }

  Future<void> updateDetails(String id, {String? title, int? pageCount}) async {
    final book = byId(id);
    if (book == null) return;
    _replace(
      book.copyWith(
        title: title,
        pageCount: pageCount,
        // Kaldığın sayfa toplamı aşamaz; bitmiş kitap hep son sayfadadır.
        currentPage:
            pageCount != null &&
                (pageCount < book.currentPage ||
                    book.status == BookStatus.finished)
            ? pageCount
            : null,
      ),
    );
    await _persist();
  }

  Future<void> remove(String id) async {
    _books = _books.where((b) => b.id != id).toList();
    await _persist();
  }

  void _replace(Book updated) {
    _books = [for (final b in _books) b.id == updated.id ? updated : b];
  }

  Future<void> _persist() async {
    notifyListeners();
    await _repository.saveBooks(_books);
  }
}
