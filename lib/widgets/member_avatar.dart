import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

// Seçimler Firestore'da liste sırasıyla saklanır ("2.1.3"). Bu yüzden üç
// listenin de sırası değişmemeli; yeni seçenekler yalnızca sona eklenir.
const avatarAnimals = [
  (file: 'fox', label: 'Tilki'),
  (file: 'bear', label: 'Ayı'),
  (file: 'panda', label: 'Panda'),
  (file: 'cat', label: 'Kedi'),
  (file: 'rabbit', label: 'Tavşan'),
  (file: 'owl', label: 'Baykuş'),
  (file: 'frog', label: 'Kurbağa'),
  (file: 'koala', label: 'Koala'),
  (file: 'tiger', label: 'Kaplan'),
  (file: 'lion', label: 'Aslan'),
  (file: 'penguin', label: 'Penguen'),
  (file: 'turtle', label: 'Kaplumbağa'),
  (file: 'hedgehog', label: 'Kirpi'),
  (file: 'octopus', label: 'Ahtapot'),
  (file: 'butterfly', label: 'Kelebek'),
  (file: 'bee', label: 'Arı'),
  (file: 'whale', label: 'Balina'),
  (file: 'unicorn', label: 'Tek boynuz'),
  (file: 'cow', label: 'İnek'),
  (file: 'pig', label: 'Domuz'),
  (file: 'dog', label: 'Köpek'),
  (file: 'chick', label: 'Civciv'),
  (file: 'monkey', label: 'Maymun'),
  (file: 'mouse', label: 'Fare'),
  (file: 'hamster', label: 'Hamster'),
  (file: 'ladybug', label: 'Uğur böceği'),
  (file: 'dinosaur', label: 'Dinozor'),
  (file: 'hatchling', label: 'Yumurtadan çıkan civciv'),
  (file: 'giraffe', label: 'Zürafa'),
  (file: 'dolphin', label: 'Yunus'),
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
  (file: '', label: 'Süs yok'),
  (file: 'charm_bow', label: 'Fiyonk'),
  (file: 'charm_crown', label: 'Taç'),
  (file: 'charm_flower', label: 'Çiçek'),
  (file: 'charm_top_hat', label: 'Silindir şapka'),
  (file: 'charm_star', label: 'Yıldız'),
  (file: 'charm_strawberry', label: 'Çilek'),
  (file: 'charm_heart', label: 'Kalp'),
  (file: 'charm_clover', label: 'Yonca'),
  (file: 'charm_coffee', label: 'Kahve'),
  (file: 'charm_moon', label: 'Ay'),
  (file: 'charm_croissant', label: 'Kruvasan'),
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
            child: AvatarArt(
              avatarAnimals[avatar.animal].file,
              size: size * 0.7,
            ),
          ),
          if (avatar.charm > 0)
            Positioned(
              top: -size * 0.1,
              right: -size * 0.08,
              child: Transform.rotate(
                angle: 0.3,
                child: AvatarArt(
                  avatarCharms[avatar.charm].file,
                  size: size * 0.38,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// `assets/avatars` içindeki tek çizim (hayvan ya da süs).
class AvatarArt extends StatelessWidget {
  const AvatarArt(this.file, {super.key, required this.size});

  final String file;
  final double size;

  static String assetOf(String file) => 'assets/avatars/$file.svg';

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    assetOf(file),
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}
