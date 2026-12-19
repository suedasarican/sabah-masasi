import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/book.dart';

class BookSearchException implements Exception {
  const BookSearchException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Kitap arama servisi.
///
/// Önce Google Books API denenir. Anahtarsız kullanımın günlük kotası
/// paylaşımlı olduğu için dolabilir; bu durumda (veya servis yanıt
/// vermezse) otomatik olarak Open Library API'ye geçilir.
///
/// Google Books için kendi API anahtarınızı derleme sırasında verebilirsiniz:
///   flutter run --dart-define=GOOGLE_BOOKS_API_KEY=xxxx
class BookSearchService {
  BookSearchService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 12);
  static const _googleApiKey = String.fromEnvironment('GOOGLE_BOOKS_API_KEY');

  Future<List<BookSearchResult>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];

    try {
      final results = await _searchGoogle(q);
      if (results.isNotEmpty) return results;
    } on BookSearchException {
      // Google başarısız: yedek servise geç.
    }
    return _searchOpenLibrary(q);
  }

  Future<List<BookSearchResult>> _searchGoogle(String q) async {
    final uri = Uri.https('www.googleapis.com', '/books/v1/volumes', {
      'q': q,
      'maxResults': '20',
      'printType': 'books',
      if (_googleApiKey.isNotEmpty) 'key': _googleApiKey,
    });
    final body = await _get(uri);
    return parseGoogleBooks(body);
  }

  Future<List<BookSearchResult>> _searchOpenLibrary(String q) async {
    final uri = Uri.https('openlibrary.org', '/search.json', {
      'q': q,
      'limit': '20',
      'fields': 'title,author_name,number_of_pages_median,cover_i,isbn,first_publish_year',
    });
    final body = await _get(uri);
    return parseOpenLibrary(body);
  }

  Future<String> _get(Uri uri) async {
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on Exception {
      throw const BookSearchException(
        'Kitap servisine ulaşılamadı. İnternet bağlantını kontrol et.',
      );
    }
    if (response.statusCode != 200) {
      throw BookSearchException(
        'Arama başarısız oldu (kod ${response.statusCode}). Kitabı elle de ekleyebilirsin.',
      );
    }
    return utf8.decode(response.bodyBytes);
  }

  /// Google Books yanıtını modele çevirir.
  static List<BookSearchResult> parseGoogleBooks(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final items = json['items'] as List? ?? const [];
    return items.map((item) {
      final info = Map<String, dynamic>.from(
        (item as Map)['volumeInfo'] as Map? ?? const {},
      );
      final images = info['imageLinks'] as Map?;
      final identifiers = (info['industryIdentifiers'] as List? ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      String? isbn;
      for (final type in ['ISBN_13', 'ISBN_10']) {
        final match = identifiers.where((e) => e['type'] == type);
        if (match.isNotEmpty) {
          isbn = match.first['identifier'] as String?;
          break;
        }
      }
      return BookSearchResult(
        title: (info['title'] as String?)?.trim() ?? 'Adsız kitap',
        authors: (info['authors'] as List? ?? const []).cast<String>(),
        pageCount: (info['pageCount'] as num?)?.toInt() ?? 0,
        // Android, şifresiz http adreslerini varsayılan olarak engeller.
        thumbnailUrl: (images?['thumbnail'] as String?)?.replaceFirst(
          'http://',
          'https://',
        ),
        isbn: isbn,
        publishedDate: info['publishedDate'] as String?,
      );
    }).toList();
  }

  /// Open Library yanıtını modele çevirir.
  static List<BookSearchResult> parseOpenLibrary(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final docs = json['docs'] as List? ?? const [];
    return docs.map((d) {
      final doc = Map<String, dynamic>.from(d as Map);
      final cover = (doc['cover_i'] as num?)?.toInt();
      final isbns = (doc['isbn'] as List? ?? const []).cast<String>();
      return BookSearchResult(
        title: (doc['title'] as String?)?.trim() ?? 'Adsız kitap',
        authors: (doc['author_name'] as List? ?? const []).cast<String>(),
        pageCount: (doc['number_of_pages_median'] as num?)?.toInt() ?? 0,
        thumbnailUrl: cover == null
            ? null
            : 'https://covers.openlibrary.org/b/id/$cover-M.jpg',
        isbn: isbns.isEmpty ? null : isbns.first,
        publishedDate: doc['first_publish_year']?.toString(),
      );
    }).toList();
  }
}
