import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/text_utils.dart';
import '../data/journal_photos.dart';
import '../data/user_data_repository.dart';
import '../models/daily_plan.dart';
import '../models/journal_entry.dart';

/// Serbest yazım günlüğünü yönetir. Günlük kayıtları yalnızca bu cihazda,
/// kullanıcının kendi alanında saklanır.
class JournalProvider extends ChangeNotifier {
  JournalProvider(this._repository, this.photos);

  final UserDataRepository _repository;
  final PhotoStore photos;
  List<JournalEntry> _entries = [];
  bool _loaded = false;
  final Map<String, DailyPlan> _answers = {};

  /// Günün sorusunun cevaplandığı günler ("yyyy-MM-dd" → plan).
  Map<String, DailyPlan> get answers => Map.unmodifiable(_answers);

  /// Seansta verilen cevabı deftere işler. Bugünün planı ekranda zaten
  /// canlı izlendiği için dinleyicilere haber verilmez.
  void rememberAnswer(DailyPlan plan) {
    if (plan.answer.trim().isEmpty) {
      _answers.remove(plan.day);
    } else {
      _answers[plan.day] = plan;
    }
  }

  /// Yeni sayfa ve seansın Soğuma aşaması için taslak anahtarları.
  /// Düzenlenen sayfanın taslağı kendi kimliğiyle saklanır.
  static const newDraft = 'new';
  static const sessionDraft = 'cooldown';

  bool get loaded => _loaded;

  /// En yeni kayıt en üstte.
  List<JournalEntry> get entries => List.unmodifiable(
    [..._entries]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );

  /// Etiketler, en çok kullanılandan başlayarak.
  List<String> get tags {
    final counts = <String, int>{};
    for (final t in _entries.expand((e) => e.tags)) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
    return counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  }

  JournalEntry? byId(String id) {
    for (final e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  Future<void> load() async {
    _entries = await _repository.loadJournal();
    (await _repository.loadPlans()).forEach(rememberAnswer);
    // Soğuma aşamasında yazarken uygulama kapandıysa yazı günlüğe eklenir.
    final lost = await loadDraft(sessionDraft);
    if (lost != null) {
      _entries = [..._entries, lost.copyWith(id: const Uuid().v4())];
      await _repository.saveJournal(_entries);
      await clearDraft(sessionDraft);
    }
    _loaded = true;
    notifyListeners();
  }

  Future<JournalEntry> add({
    required String text,
    String title = '',
    Mood? mood,
    List<Feeling> feelings = const [],
    List<String> tags = const [],
    List<String> photos = const [],
    bool favorite = false,
    bool fromSession = false,
    String? prompt,
  }) async {
    final entry = JournalEntry(
      id: const Uuid().v4(),
      createdAt: DateTime.now(),
      title: title.trim(),
      text: text.trim(),
      mood: mood,
      feelings: feelings,
      tags: tags,
      photos: photos,
      favorite: favorite,
      fromSession: fromSession,
      prompt: prompt,
    );
    _entries = [..._entries, entry];
    await _persist();
    return entry;
  }

  /// Aynı kimlikli sayfayı değiştirir; çıkarılan fotoğrafları siler.
  Future<void> update(JournalEntry entry) async {
    final old = byId(entry.id);
    if (old == null) return;
    _entries = [for (final e in _entries) e.id == entry.id ? entry : e];
    await _persist();
    for (final p in old.photos.where((p) => !entry.photos.contains(p))) {
      await photos.delete(p);
    }
  }

  Future<void> toggleFavorite(String id) async {
    final entry = byId(id);
    if (entry != null) {
      await update(entry.copyWith(favorite: !entry.favorite));
    }
  }

  Future<void> remove(String id) async {
    final entry = byId(id);
    if (entry == null) return;
    _entries = _entries.where((e) => e.id != id).toList();
    await _persist();
    await clearDraft(id);
    for (final p in entry.photos) {
      await photos.delete(p);
    }
  }

  /// Aramaya ve seçilen duyguya/etikete uyan sayfalar.
  List<JournalEntry> search({String query = '', String? mood, String? tag}) {
    final words = foldTurkish(query.replaceAll('#', ' '))
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty);
    return entries.where((e) {
      if (mood != null && !e.moodLabels.any((m) => m.label == mood)) {
        return false;
      }
      if (tag != null && !e.tags.contains(tag)) return false;
      final haystack = foldTurkish(
        [
          e.title,
          e.text,
          ...e.tags,
          for (final m in e.moodLabels) m.label,
        ].join(' '),
      );
      return words.every(haystack.contains);
    }).toList();
  }

  /// O gün Odaklanma aşamasında cevaplanan günün sorusu; cevap yoksa null.
  Future<DailyPlan?> answeredPlan(String day) async {
    final plan = await _repository.loadPlan(day);
    return plan == null || plan.answer.trim().isEmpty ? null : plan;
  }

  // Taslaklar: yazılanlar kaydedilmeden uygulama kapanırsa kaybolmasın.

  Future<JournalEntry?> loadDraft(String key) async {
    final json = await _repository.loadJournalDraft(key);
    return json == null ? null : JournalEntry.fromJson(json);
  }

  Future<void> saveDraft(String key, JournalEntry draft) => draft.isBlank
      ? clearDraft(key)
      : _repository.saveJournalDraft(key, draft.toJson());

  Future<void> clearDraft(String key) =>
      _repository.saveJournalDraft(key, null);

  // Yedek: fotoğraflar dahil tek bir JSON dosyası.

  static const _backupType = 'sabah_masasi.journal';

  Future<Uint8List> exportBackup() async {
    final images = <String, String>{};
    for (final name in _entries.expand((e) => e.photos)) {
      final bytes = await photos.read(name);
      if (bytes != null) images[name] = base64Encode(bytes);
    }
    return utf8.encode(
      jsonEncode({
        'type': _backupType,
        'version': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'entries': [for (final e in _entries) e.toJson()],
        'photos': images,
      }),
    );
  }

  /// Yedekteki sayfalardan günlükte olmayanları ekler ve sayısını döndürür.
  /// Mevcut sayfalara dokunmaz. Dosya yedek değilse [FormatException] atar.
  Future<int> importBackup(Uint8List bytes) async {
    final List<JournalEntry> incoming;
    final Map<String, Uint8List> images;
    try {
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      if (json['type'] != _backupType) throw const FormatException();
      incoming = [
        for (final e in json['entries'] as List)
          JournalEntry.fromJson(Map<String, dynamic>.from(e as Map)),
      ];
      images = {
        for (final e in (json['photos'] as Map? ?? const {}).entries)
          e.key as String: base64Decode(e.value as String),
      };
    } catch (_) {
      throw const FormatException('Bu dosya bir günlük yedeği değil.');
    }

    final known = {for (final e in _entries) e.id};
    final added = <JournalEntry>[];
    for (final e in incoming) {
      if (!known.add(e.id)) continue;
      // Dosya adları yedekten alınmaz; fotoğraflar yeni adla saklanır.
      final names = <String>[];
      for (final p in e.photos) {
        final image = images[p];
        if (image != null) names.add(await photos.save(image));
      }
      added.add(e.copyWith(photos: names));
    }
    if (added.isNotEmpty) {
      _entries = [..._entries, ...added];
      await _persist();
    }
    return added.length;
  }

  Future<void> _persist() async {
    notifyListeners();
    await _repository.saveJournal(_entries);
  }
}
