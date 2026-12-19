import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sabah_masasi/data/book_search_service.dart';

const _googleJson = '''
{"items":[{"volumeInfo":{"title":"Kürk Mantolu Madonna","authors":["Sabahattin Ali"],
"pageCount":160,"publishedDate":"1943-01-01",
"imageLinks":{"thumbnail":"http://books.google.com/x.jpg"},
"industryIdentifiers":[{"type":"ISBN_10","identifier":"975"},{"type":"ISBN_13","identifier":"9789753638029"}]}},
{"volumeInfo":{}}]}
''';

const _openLibraryJson = '''
{"docs":[{"title":"Tutunamayanlar","author_name":["Oğuz Atay"],"number_of_pages_median":724,
"cover_i":123,"isbn":["9789754700114"],"first_publish_year":1972}]}
''';

void main() {
  test('Google Books yanıtı ayrıştırılır', () {
    final r = BookSearchService.parseGoogleBooks(_googleJson);
    expect(r.length, 2);
    expect(r[0].title, 'Kürk Mantolu Madonna');
    expect(r[0].authors, ['Sabahattin Ali']);
    expect(r[0].pageCount, 160);
    expect(r[0].isbn, '9789753638029', reason: 'ISBN-13 tercih edilir');
    expect(r[0].thumbnailUrl, startsWith('https://'));
    expect(r[1].title, 'Adsız kitap');
  });

  test('Open Library yanıtı ayrıştırılır', () {
    final r = BookSearchService.parseOpenLibrary(_openLibraryJson).single;
    expect(r.title, 'Tutunamayanlar');
    expect(r.pageCount, 724);
    expect(r.thumbnailUrl, 'https://covers.openlibrary.org/b/id/123-M.jpg');
    expect(r.publishedDate, '1972');
  });

  test('Google kotası dolunca Open Library yedeğine geçilir', () async {
    final hosts = <String>[];
    final client = MockClient((request) async {
      hosts.add(request.url.host);
      if (request.url.host == 'www.googleapis.com') {
        return http.Response('{"error":{"code":429}}', 429);
      }
      return http.Response.bytes(utf8.encode(_openLibraryJson), 200);
    });
    final results = await BookSearchService(client: client).search('oğuz atay');
    expect(hosts, ['www.googleapis.com', 'openlibrary.org']);
    expect(results.single.title, 'Tutunamayanlar');
  });

  test('iki servis de başarısızsa anlaşılır bir hata verilir', () async {
    final client = MockClient((_) async => http.Response('', 503));
    expect(
      () => BookSearchService(client: client).search('x y'),
      throwsA(isA<BookSearchException>()),
    );
  });

  test('boş arama istek atmaz', () async {
    var called = false;
    final client = MockClient((_) async {
      called = true;
      return http.Response('{}', 200);
    });
    expect(await BookSearchService(client: client).search('   '), isEmpty);
    expect(called, isFalse);
  });
}
