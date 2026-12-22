import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/cups.dart';

/// Ruh hâline göre kahvenin tonu: yorgun sabahlar sütlü ve açık,
/// iyi sabahlar koyu ve demli. Ruh hâli seçilmediyse orta ton.
Color coffeeForMood(double? mood) {
  if (mood == null) return AppColors.coffee;
  const light = Color(0xFFB8946F);
  const dark = Color(0xFF3B2519);
  final t = ((mood - 1) / 4).clamp(0.0, 1.0);
  return Color.lerp(light, dark, t)!;
}

/// Kahve köşesindeki fincan çizimi. Her [CupStyle] kendine özgü bir
/// silüet ve desenle çizilir. [locked] ise yalnızca kesik çizgili silüet.
class CupArt extends StatelessWidget {
  const CupArt({
    super.key,
    required this.style,
    this.size = 48,
    this.fill = 1,
    this.coffee,
    this.locked = false,
    this.steam = false,
  });

  final CupStyle style;
  final double size;

  /// 0 ise fincan boş görünür.
  final double fill;
  final Color? coffee;
  final bool locked;
  final bool steam;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: locked ? '${style.title}, kilitli' : style.title,
      child: CustomPaint(
        size: Size.square(size),
        painter: _CupArtPainter(
          style: style,
          fill: fill,
          coffee: coffee ?? AppColors.coffee,
          locked: locked,
          steam: steam,
        ),
      ),
    );
  }
}

enum _Shape { cup, demitasse, mug, paper }

/// 0-100 birimlik tuvalde bir fincan gövdesinin ölçüleri.
class _Geo {
  const _Geo({
    required this.left,
    required this.right,
    required this.rimY,
    required this.rimH,
    required this.bottomLeft,
    required this.bottomRight,
    required this.bottomY,
    required this.handle,
    this.saucer,
  });

  final double left, right, rimY, rimH;
  final double bottomLeft, bottomRight, bottomY;
  final Rect handle;
  final Rect? saucer;

  double get centerX => (left + right) / 2;
}

const _geos = {
  _Shape.cup: _Geo(
    left: 16,
    right: 72,
    rimY: 36,
    rimH: 13,
    bottomLeft: 27,
    bottomRight: 61,
    bottomY: 78,
    handle: Rect.fromLTWH(62, 42, 22, 22),
    saucer: Rect.fromLTWH(6, 77, 80, 11),
  ),
  _Shape.demitasse: _Geo(
    left: 26,
    right: 66,
    rimY: 50,
    rimH: 10,
    bottomLeft: 32,
    bottomRight: 60,
    bottomY: 78,
    handle: Rect.fromLTWH(58, 53, 16, 16),
    saucer: Rect.fromLTWH(12, 77, 68, 10),
  ),
  _Shape.mug: _Geo(
    left: 18,
    right: 68,
    rimY: 26,
    rimH: 12,
    bottomLeft: 19,
    bottomRight: 67,
    bottomY: 88,
    handle: Rect.fromLTWH(58, 38, 30, 34),
  ),
  _Shape.paper: _Geo(
    left: 24,
    right: 70,
    rimY: 26,
    rimH: 8,
    bottomLeft: 31,
    bottomRight: 63,
    bottomY: 90,
    handle: Rect.zero,
  ),
};

_Shape _shapeOf(CupStyle s) => switch (s) {
  CupStyle.porcelain || CupStyle.cini || CupStyle.gilded => _Shape.cup,
  CupStyle.espresso => _Shape.demitasse,
  CupStyle.kraft => _Shape.paper,
  CupStyle.breakfast ||
  CupStyle.book ||
  CupStyle.puzzle ||
  CupStyle.enamel => _Shape.mug,
};

Color _bodyOf(CupStyle s) => switch (s) {
  CupStyle.porcelain || CupStyle.cini || CupStyle.gilded => AppColors.paper,
  CupStyle.espresso => AppColors.espresso,
  CupStyle.kraft => AppColors.kraft,
  CupStyle.breakfast => AppColors.sageLight,
  CupStyle.book => AppColors.paper,
  CupStyle.puzzle => AppColors.foam,
  CupStyle.enamel => AppColors.sageDark,
};

