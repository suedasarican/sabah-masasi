import '../core/text_utils.dart';

enum BookStatus {
  toRead('Okunacak'),
  reading('Okunuyor'),
  finished('Bitti');

  const BookStatus(this.label);
  final String label;
}

/// Kitaplıktaki bir kitap ve okuma ilerlemesi.
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.authors,
    required this.status,
    required this.addedAt,
    this.pageCount = 0,
    this.currentPage = 0,
    this.thumbnailUrl,
    this.isbn,
    this.finishedAt,
  });

  final String id;
  final String title;
  final List<String> authors;
  final BookStatus status;
  final DateTime addedAt;
  final int pageCount;
  final int currentPage;
  final String? thumbnailUrl;
  final String? isbn;
  final DateTime? finishedAt;

  String get authorLine =>
      authors.isEmpty ? 'Yazar bilinmiyor' : authors.join(', ');

  /// 0.0 - 1.0 arası okuma ilerlemesi.
  double get progress {
    if (status == BookStatus.finished) return 1;
    if (pageCount <= 0) return 0;
    return (currentPage / pageCount).clamp(0.0, 1.0);
  }

  Book copyWith({
    String? title,
    List<String>? authors,
    BookStatus? status,
    int? pageCount,
    int? currentPage,
    String? thumbnailUrl,
    DateTime? finishedAt,
    bool clearFinishedAt = false,
  }) => Book(
    id: id,
    title: title ?? this.title,
    authors: authors ?? this.authors,
    status: status ?? this.status,
    addedAt: addedAt,
    pageCount: pageCount ?? this.pageCount,
    currentPage: currentPage ?? this.currentPage,
    thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    isbn: isbn,
    finishedAt: clearFinishedAt ? null : (finishedAt ?? this.finishedAt),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'authors': authors,
    'status': status.name,
    'addedAt': addedAt.toIso8601String(),
    'pageCount': pageCount,
    'currentPage': currentPage,
    'thumbnailUrl': thumbnailUrl,
    'isbn': isbn,
    'finishedAt': finishedAt?.toIso8601String(),
  };

  factory Book.fromJson(Map<String, dynamic> json) => Book(
    id: json['id'] as String,
    title: json['title'] as String,
    authors: (json['authors'] as List? ?? const []).cast<String>(),
    status: BookStatus.values.byName(json['status'] as String),
    addedAt: DateTime.parse(json['addedAt'] as String),
    pageCount: (json['pageCount'] as num?)?.toInt() ?? 0,
    currentPage: (json['currentPage'] as num?)?.toInt() ?? 0,
    thumbnailUrl: json['thumbnailUrl'] as String?,
    isbn: json['isbn'] as String?,
    finishedAt: json['finishedAt'] == null
        ? null
        : DateTime.parse(json['finishedAt'] as String),
  );
}

/// Kitap arama servisinden dönen, henüz kitaplığa eklenmemiş sonuç.
class BookSearchResult {
  const BookSearchResult({
    required this.title,
    required this.authors,
    this.pageCount = 0,
    this.thumbnailUrl,
    this.isbn,
    this.publishedDate,
  });

  final String title;
  final List<String> authors;
  final int pageCount;
  final String? thumbnailUrl;
  final String? isbn;
  final String? publishedDate;
}

/// [books] içinde aynı kitabı bulur: ISBN'i ya da adı ve yazarı aynı olan.
/// Yazarlardan biri bilinmiyorsa yalnızca ada bakılır.
Book? findSameBook(
  Iterable<Book> books, {
  String? isbn,
  required String title,
  List<String> authors = const [],
}) {
  final wantedTitle = _foldTitle(title);
  final wantedAuthors = authors.map(_foldAuthor).toSet();
  for (final b in books) {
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

String _foldTitle(String s) =>
    foldTurkish(s).trim().replaceAll(RegExp(r'\s+'), ' ');

/// "J.R.R. Tolkien" ile "J. R. R. Tolkien" aynı yazardır.
String _foldAuthor(String s) =>
    foldTurkish(s).replaceAll(RegExp(r'[\s.,\-]+'), '');
