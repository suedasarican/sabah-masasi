import 'package:flutter/foundation.dart';

import '../data/cups.dart';
import '../data/user_data_repository.dart';

/// Kullanıcının "bugünün fincanı" olarak seçtiği fincanı saklar.
class CupProvider extends ChangeNotifier {
  CupProvider(this._repository);

  final UserDataRepository _repository;
  CupStyle _selected = CupStyle.porcelain;

  CupStyle get selected => _selected;

  Future<void> load() async {
    _selected = CupStyle.tryParse(await _repository.loadCup()) ??
        CupStyle.porcelain;
    notifyListeners();
  }

  Future<void> select(CupStyle cup) async {
    _selected = cup;
    notifyListeners();
    await _repository.saveCup(cup.name);
  }

  /// Seçili fincan henüz (ya da artık) açık değilse porselen kullanılır.
  CupStyle effective(CupProgress progress) =>
      progress.isUnlocked(_selected) ? _selected : CupStyle.porcelain;
}
