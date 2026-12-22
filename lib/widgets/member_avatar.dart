import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

// Seçimler Firestore'da liste sırasıyla saklanır ("2.1.3"). Bu yüzden üç
// listenin de sırası değişmemeli; yeni seçenekler yalnızca sona eklenir.
const avatarAnimals = [
  '🦊', '🐻', '🐼', '🐱', '🐰', '🦉', '🐸', '🐨', '🐯', '🦁', //
  '🐧', '🐢', '🦔', '🐙', '🦋', '🐝', '🐳', '🦄', '🐮', '🐷',
  '🐶', '🐥', '🐵', '🐭', '🐹', '🐞', '🦕', '🐣', '🦒', '🐬',
];

const avatarColors = [
  Color(0xFFF3C9B5),
  Color(0xFFDDE6D9),
  Color(0xFFF2DDA4),
  Color(0xFFCFDDE8),
  Color(0xFFE3D3E8),
  Color(0xFFF0CDD0),
  Color(0xFFD5E3DF),
  Color(0xFFFBF8F2),
];

/// İlk seçenek "süs yok".
const avatarCharms = [
  '', '🎀', '👑', '🌸', '🎩', '⭐', '🍓', '❤️', '🍀', '☕', '🌙', '🥐', //
];

/// Üyenin görünümü: hayvan, arka plan rengi ve küçük bir süs.
@immutable
class Avatar {
  const Avatar(this.animal, this.color, [this.charm = 0]);

  /// Listelerdeki sıra numaraları.
  final int animal;
  final int color;
  final int charm;

  String get code => '$animal.$color.$charm';

  /// Kaydedilmiş seçimi okur; bozuk ya da bilinmeyen değerde null döner.
  static Avatar? tryParse(String? code) {
    final parts = code?.split('.').map(int.tryParse).toList();
    if (parts == null || parts.length != 3) return null;
    bool valid(int? i, List<Object> list) =>
        i != null && i >= 0 && i < list.length;
    if (!valid(parts[0], avatarAnimals) ||
        !valid(parts[1], avatarColors) ||
        !valid(parts[2], avatarCharms)) {
      return null;
    }
    return Avatar(parts[0]!, parts[1]!, parts[2]!);
  }

  Avatar copyWith({int? animal, int? color, int? charm}) =>
      Avatar(animal ?? this.animal, color ?? this.color, charm ?? this.charm);

  @override
  bool operator ==(Object other) => other is Avatar && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

/// Kimlikten üretilen sayı. `hashCode` web ile telefonda farklı olabildiği
/// için kullanılmaz; herkes aynı kişiyi aynı avatarla görmeli.
int _seed(String uid) =>
    uid.codeUnits.fold(7, (h, c) => (h * 31 + c) % 1000003);

Avatar _automatic(int animal) => Avatar(animal, animal % avatarColors.length);

/// Tek kişinin avatarı (ör. gruptan ayrılmış birinin eski mesajı).
Avatar avatarFor(String uid) => _automatic(_seed(uid) % avatarAnimals.length);

/// Gruptaki herkesin avatarı: seçtiyse [chosen] içindeki, seçmediyse
/// kimsenin kullanmadığı bir hayvan. [uids] katılma sırasındadır; böylece
/// yeni biri gelince eskilerin otomatik avatarı değişmez.
Map<String, Avatar> groupAvatars(
  Iterable<String> uids, [
  Map<String, String> chosen = const {},
]) {
  final result = <String, Avatar>{
    for (final uid in uids) uid: ?Avatar.tryParse(chosen[uid]),
  };
  final used = {for (final a in result.values) a.animal};
  for (final uid in uids) {
    if (result.containsKey(uid)) continue;
    var i = _seed(uid) % avatarAnimals.length;
    while (used.contains(i) && used.length < avatarAnimals.length) {
      i = (i + 1) % avatarAnimals.length;
    }
    used.add(i);
    result[uid] = _automatic(i);
  }
  return result;
}

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.avatar,
    this.size = 36,
    this.highlighted = false,
  });

  final Avatar avatar;
  final double size;

  /// Kullanıcının kendi avatarı.
  final bool highlighted;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: avatarColors[avatar.color],
              shape: BoxShape.circle,
              border: Border.all(
                color: highlighted ? AppColors.terracotta : AppColors.paper,
                width: 2.5,
              ),
            ),
            child: _emoji(avatarAnimals[avatar.animal], size * 0.5),
          ),
          if (avatar.charm > 0)
            Positioned(
              top: -size * 0.1,
              right: -size * 0.08,
              child: Transform.rotate(
                angle: 0.3,
                child: _emoji(avatarCharms[avatar.charm], size * 0.34),
              ),
            ),
        ],
      ),
    ),
  );

  static Widget _emoji(String emoji, double fontSize) => Text(
    emoji,
    textScaler: TextScaler.noScaling,
    style: TextStyle(fontSize: fontSize, height: 1.15),
  );
}
