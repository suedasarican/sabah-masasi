import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/social.dart';

class SocialException implements Exception {
  const SocialException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Sosyal alanın sözleşmesi. Ekranlar yalnızca bunu bilir; testlerde
/// sahte Firestore ile çalıştırılır.
abstract interface class SocialRepository {
  Stream<List<Group>> watchGroups();
  Stream<Group?> watchGroup(String groupId);
  Future<Group> createGroup(String name);
  Future<Group> joinGroup(String code);

  /// Gruptan ayrılır; kullanıcının skorları ve okuma ilerlemesi silinir.
  /// [removeContent] true ise notları, mesajları ve bulduğu kelimeler de
  /// silinir (hesap silmede).
  Future<void> leaveGroup(String groupId, {bool removeContent = false});

  /// Hesap silinirken: tüm gruplardan ayrılır ve kullanıcının grup verisini
  /// (skor, ilerleme, not, mesaj) siler.
  Future<void> leaveAllGroups();

  /// Kullanıcının avatarını kaydeder ve tüm gruplarında günceller.
  Future<void> setAvatar(String code);

  /// Bugünün sonucunu kullanıcının tüm gruplarına yazar.
  Future<void> shareScore(DailyScore score);
  Stream<List<DailyScore>> watchScores(String groupId, String day);

  Future<void> setBook(String groupId, ClubBook book);
  Future<void> updateProgress(String groupId, int page);
  Stream<List<ClubProgress>> watchProgress(String groupId);
  Future<void> addNote(
    String groupId, {
    required String text,
    required int page,
  });
  Stream<List<ClubNote>> watchNotes(String groupId);

  Future<void> sendMessage(String groupId, String text);
  Future<void> deleteMessage(String groupId, String messageId);

  /// Ortak bulmacada kelimeyi kullanıcının adına işaretler. Başkası daha
  /// önce bulduysa onunki kalır.
  Future<void> claimWord(
    String groupId, {
    required int round,
    required int word,
  });

  /// Turda bulunan kelimeler: kelime sırası → bulanın uid'i.
  Stream<Map<int, String>> watchFoundWords(String groupId, int round);

  /// Biten turdan sonra yeni bulmacaya geçer.
  Future<void> startNextRound(String groupId, int finishedRound);

  /// Son 100 mesaj, en yenisi başta.
  Stream<List<ChatMessage>> watchMessages(String groupId);
}

/// Cloud Firestore uygulaması.
///
/// Şema:
/// - `groups/{id}`: name, code, ownerId, memberIds[], members{uid: ad},
///   avatars{uid: kod}, gameRound, book
/// - `groups/{id}/scores/{gün_uid}`: DailyScore
/// - `groups/{id}/progress/{uid}`: name, page
/// - `groups/{id}/notes/{otomatik}`: uid, name, text, page, createdAt
/// - `groups/{id}/messages/{otomatik}`: uid, name, text, createdAt (sunucu saati)
/// - `groups/{id}/finds/{tur_kelime}`: uid, round, word
/// - `invites/{kod}`: groupId (gruba üye olmayan biri kodla grubu bulabilsin
///   diye; grubun kendisini okuyamaz)
class FirestoreSocialRepository implements SocialRepository {
  FirestoreSocialRepository(this._db, this._me, {Random? random})
    : _random = random ?? Random.secure();

  final FirebaseFirestore _db;
  final AppUser _me;
  final Random _random;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _db.collection('groups');

  /// Karışmaması için 0/O, 1/I gibi benzer karakterler yok.
  static const _codeChars = 'ABCDEFGHJKLMNPRSTUVYZ23456789';

  String _newCode() => List.generate(
    6,
    (_) => _codeChars[_random.nextInt(_codeChars.length)],
  ).join();

  @override
  Stream<List<Group>> watchGroups() => _groups
      .where('memberIds', arrayContains: _me.id)
      .snapshots()
      .map(
        (q) =>
            q.docs.map((d) => Group.fromMap(d.id, d.data())).toList()
              ..sort((a, b) => a.name.compareTo(b.name)),
      );

  @override
  Stream<Group?> watchGroup(String groupId) => _groups
      .doc(groupId)
      .snapshots()
      .map((d) => d.exists ? Group.fromMap(d.id, d.data()!) : null);