class _CupArtPainter extends CustomPainter {
  _CupArtPainter({
    required this.style,
    required this.fill,
    required this.coffee,
    required this.locked,
    required this.steam,
  });

  final CupStyle style;
  final double fill;
  final Color coffee;
  final bool locked;
  final bool steam;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 100;
    canvas.save();
    canvas.scale(u);
    // Çizgi kalınlığı küçük boyutlarda da en az ~1 piksel kalsın.
    final line = math.max(2.4, 1.1 / u);

    final shape = _shapeOf(style);
    final g = _geos[shape]!;
    final body = _bodyPath(g);
    final rim = Rect.fromCenter(
      center: Offset(g.centerX, g.rimY),
      width: g.right - g.left,
      height: g.rimH,
    );

    if (locked) {
      _paintLocked(canvas, g, body, rim, line);
      canvas.restore();
      return;
    }

    final outline = Paint()
      ..color = AppColors.espresso
      ..style = PaintingStyle.stroke
      ..strokeWidth = line
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Tabak
    if (g.saucer != null) {
      canvas.drawOval(g.saucer!, Paint()..color = AppColors.latte);
      canvas.drawOval(g.saucer!, outline);
      canvas.drawOval(
        g.saucer!.deflate(g.saucer!.height * 0.28),
        Paint()
          ..color = AppColors.foam
          ..style = PaintingStyle.stroke
          ..strokeWidth = line * 0.6,
      );
    }

    // Kulp: önce kalın kontur, sonra gövde renginde iç dolgu.
    if (g.handle != Rect.zero) {
      final handleColor = style == CupStyle.gilded
          ? AppColors.gold
          : _bodyOf(style);
      final thick = shape == _Shape.mug ? 9.0 : 6.0;
      canvas.drawArc(
        g.handle,
        -math.pi / 2,
        math.pi,
        false,
        Paint()
          ..color = AppColors.espresso
          ..style = PaintingStyle.stroke
          ..strokeWidth = thick + line * 2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawArc(
        g.handle,
        -math.pi / 2,
        math.pi,
        false,
        Paint()
          ..color = handleColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = thick
          ..strokeCap = StrokeCap.round,
      );
    }

    // Gövde ve desen
    canvas.drawPath(body, Paint()..color = _bodyOf(style));
    canvas.save();
    canvas.clipPath(body);
    _paintPattern(canvas, g, line);
    // Gövdenin sağına hafif bir gölge: hacim hissi.
    canvas.drawRect(
      Rect.fromLTRB(g.right - (g.right - g.left) * 0.22, 0, 100, 100),
      Paint()..color = AppColors.ink.withValues(alpha: 0.06),
    );
    canvas.restore();
    canvas.drawPath(body, outline);

    // Ağız: kâğıt bardakta kapak, diğerlerinde kahve.
    if (shape == _Shape.paper) {
      _paintLid(canvas, g, line, outline);
    } else {
      canvas.drawOval(rim, Paint()..color = AppColors.foam);
      if (fill > 0) {
        final inner = rim.deflate(rim.height * 0.22);
        final level = Rect.fromCenter(
          center: inner.center,
          width: inner.width * (0.55 + 0.45 * fill.clamp(0.0, 1.0)),
          height: inner.height * (0.55 + 0.45 * fill.clamp(0.0, 1.0)),
        );
        canvas.drawOval(level, Paint()..color = coffee);
        // Kaymak parıltısı
        canvas.drawOval(
          Rect.fromCenter(
            center: level.center.translate(
              -level.width * 0.18,
              -level.height * 0.1,
            ),
            width: level.width * 0.22,
            height: level.height * 0.28,
          ),
          Paint()..color = AppColors.paper.withValues(alpha: 0.35),
        );
      }
      canvas.drawOval(
        rim,
        style == CupStyle.gilded
            ? (Paint()
                ..color = AppColors.gold
                ..style = PaintingStyle.stroke
                ..strokeWidth = line * 1.4)
            : (style == CupStyle.enamel
                  ? (Paint()
                      ..color = AppColors.espresso
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = line * 1.6)
                  : outline),
      );
    }

    if (steam) _paintSteam(canvas, g, line);
    canvas.restore();
  }

