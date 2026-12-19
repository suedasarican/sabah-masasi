import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/user_data_repository.dart';
import '../models/journal_entry.dart';

/// Serbest yazım günlüğünü yönetir. Günlük kayıtları yalnızca bu cihazda,
/// kullanıcının kendi alanında saklanır.
class JournalProvider extends ChangeNotifier {
  JournalProvider(this._repository);

  final UserDataRepository _repository;
  List<JournalEntry> _entries = [];

  /// En yeni kayıt en üstte.
  List<JournalEntry> get entries => List.unmodifiable(
    [..._entries]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );

  Future<void> load() async {
    _entries = await _repository.loadJournal();
    notifyListeners();
  }

  Future<JournalEntry> add({
    required String text,
    required Mood mood,
    String? prompt,
  }) async {
    final entry = JournalEntry(
      id: const Uuid().v4(),
      createdAt: DateTime.now(),
      text: text.trim(),
      mood: mood,
      prompt: prompt,
    );
    _entries = [..._entries, entry];
    notifyListeners();
    await _repository.saveJournal(_entries);
    return entry;
  }

  Future<void> remove(String id) async {
    _entries = _entries.where((e) => e.id != id).toList();
    notifyListeners();
    await _repository.saveJournal(_entries);
  }
}
