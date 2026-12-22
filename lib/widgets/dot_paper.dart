import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Bullet journal defteri gibi noktalı kâğıt: kâğıt renginde, köşeleri
/// yuvarlatılmış, ince kenarlı bir yüzey.
class DotPaper extends StatelessWidget {
  const DotPaper({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.spacing = 14,
  });

  final Widget child;
  final EdgeInsets padding;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.foam),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: CustomPaint(
          painter: _DotsPainter(spacing),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.spacing);

  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = AppColors.latte.withValues(alpha: 0.55);
    for (var y = spacing / 2; y < size.height; y += spacing) {
      for (var x = spacing / 2; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), 0.9, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.spacing != spacing;
}

/// Elle çizilmiş gibi hafif düzensiz bir halka (bugünü işaretlemek için).
class InkRing extends StatelessWidget {
  const InkRing({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _RingPainter(color ?? AppColors.terracotta),
    child: child,
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    // Uçları üst üste binen, biraz eğik bir kalem halkası.
    final path = Path()
      ..moveTo(w * 0.62, h * 0.06)
      ..cubicTo(w * 1.02, h * 0.10, w * 1.02, h * 0.90, w * 0.52, h * 0.95)
      ..cubicTo(w * 0.02, h * 0.98, w * -0.02, h * 0.18, w * 0.42, h * 0.05)
      ..cubicTo(w * 0.58, h * 0.01, w * 0.74, h * 0.06, w * 0.80, h * 0.14);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color;
}
