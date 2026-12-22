/// Okunan bir kitaptan saklanan alıntı.
class Quote {
  const Quote({
    required this.id,
    required this.text,
    required this.bookTitle,
    required this.createdAt,
    this.author = '',
    this.bookId,
    this.page,
  });

  final String id;
  final String text;
  final String bookTitle;
  final String author;

  /// Kitaplıktaki kitabın kimliği; kitap sonradan silinse de alıntı kalır.
  final String? bookId;
  final int? page;
  final DateTime createdAt;

  /// "Kitap · s. 42" biçiminde kaynak satırı.
  String get source => page == null ? bookTitle : '$bookTitle · s. $page';

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'bookTitle': bookTitle,
    'author': author,
    'bookId': bookId,
    'page': page,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Quote.fromJson(Map<String, dynamic> json) => Quote(
    id: json['id'] as String,
    text: json['text'] as String,
    bookTitle: json['bookTitle'] as String? ?? '',
    author: json['author'] as String? ?? '',
    bookId: json['bookId'] as String?,
    page: (json['page'] as num?)?.toInt(),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
