import '../models/book.dart';
import '../models/daily_plan.dart';
import '../models/journal_entry.dart';
import '../models/quote.dart';
import '../models/session.dart';
import 'local_store.dart';

/// Kullanıcıya ait verilerin (kitaplar, günlük, planlar, seanslar)
/// saklanma sözleşmesi.
abstract interface class UserDataRepository {
  Future<List<Book>> loadBooks();
  Future<void> saveBooks(List<Book> books);

  Future<List<JournalEntry>> loadJournal();
  Future<void> saveJournal(List<JournalEntry> entries);

  /// Kaydedilmemiş günlük sayfası; null yazmak taslağı siler.
  Future<Map<String, dynamic>?> loadJournalDraft(String key);
  Future<void> saveJournalDraft(String key, Map<String, dynamic>? draft);

  /// Günlük kilidinin ayarı; null yazmak kilidi kaldırır.
  Future<Map<String, dynamic>?> loadJournalLock();
  Future<void> saveJournalLock(Map<String, dynamic>? config);

  Future<DailyPlan?> loadPlan(String day);
  Future<List<DailyPlan>> loadPlans();
  Future<void> savePlan(DailyPlan plan);

  Future<List<SessionRecord>> loadSessions();
  Future<void> saveSessions(List<SessionRecord> sessions);

  Future<List<Quote>> loadQuotes();
  Future<void> saveQuotes(List<Quote> quotes);

  /// Kahve köşesinde seçilen fincanın adı (yoksa null).
  Future<String?> loadCup();
  Future<void> saveCup(String cup);
}

/// Verileri kullanıcı kimliğine göre ayrılmış anahtarlarla cihazda saklar.
/// Aynı cihazda birden fazla hesap açılsa bile veriler karışmaz.
class LocalUserDataRepository implements UserDataRepository {
  LocalUserDataRepository(this._store, this.userId);

  final LocalStore _store;
  final String userId;

  String _key(String name) => 'u.$userId.$name';

  @override
  Future<List<Book>> loadBooks() async =>
      _store.readList(_key('books')).map(Book.fromJson).toList();

  @override
  Future<void> saveBooks(List<Book> books) =>
      _store.writeJson(_key('books'), books.map((b) => b.toJson()).toList());

  @override
  Future<List<JournalEntry>> loadJournal() async =>
      _store.readList(_key('journal')).map(JournalEntry.fromJson).toList();

  @override
  Future<void> saveJournal(List<JournalEntry> entries) => _store.writeJson(
    _key('journal'),
    entries.map((e) => e.toJson()).toList(),
  );

  Future<void> _writeOrRemove(String key, Map<String, dynamic>? value) =>
      value == null ? _store.remove(key) : _store.writeJson(key, value);

  @override
  Future<Map<String, dynamic>?> loadJournalDraft(String key) async =>
      _store.readMap(_key('journalDraft.$key'));

  @override
  Future<void> saveJournalDraft(String key, Map<String, dynamic>? draft) =>
      _writeOrRemove(_key('journalDraft.$key'), draft);

  @override
  Future<Map<String, dynamic>?> loadJournalLock() async =>
      _store.readMap(_key('journalLock'));

  @override
  Future<void> saveJournalLock(Map<String, dynamic>? config) =>
      _writeOrRemove(_key('journalLock'), config);

  @override
  Future<DailyPlan?> loadPlan(String day) async {
    final json = _store.readMap(_key('plan.$day'));
    return json == null ? null : DailyPlan.fromJson(json);
  }

  @override
  Future<List<DailyPlan>> loadPlans() async => [
    for (final key in _store.keysWithPrefix(_key('plan.')).toList())
      DailyPlan.fromJson(_store.readMap(key)!),
  ];

  @override
  Future<void> savePlan(DailyPlan plan) =>
      _store.writeJson(_key('plan.${plan.day}'), plan.toJson());

  @override
  Future<List<SessionRecord>> loadSessions() async =>
      _store.readList(_key('sessions')).map(SessionRecord.fromJson).toList();

  @override
  Future<void> saveSessions(List<SessionRecord> sessions) => _store.writeJson(
    _key('sessions'),
    sessions.map((s) => s.toJson()).toList(),
  );

  @override
  Future<List<Quote>> loadQuotes() async =>
      _store.readList(_key('quotes')).map(Quote.fromJson).toList();

  @override
  Future<void> saveQuotes(List<Quote> quotes) => _store.writeJson(
    _key('quotes'),
    quotes.map((q) => q.toJson()).toList(),
  );

  @override
  Future<String?> loadCup() async => _store.readString(_key('cup'));

  @override
  Future<void> saveCup(String cup) => _store.writeString(_key('cup'), cup);
}
