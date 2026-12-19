import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// İlerlemeyi gösteren kahve fincanı. [fill] 0.0 (boş) ile 1.0 (dolu)
/// arasındadır. Her tamamlanan aşamada fincan biraz daha dolar.
class CoffeeCup extends StatelessWidget {
  const CoffeeCup({super.key, required this.fill, this.size = 120});

  final double fill;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: fill.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => CustomPaint(
        size: Size(size, size),
        painter: _CupPainter(value),
        // Ekran okuyucular için doluluk oranı.
        child: Semantics(
          label: 'Fincan yüzde ${(value * 100).round()} dolu',
          child: SizedBox(width: size, height: size),
        ),
      ),
    );
  }
}

class _CupPainter extends CustomPainter {
  _CupPainter(this.fill);

  final double fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final cupLeft = w * 0.14, cupRight = w * 0.74;
    final cupTop = h * 0.28, cupBottom = h * 0.86;

    final body = Path()
      ..moveTo(cupLeft, cupTop)
      ..lineTo(cupRight, cupTop)
      ..lineTo(cupRight - w * 0.05, cupBottom - h * 0.06)
      ..quadraticBezierTo(
        cupRight - w * 0.07,
        cupBottom,
        cupRight - w * 0.16,
        cupBottom,
      )
      ..lineTo(cupLeft + w * 0.16, cupBottom)
      ..quadraticBezierTo(
        cupLeft + w * 0.07,
        cupBottom,
        cupLeft + w * 0.05,
        cupBottom - h * 0.06,
      )
      ..close();

    // Tabak
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset((cupLeft + cupRight) / 2, cupBottom + h * 0.02),
        width: w * 0.86,
        height: h * 0.09,
      ),
      Paint()..color = AppColors.latte,
    );

    // Kulp
    canvas.drawArc(
      Rect.fromLTWH(cupRight - w * 0.06, cupTop + h * 0.08, w * 0.24, h * 0.26),
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = AppColors.paper
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.06,
    );
    canvas.drawArc(
      Rect.fromLTWH(cupRight - w * 0.06, cupTop + h * 0.08, w * 0.24, h * 0.26),
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = AppColors.coffee
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025,
    );

    // Fincan içi (boş)
    canvas.drawPath(body, Paint()..color = AppColors.paper);

    // Kahve
    if (fill > 0) {
      final level = cupBottom - (cupBottom - cupTop - h * 0.04) * fill;
      canvas.save();
      canvas.clipPath(body);
      canvas.drawRect(
        Rect.fromLTRB(0, level, w, h),
        Paint()..color = AppColors.coffee,
      );
      // Köpük çizgisi
      canvas.drawRect(
        Rect.fromLTRB(0, level, w, level + h * 0.025),
        Paint()..color = AppColors.latte,
      );
      canvas.restore();
    }

    // Kenar
    canvas.drawPath(
      body,
      Paint()
        ..color = AppColors.espresso
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..strokeJoin = StrokeJoin.round,
    );

    // Buhar (fincan doluysa)
    if (fill >= 0.99) {
      final steam = Paint()
        ..color = AppColors.muted.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.02
        ..strokeCap = StrokeCap.round;
      for (final x in [0.34, 0.46, 0.58]) {
        final p = Path()
          ..moveTo(w * x, h * 0.22)
          ..quadraticBezierTo(w * (x - 0.05), h * 0.15, w * x, h * 0.1)
          ..quadraticBezierTo(w * (x + 0.05), h * 0.05, w * x, h * 0.0);
        canvas.drawPath(p, steam);
      }
    }
  }

  @override
  bool shouldRepaint(_CupPainter oldDelegate) => oldDelegate.fill != fill;
}