  @override
  Future<Group> createGroup(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const SocialException('Gruba bir ad ver.');
    var code = _newCode();
    for (var i = 0; i < 5; i++) {
      if (!(await _db.collection('invites').doc(code).get()).exists) break;
      code = _newCode();
    }
    final avatar = await _savedAvatar();
    final ref = _groups.doc();
    final data = {
      'name': trimmed,
      'code': code,
      'ownerId': _me.id,
      'memberIds': [_me.id],
      'members': {_me.id: _me.name},
      if (avatar != null) 'avatars': {_me.id: avatar},
      'book': null,
      'createdAt': DateTime.now().toIso8601String(),
    };
    final batch = _db.batch()
      ..set(ref, data)
      ..set(_db.collection('invites').doc(code), {'groupId': ref.id});
    await batch.commit();
    return Group.fromMap(ref.id, data);
  }

  @override
  Future<Group> joinGroup(String code) async {
    final normalized = code.trim().toUpperCase();
    final invite = await _db.collection('invites').doc(normalized).get();
    final groupId = invite.data()?['groupId'] as String?;
    if (groupId == null) {
      throw const SocialException('Bu kodla bir grup bulunamadı.');
    }
    await _groups.doc(groupId).update({
      'memberIds': FieldValue.arrayUnion([_me.id]),
      'members.${_me.id}': _me.name,
    });
    final avatar = await _savedAvatar();
    if (avatar != null) {
      try {
        await _groups.doc(groupId).update({'avatars.${_me.id}': avatar});
      } on FirebaseException {
        // Avatar yazılamasa da katılma geçerlidir; otomatik avatar görünür.
      }
    }
    final doc = await _groups.doc(groupId).get();
    return Group.fromMap(doc.id, doc.data()!);
  }

  @override
  Future<void> leaveGroup(String groupId, {bool removeContent = false}) async {
    final ref = _groups.doc(groupId);
    final doc = await ref.get();
    final data = doc.data();
    if (data == null) return;
    final memberIds = List<String>.from(data['memberIds'] as List);
    if (memberIds.length <= 1) {
      // Son üye çıkınca grup tüm alt koleksiyonları ve davet koduyla silinir
      // (Firestore bir belgeyi silince alt koleksiyonlarını silmez).
      for (final sub in const [
        'scores',
        'progress',
        'notes',
        'messages',
        'finds',
      ]) {
        await _deleteAll(ref.collection(sub));
      }
      await _db.collection('invites').doc(data['code'] as String).delete();
      await ref.delete();
      return;
    }
    // Üyelik bitmeden kendi verisini sil (kurallar yalnızca üyeye izin verir).
    await _deleteAll(ref.collection('scores').where('uid', isEqualTo: _me.id));
    await ref.collection('progress').doc(_me.id).delete();
    if (removeContent) {
      for (final sub in const ['notes', 'messages', 'finds']) {
        await _deleteAll(ref.collection(sub).where('uid', isEqualTo: _me.id));
      }
    }
    await ref.update({
      'memberIds': FieldValue.arrayRemove([_me.id]),
      'members.${_me.id}': FieldValue.delete(),
      if ((data['avatars'] as Map?)?.containsKey(_me.id) ?? false)
        'avatars.${_me.id}': FieldValue.delete(),
      // Kurucu ayrılırsa grup sahipsiz kalmasın.
      if (data['ownerId'] == _me.id)
        'ownerId': memberIds.firstWhere((id) => id != _me.id),
    });
  }

  @override
  Future<void> leaveAllGroups() async {
    final groups = await _groups
        .where('memberIds', arrayContains: _me.id)
        .get();
    for (final g in groups.docs) {
      await leaveGroup(g.id, removeContent: true);
    }
  }

