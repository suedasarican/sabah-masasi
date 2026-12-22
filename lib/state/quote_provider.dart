import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/user_data_repository.dart';
import '../models/quote.dart';

/// Alıntı defterini yönetir. Alıntılar yalnızca bu cihazda saklanır.
class QuoteProvider extends ChangeNotifier {
  QuoteProvider(this._repository);

  final UserDataRepository _repository;
  List<Quote> _quotes = [];

  /// En yeni alıntı en üstte.
  List<Quote> get quotes => List.unmodifiable(
    [..._quotes]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );

  /// Alıntısı olan kitapların adları, alfabetik.
  List<String> get bookTitles =>
      (_quotes.map((q) => q.bookTitle).toSet().toList()..sort());

  List<Quote> forBook(String title) =>
      quotes.where((q) => q.bookTitle == title).toList();

  Future<void> load() async {
    _quotes = await _repository.loadQuotes();
    notifyListeners();
  }

  /// Metin boşsa hiçbir şey kaydedilmez ve null döner.
  Future<Quote?> add({
    required String text,
    required String bookTitle,
    String author = '',
    String? bookId,
    int? page,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return null;
    final quote = Quote(
      id: const Uuid().v4(),
      text: clean,
      bookTitle: bookTitle.trim(),
      author: author.trim(),
      bookId: bookId,
      // Sıfır ya da eksi sayfa anlamsız; kaydetmeyiz.
      page: page != null && page > 0 ? page : null,
      createdAt: DateTime.now(),
    );
    _quotes = [..._quotes, quote];
    notifyListeners();
    await _repository.saveQuotes(_quotes);
    return quote;
  }

  Future<void> remove(String id) async {
    _quotes = _quotes.where((q) => q.id != id).toList();
    notifyListeners();
    await _repository.saveQuotes(_quotes);
  }
}
