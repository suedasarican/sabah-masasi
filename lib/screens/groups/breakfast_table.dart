import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/app_art.dart';
import '../../widgets/member_avatar.dart';

/// Grubun kahvaltı masası. Bugün seansını bitirenler avatarıyla oturur,
/// diğerlerinin sandalyesi boş bekler. Kullanıcı hep masanın önündedir.
class BreakfastTable extends StatelessWidget {
  const BreakfastTable({
    super.key,
    required this.members,
    required this.avatars,
    required this.seated,
    required this.me,
    this.onTapMe,
  });

  /// uid → ad, katılma sırasıyla.
  final Map<String, String> members;
  final Map<String, Avatar> avatars;
  final Set<String> seated;
  final String me;

  /// Kullanıcı kendi yerine dokununca.
  final VoidCallback? onTapMe;

  static const maxSeats = 10;
  static const _height = 310.0;
  static const _seatWidth = 68.0;
  static const _seatHeight = 76.0;

  /// Yer yetmezse önce kullanıcı, sonra oturanlar gösterilir.
  List<String> get _visible {
    final all = members.keys.toList();
    final chosen = all.length <= maxSeats
        ? all.toSet()
        : [
            if (members.containsKey(me)) me,
            ...all.where((u) => u != me && seated.contains(u)),
            ...all.where((u) => u != me && !seated.contains(u)),
          ].take(maxSeats).toSet();
    final order = all.where(chosen.contains).toList();
    final i = max(0, order.indexOf(me));
    return [...order.skip(i), ...order.take(i)];
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final hidden = members.length - visible.length;
    final count = members.keys.where(seated.contains).length;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SizedBox(
          height: _height,
          child: LayoutBuilder(
            builder: (context, box) {
              final center = Offset(box.maxWidth / 2, _height / 2);
              final table = Size(box.maxWidth - 134, _height - 156);
              Offset around(int i, double rx, double ry) {
                final angle = pi / 2 + 2 * pi * i / visible.length;
                return center + Offset(cos(angle) * rx, sin(angle) * ry);
              }

              return Stack(
                children: [
                  Positioned.fromRect(
                    rect: Rect.fromCenter(
                      center: center,
                      width: table.width,
                      height: table.height,
                    ),
                    child: _TableTop(
                      seated: count,
                      total: members.length,
                      hidden: hidden,
                    ),
                  ),
                  for (final (i, uid) in visible.indexed) ...[
                    if (seated.contains(uid))
                      Positioned.fromRect(
                        rect: Rect.fromCenter(
                          center: around(
                            i,
                            table.width / 2 - 20,
                            table.height / 2 - 20,
                          ),
                          width: 26,
                          height: 26,
                        ),
                        child: const ExcludeSemantics(
                          child: Center(
                            child: AvatarArt('charm_coffee', size: 22),
                          ),
                        ),
                      ),
                    Positioned.fromRect(
                      rect: Rect.fromCenter(
                        center: around(
                          i,
                          (box.maxWidth - _seatWidth) / 2,
                          (_height - _seatHeight) / 2,
                        ),
                        width: _seatWidth,
                        height: _seatHeight,
                      ),
                      child: _Seat(
                        uid: uid,
                        name: uid == me
                            ? 'Sen'
                            : members[uid]!.trim().split(' ').first,
                        avatar: avatars[uid]!,
                        isSeated: seated.contains(uid),
                        isMe: uid == me,
                        onTap: uid == me ? onTapMe : null,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TableTop extends StatelessWidget {
  const _TableTop({
    required this.seated,
    required this.total,
    required this.hidden,
  });

  final int seated;
  final int total;
  final int hidden;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const ShapeDecoration(
      color: AppColors.latte,
      shape: OvalBorder(side: BorderSide(color: AppColors.coffee, width: 5)),
      shadows: [
        BoxShadow(
          color: Color(0x334A3426),
          blurRadius: 12,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Center(
      child: FractionallySizedBox(
        widthFactor: 0.5,
        heightFactor: 0.5,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              const ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AvatarArt('charm_croissant', size: 28),
                    SizedBox(width: 6),
                    ArtIcon(AppArt.teapot, size: 44),
                    SizedBox(width: 6),
                    AvatarArt('charm_strawberry', size: 26),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$seated / $total masada',
                style: const TextStyle(
                  color: AppColors.espresso,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (hidden > 0)
                Text(
                  '+$hidden kişi daha',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.espresso,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Seat extends StatelessWidget {
  const _Seat({
    required this.uid,
    required this.name,
    required this.avatar,
    required this.isSeated,
    required this.isMe,
    this.onTap,
  });

  final String uid;
  final String name;
  final Avatar avatar;
  final bool isSeated;
  final bool isMe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$name, ${isSeated ? 'masada' : 'henüz gelmedi'}',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        children: [
          // Biri oturunca avatarı sandalyesine "gelir".
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: isSeated
                ? MemberAvatar(
                    key: Key('seated-$uid'),
                    avatar: avatar,
                    size: 50,
                    highlighted: isMe,
                  )
                : Container(
                    key: Key('empty-$uid'),
                    width: 50,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.foam,
                      border: Border.all(color: AppColors.latte, width: 2),
                    ),
                    child: const Opacity(
                      opacity: 0.55,
                      child: ArtIcon(AppArt.emptyChair, size: 34),
                    ),
                  ),
          ),
          const SizedBox(height: 3),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 13,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: isSeated ? AppColors.ink : AppColors.muted,
            ),
          ),
        ],
      ),
    ),
  );
}