  Future<void> _deleteAll(Query<Map<String, dynamic>> query) async {
    final docs = (await query.get()).docs;
    // Bir toplu yazma en fazla 500 işlem alır; sohbet bunu aşabilir.
    for (var i = 0; i < docs.length; i += 400) {
      final batch = _db.batch();
      for (final d in docs.skip(i).take(400)) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
  }

  DocumentReference<Map<String, dynamic>> get _profile =>
      _db.collection('users').doc(_me.id);

  /// Profildeki seçim; sonradan girilen gruplara da taşınır.
  Future<String?> _savedAvatar() async =>
      (await _profile.get()).data()?['avatar'] as String?;

  @override
  Future<void> setAvatar(String code) async {
    final groups = await _groups
        .where('memberIds', arrayContains: _me.id)
        .get();
    final batch = _db.batch()
      ..set(_profile, {'avatar': code}, SetOptions(merge: true));
    for (final g in groups.docs) {
      batch.update(g.reference, {'avatars.${_me.id}': code});
    }
    await batch.commit();
  }

  @override
  Future<void> shareScore(DailyScore score) async {
    final groups = await _groups
        .where('memberIds', arrayContains: _me.id)
        .get();
    if (groups.docs.isEmpty) return;
    final batch = _db.batch();
    for (final g in groups.docs) {
      batch.set(
        g.reference.collection('scores').doc('${score.day}_${_me.id}'),
        score.toMap(),
      );
    }
    await batch.commit();
  }

  @override
  Stream<List<DailyScore>> watchScores(String groupId, String day) => _groups
      .doc(groupId)
      .collection('scores')
      .where('day', isEqualTo: day)
      .snapshots()
      .map(
        (q) =>
            q.docs.map((d) => DailyScore.fromMap(d.data())).toList()
              ..sort(DailyScore.compare),
      );

  @override
  Future<void> setBook(String groupId, ClubBook book) async {
    if (book.title.trim().isEmpty) {
      throw const SocialException('Kitabın adını yaz.');
    }
    await _groups.doc(groupId).update({'book': book.toMap()});
    // Yeni kitapta herkes baştan başlar.
    final progress = await _groups.doc(groupId).collection('progress').get();
    final batch = _db.batch();
    for (final p in progress.docs) {
      batch.delete(p.reference);
    }
    await batch.commit();
  }

  @override
  Future<void> updateProgress(String groupId, int page) => _groups
      .doc(groupId)
      .collection('progress')
      .doc(_me.id)
      .set({'name': _me.name, 'page': max(0, page)});

  @override
  Stream<List<ClubProgress>> watchProgress(String groupId) => _groups
      .doc(groupId)
      .collection('progress')
      .snapshots()
      .map(
        (q) =>
            q.docs.map((d) => ClubProgress.fromMap(d.id, d.data())).toList()
              ..sort((a, b) => b.page.compareTo(a.page)),
      );

  @override
  Future<void> addNote(
    String groupId, {
    required String text,
    required int page,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _groups.doc(groupId).collection('notes').add({
      'uid': _me.id,
      'name': _me.name,
      'text': trimmed,
      'page': max(0, page),
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  @override
  Stream<List<ClubNote>> watchNotes(String groupId) => _groups
      .doc(groupId)
      .collection('notes')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map((q) => q.docs.map((d) => ClubNote.fromMap(d.id, d.data())).toList());

  CollectionReference<Map<String, dynamic>> _messages(String groupId) =>
      _groups.doc(groupId).collection('messages');

  @override
  Future<void> sendMessage(String groupId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _messages(groupId).add({
      'uid': _me.id,
      'name': _me.name,
      'text': trimmed,
      // Telefon saatleri farklı olabilir; sıra sunucu saatine göre.
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteMessage(String groupId, String messageId) =>
      _messages(groupId).doc(messageId).delete();

  @override
  Stream<List<ChatMessage>> watchMessages(String groupId) => _messages(groupId)
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map(
        (q) => q.docs.map((d) => ChatMessage.fromMap(d.id, d.data())).toList(),
      );

  CollectionReference<Map<String, dynamic>> _finds(String groupId) =>
      _groups.doc(groupId).collection('finds');

  @override
  Future<void> claimWord(
    String groupId, {
    required int round,
    required int word,
  }) {
    final ref = _finds(groupId).doc('${round}_$word');
    return _db.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) return;
      tx.set(ref, {'uid': _me.id, 'round': round, 'word': word});
    });
  }

  @override
  Stream<Map<int, String>> watchFoundWords(String groupId, int round) =>
      _finds(groupId)
          .where('round', isEqualTo: round)
          .snapshots()
          .map(
            (q) => {
              for (final d in q.docs)
                (d.data()['word'] as num).toInt(): d.data()['uid'] as String,
            },
          );

  // Artırmak yerine sayıyı yazar: iki kişi aynı anda basarsa tur atlanmaz.
  @override
  Future<void> startNextRound(String groupId, int finishedRound) =>
      _groups.doc(groupId).update({'gameRound': finishedRound + 1});
}