  Path _bodyPath(_Geo g) {
    const r = 7.0;
    return Path()
      ..moveTo(g.left, g.rimY)
      ..lineTo(g.bottomLeft, g.bottomY - r)
      ..quadraticBezierTo(g.bottomLeft, g.bottomY, g.bottomLeft + r, g.bottomY)
      ..lineTo(g.bottomRight - r, g.bottomY)
      ..quadraticBezierTo(
        g.bottomRight,
        g.bottomY,
        g.bottomRight,
        g.bottomY - r,
      )
      ..lineTo(g.right, g.rimY)
      ..close();
  }

  void _paintPattern(Canvas canvas, _Geo g, double line) {
    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = line * 0.7
      ..strokeCap = StrokeCap.round;
    switch (style) {
      case CupStyle.cini:
        final blue = Paint()..color = AppColors.cini;
        // Ağız altında fistolu bant
        final bandY = g.rimY + 7;
        for (var x = g.left; x < g.right; x += 7) {
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(x + 3.5, bandY),
              width: 7,
              height: 7,
            ),
            0,
            math.pi,
            false,
            thin..color = AppColors.cini,
          );
        }
        // Ortada dört yapraklı çiçek
        final c = Offset(g.centerX, (g.rimY + g.bottomY) / 2 + 4);
        for (var i = 0; i < 4; i++) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(i * math.pi / 2);
          canvas.drawOval(Rect.fromLTWH(-2.6, -10, 5.2, 9), blue);
          canvas.restore();
        }
        canvas.drawCircle(c, 2.6, Paint()..color = AppColors.terracotta);
        // Dip çizgisi
        canvas.drawLine(
          Offset(g.left, g.bottomY - 6),
          Offset(g.right, g.bottomY - 6),
          thin..color = AppColors.cini,
        );
      case CupStyle.gilded:
        canvas.drawLine(
          Offset(g.left, g.bottomY - 7),
          Offset(g.right, g.bottomY - 7),
          Paint()
            ..color = AppColors.gold
            ..strokeWidth = line * 1.2,
        );
        canvas.drawLine(
          Offset(g.left, g.rimY + 8),
          Offset(g.right, g.rimY + 8),
          Paint()
            ..color = AppColors.gold
            ..strokeWidth = line * 0.6,
        );
      case CupStyle.espresso:
        // Krema çizgisi
        canvas.drawLine(
          Offset(g.left, g.rimY + 6),
          Offset(g.right, g.rimY + 6),
          Paint()
            ..color = AppColors.latte
            ..strokeWidth = line * 0.8,
        );
      case CupStyle.kraft:
        // Karton kılıf
        final top = g.rimY + (g.bottomY - g.rimY) * 0.32;
        final bottom = g.rimY + (g.bottomY - g.rimY) * 0.62;
        canvas.drawRect(
          Rect.fromLTRB(0, top, 100, bottom),
          Paint()..color = AppColors.coffee,
        );
        canvas.drawLine(
          Offset(g.centerX - 9, (top + bottom) / 2),
          Offset(g.centerX + 9, (top + bottom) / 2),
          Paint()
            ..color = AppColors.foam
            ..strokeWidth = line * 0.8
            ..strokeCap = StrokeCap.round,
        );
      case CupStyle.breakfast:
        for (final y in [g.rimY + 14, g.rimY + 22]) {
          canvas.drawRect(
            Rect.fromLTRB(0, y, 100, y + 4),
            Paint()..color = AppColors.sageDark,
          );
        }
      case CupStyle.book:
        // Sayfa çizgileri ve sırt
        for (var y = g.rimY + 14; y < g.bottomY - 8; y += 7) {
          canvas.drawLine(
            Offset(g.left + 16, y),
            Offset(g.right - 6, y),
            thin..color = AppColors.latte,
          );
        }
        canvas.drawRect(
          Rect.fromLTRB(0, 0, g.left + 10, 100),
          Paint()..color = AppColors.terracotta,
        );
      case CupStyle.puzzle:
        final top = g.rimY + 12, bottom = g.bottomY - 10;
        final left = g.left + 8, right = g.right - 8;
        final cw = (right - left) / 3, ch = (bottom - top) / 3;
        canvas.drawRect(
          Rect.fromLTWH(left + cw, top + ch, cw, ch),
          Paint()..color = AppColors.sageLight,
        );
        for (var i = 0; i <= 3; i++) {
          canvas.drawLine(
            Offset(left + cw * i, top),
            Offset(left + cw * i, bottom),
            thin..color = AppColors.coffee,
          );
          canvas.drawLine(
            Offset(left, top + ch * i),
            Offset(right, top + ch * i),
            thin..color = AppColors.coffee,
          );
        }
      case CupStyle.enamel:
        // Emaye benekleri (sabit konumlar: her çizimde aynı)
        final rnd = math.Random(7);
        final dot = Paint()..color = AppColors.paper.withValues(alpha: 0.55);
        for (var i = 0; i < 22; i++) {
          canvas.drawCircle(
            Offset(
              g.left + rnd.nextDouble() * (g.right - g.left),
              g.rimY + 4 + rnd.nextDouble() * (g.bottomY - g.rimY - 4),
            ),
            0.8 + rnd.nextDouble() * 0.9,
            dot,
          );
        }
      case CupStyle.porcelain:
        break;
    }
  }

  void _paintLid(Canvas canvas, _Geo g, double line, Paint outline) {
    final lid = RRect.fromRectAndRadius(
      Rect.fromLTRB(g.left - 3, g.rimY - 7, g.right + 3, g.rimY + 3),
      const Radius.circular(3),
    );
    canvas.drawRRect(lid, Paint()..color = AppColors.espresso);
    final top = Rect.fromLTRB(g.left + 3, g.rimY - 12, g.right - 3, g.rimY - 4);
    canvas.drawOval(top, Paint()..color = AppColors.espresso);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(g.centerX + 8, g.rimY - 8),
        width: 7,
        height: 2.6,
      ),
      Paint()..color = AppColors.ink,
    );
  }

  void _paintSteam(Canvas canvas, _Geo g, double line) {
    final p = Paint()
      ..color = AppColors.muted.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = line * 0.9
      ..strokeCap = StrokeCap.round;
    final top = g.rimY - g.rimH / 2 - 3;
    for (final dx in [-7.0, 6.0]) {
      final x = g.centerX + dx;
      canvas.drawPath(
        Path()
          ..moveTo(x, top)
          ..quadraticBezierTo(x - 4, top - 5, x, top - 10)
          ..quadraticBezierTo(x + 4, top - 15, x, top - 20),
        p,
      );
    }
  }

  void _paintLocked(Canvas canvas, _Geo g, Path body, Rect rim, double line) {
    final dash = Paint()
      ..color = AppColors.muted.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = line * 0.8
      ..strokeCap = StrokeCap.round;
    final silhouette = Path()..addPath(body, Offset.zero);
    if (g.saucer != null) silhouette.addOval(g.saucer!);
    if (g.handle != Rect.zero) {
      silhouette.addArc(g.handle, -math.pi / 2, math.pi);
    }
    silhouette.addOval(rim);
    canvas.drawPath(
      body,
      Paint()..color = AppColors.foam.withValues(alpha: 0.5),
    );
    for (final metric in silhouette.computeMetrics()) {
      _dashed(canvas, metric, dash);
    }
  }

  void _dashed(Canvas canvas, PathMetric metric, Paint paint) {
    const on = 4.0, off = 3.5;
    var d = 0.0;
    while (d < metric.length) {
      canvas.drawPath(
        metric.extractPath(d, math.min(d + on, metric.length)),
        paint,
      );
      d += on + off;
    }
  }

  @override
  bool shouldRepaint(_CupArtPainter old) =>
      old.style != style ||
      old.fill != fill ||
      old.coffee != coffee ||
      old.locked != locked ||
      old.steam != steam;
}
