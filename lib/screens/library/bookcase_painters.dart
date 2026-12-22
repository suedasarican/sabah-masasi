import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cover_color.dart';
import 'shelf_layout.dart';

/// Kitaplığın ahşap tonları.
abstract final class Wood {
  static const light = Color(0xFFDDB88C);
  static const mid = Color(0xFFC79A6C);
  static const dark = Color(0xFFA97B50);
  static const grain = Color(0xFF8A5E3A);
  static const back = Color(0xFFF3E7D3);
  static const shadow = Color(0xFF3A2414);
}

/// [rect] içine damarlı bir tahta çizer.
void paintPlank(
  Canvas canvas,
  Rect rect, {
  required int seed,
  required List<Color> colors,
  bool vertical = false,
  double grain = 0.2,
}) {
  final rnd = math.Random(seed);
  canvas.save();
  canvas.clipRect(rect);
  canvas.drawRect(
    rect,
    Paint()
      ..shader = LinearGradient(
        begin: vertical ? Alignment.centerLeft : Alignment.topCenter,
        end: vertical ? Alignment.centerRight : Alignment.bottomCenter,
        colors: colors,
      ).createShader(rect),
  );
  final length = vertical ? rect.height : rect.width;
  final across = vertical ? rect.width : rect.height;
  final lines = math.max(3, across ~/ 4);
  for (var i = 0; i < lines; i++) {
    final base = across * (i + rnd.nextDouble()) / lines;
    final amp = 0.6 + rnd.nextDouble() * 1.6;
    final wave = 60 + rnd.nextDouble() * 120;
    final phase = rnd.nextDouble() * math.pi * 2;
    final path = Path();
    for (var t = 0.0; t <= length + 12; t += 12) {
      final d = base + math.sin(t / wave * math.pi + phase) * amp;
      final p = vertical
          ? Offset(rect.left + d, rect.top + t)
          : Offset(rect.left + t, rect.top + d);
      t == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5 + rnd.nextDouble() * 0.7
        ..color = Wood.grain.withValues(
          alpha: grain * (0.4 + rnd.nextDouble() * 0.6),
        ),
    );
  }
  canvas.restore();
}

/// Tek raf: arka panel, raf yüzeyi, ön kenar ve dikey bölmeler.
class ShelfPainter extends CustomPainter {
  ShelfPainter({required this.index, required this.dividers});

  final int index;

  /// Dikey bölmelerin sol kenarları.
  final List<double> dividers;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const top = ShelfMetrics.surfaceTop;
    const lip = ShelfMetrics.lipTop;
    const bottom = ShelfMetrics.rowHeight;

    // Arka panel: açık renkli dikey lambriler.
    final back = Rect.fromLTRB(0, 0, w, top);
    paintPlank(
      canvas,
      back,
      seed: index * 7 + 1,
      colors: const [Wood.back, Wood.back],
      vertical: true,
      grain: 0.07,
    );
    final groove = Paint()
      ..color = Wood.grain.withValues(alpha: 0.13)
      ..strokeWidth = 1;
    final planks = math.max(3, (w / 74).round());
    for (var i = 1; i < planks; i++) {
      final x = w * i / planks;
      canvas.drawLine(Offset(x, 0), Offset(x, top), groove);
    }
    // Üst rafın ve yanların gölgesi.
    void shadow(Rect r, Alignment from, Alignment to, double alpha) {
      canvas.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: from,
            end: to,
            colors: [
              Wood.shadow.withValues(alpha: alpha),
              Wood.shadow.withValues(alpha: 0),
            ],
          ).createShader(r),
      );
    }

    shadow(
      Rect.fromLTWH(0, 0, w, 40),
      Alignment.topCenter,
      Alignment.bottomCenter,
      0.26,
    );
    for (final x in [0.0, for (final d in dividers) d + ShelfMetrics.divider]) {
      shadow(
        Rect.fromLTWH(x, 0, 20, top),
        Alignment.centerLeft,
        Alignment.centerRight,
        0.17,
      );
    }
    shadow(
      Rect.fromLTWH(w - 14, 0, 14, top),
      Alignment.centerRight,
      Alignment.centerLeft,
      0.1,
    );
    shadow(
      Rect.fromLTWH(0, top - 16, w, 16),
      Alignment.bottomCenter,
      Alignment.topCenter,
      0.1,
    );

    // Rafın üstten görünen yüzeyi.
    paintPlank(
      canvas,
      Rect.fromLTRB(0, top, w, lip),
      seed: index * 7 + 2,
      colors: [shade(Wood.mid, -0.1), Wood.light],
    );

    // Dikey bölmeler rafın ön kenarına kadar iner.
    for (final (i, x) in dividers.indexed) {
      paintPlank(
        canvas,
        Rect.fromLTWH(x, 0, ShelfMetrics.divider, lip),
        seed: index * 7 + 3 + i,
        colors: [Wood.light, Wood.mid, shade(Wood.dark, -0.05)],
        vertical: true,
      );
    }

    // Ön kenar.
    final front = Rect.fromLTRB(0, lip, w, bottom);
    paintPlank(
      canvas,
      front,
      seed: index * 7 + 5,
      colors: const [Wood.mid, Wood.dark],
      grain: 0.32,
    );
    canvas.drawLine(
      const Offset(0, lip + 0.5),
      Offset(w, lip + 0.5),
      Paint()..color = const Color(0x80FFF0D8),
    );
    canvas.drawLine(
      const Offset(0, bottom - 0.5),
      Offset(w, bottom - 0.5),
      Paint()..color = Wood.shadow.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(ShelfPainter old) =>
      old.index != index || old.dividers.join() != dividers.join();
}

/// Kitaplığın dış gövdesi: yan tahtalar, taç ve kaide.
class CasePainter extends CustomPainter {
  const CasePainter({
    required this.crown,
    required this.post,
    required this.plinth,
  });

  final double crown;
  final double post;
  final double plinth;

  static const _overhang = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRRect(
      RRect.fromLTRBR(4, 10, w - 2, h, const Radius.circular(6)),
      Paint()
        ..color = Wood.shadow.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    for (final (i, x) in [_overhang, w - post - _overhang].indexed) {
      paintPlank(
        canvas,
        Rect.fromLTWH(x, crown, post, h - crown),
        seed: 91 + i,
        colors: i == 0
            ? const [Wood.mid, Wood.light, Wood.dark]
            : const [Wood.dark, Wood.light, Wood.mid],
        vertical: true,
        grain: 0.3,
      );
    }
    void board(Rect r, int seed) {
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)));
      paintPlank(
        canvas,
        r,
        seed: seed,
        colors: const [Wood.light, Wood.mid, Wood.dark],
        grain: 0.32,
      );
      canvas.drawLine(
        r.topLeft + const Offset(0, 0.5),
        r.topRight + const Offset(0, 0.5),
        Paint()..color = const Color(0x99FFF0D8),
      );
      canvas.restore();
    }

    board(Rect.fromLTWH(0, 0, w, crown), 97);
    board(Rect.fromLTWH(0, h - plinth, w, plinth), 98);
  }

  @override
  bool shouldRepaint(CasePainter old) => false;
}

/// Kitap sırtı: yuvarlatılmış gövde, sağ yan yüz, üstte sayfalar, bantlar.
class SpinePainter extends CustomPainter {
  const SpinePainter({required this.color, required this.style});

  final Color color;
  final int style;

  @override
  void paint(Canvas canvas, Size size) {
    const depth = ShelfMetrics.bookDepth, rise = ShelfMetrics.bookRise;
    final w = size.width - depth, h = size.height;
    final body = Rect.fromLTRB(0, rise, w, h);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = shade(color, -0.5).withValues(alpha: 0.75);

    // Rafa düşen gölge.
    canvas.drawOval(
      Rect.fromLTRB(1, h - 4, w + depth + 5, h + 3),
      Paint()
        ..color = Wood.shadow.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Üst: sayfa bloğu.
    final top = Path()
      ..moveTo(1, rise + 1)
      ..lineTo(depth, 0)
      ..lineTo(w + depth, 0)
      ..lineTo(w, rise + 1)
      ..close();
    canvas.drawPath(
      top,
      Paint()
        ..color = style.isEven ? const Color(0xFFF7EEDC) : shade(color, -0.2),
    );
    canvas.drawPath(top, outline);

    // Sağ yan yüz (arka kapak).
    final side = Path()
      ..moveTo(w, rise + 1)
      ..lineTo(w + depth, 0)
      ..lineTo(w + depth, h - rise)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(side, Paint()..color = shade(color, -0.27));
    canvas.drawPath(side, outline);

    final shape = RRect.fromRectAndCorners(
      body,
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
      bottomLeft: const Radius.circular(2),
      bottomRight: const Radius.circular(2),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          colors: [
            shade(color, -0.2),
            shade(color, 0.04),
            shade(color, 0.14),
            color,
            shade(color, -0.2),
          ],
          stops: const [0, 0.16, 0.36, 0.7, 1],
        ).createShader(body),
    );
    canvas.save();
    canvas.clipRRect(shape);
    _bands(canvas, w, h);
    canvas.restore();
    canvas.drawRRect(shape, outline);
  }

  void _bands(Canvas canvas, double w, double h) {
    const rise = ShelfMetrics.bookRise;
    final light = color.computeLuminance() > 0.38;
    final trim = light
        ? shade(color, -0.32).withValues(alpha: 0.6)
        : const Color(0xFFE6C891).withValues(alpha: 0.75);
    final paint = Paint()..color = trim;
    void band(double y, double t) {
      canvas.drawRect(Rect.fromLTWH(0, rise + y, w, t), paint);
      canvas.drawRect(Rect.fromLTWH(0, h - y - t, w, t), paint);
    }

    switch (style % 4) {
      case 0:
        band(10, 3);
        band(16, 1);
      case 1:
        band(13, 1.2);
      case 2:
        for (final y in [rise + 14.0, h - 14.0]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(w / 2, y),
              width: w * 0.42,
              height: 9,
            ),
            paint,
          );
        }
      default:
        band(8, 1);
        band(11.5, 5);
        band(19, 1);
    }
  }

  @override
  bool shouldRepaint(SpinePainter old) =>
      old.color != color || old.style != style;
}

/// Rafların boş köşelerindeki küçük eşyalar.
class DecorPainter extends CustomPainter {
  const DecorPainter(this.kind);

  final ShelfDecorKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawOval(
      Rect.fromLTRB(2, size.height - 5, size.width + 4, size.height + 3),
      Paint()
        ..color = Wood.shadow.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    switch (kind) {
      case ShelfDecorKind.plant:
        _plant(canvas, size);
      case ShelfDecorKind.mug:
        _mug(canvas, size);
      case ShelfDecorKind.bookend:
        _bookend(canvas, size);
    }
  }

  static final _line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = const Color(0x99967858);

  static Paint _ceramic(Rect r) => Paint()
    ..shader = const LinearGradient(
      colors: [Color(0xFFFFFAF0), Color(0xFFF1E6D3), Color(0xFFD5C3A8)],
    ).createShader(r);

  void _plant(Canvas canvas, Size s) {
    final cx = s.width / 2, potTop = s.height * 0.5;
    void leaf(double angle, double length, Color color) {
      canvas.save();
      canvas.translate(cx, potTop + 3);
      canvas.rotate(angle);
      final width = length * 0.27;
      final path = Path()
        ..moveTo(0, 0)
        ..cubicTo(
          -width * 1.5,
          -length * 0.35,
          -width,
          -length * 0.8,
          0,
          -length,
        )
        ..cubicTo(width, -length * 0.8, width * 1.5, -length * 0.35, 0, 0);
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = const Color(0xFF55775A),
      );
      canvas.drawLine(
        Offset(0, -length * 0.2),
        Offset(0, -length * 0.85),
        Paint()
          ..strokeWidth = 0.8
          ..color = const Color(0x66FFFFFF),
      );
      canvas.restore();
    }

    const dark = Color(0xFF6E9470), mid = Color(0xFF86AB84);
    const pale = Color(0xFFA3C29C);
    leaf(0, 40, dark);
    leaf(-0.5, 38, dark);
    leaf(0.5, 38, dark);
    leaf(-1.05, 33, mid);
    leaf(1.05, 33, mid);
    leaf(-0.27, 31, mid);
    leaf(0.27, 31, mid);
    leaf(-0.72, 25, pale);
    leaf(0.72, 25, pale);
    leaf(0, 24, pale);

    final r = Rect.fromLTRB(cx - 22, potTop, cx + 22, s.height);
    final pot = Path()
      ..moveTo(r.left, r.top + 2)
      ..cubicTo(
        r.left,
        r.bottom - 10,
        r.left + 5,
        r.bottom,
        r.left + 13,
        r.bottom,
      )
      ..lineTo(r.right - 13, r.bottom)
      ..cubicTo(
        r.right - 5,
        r.bottom,
        r.right,
        r.bottom - 10,
        r.right,
        r.top + 2,
      )
      ..quadraticBezierTo(cx, r.top + 7, r.left, r.top + 2)
      ..close();
    canvas.drawPath(pot, _ceramic(r));
    canvas.drawPath(pot, _line);
  }

  void _mug(Canvas canvas, Size s) {
    final r = Rect.fromLTRB(2, 4, s.width - 14, s.height);
    canvas.drawArc(
      Rect.fromLTWH(r.right - 8, 12, 18, 19),
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..color = const Color(0xFF8E5A44),
    );
    final cup = RRect.fromRectAndCorners(
      r,
      bottomLeft: const Radius.circular(9),
      bottomRight: const Radius.circular(9),
    );
    canvas.drawRRect(
      cup,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFD08A6B), Color(0xFFC0765A), Color(0xFF985540)],
        ).createShader(r),
    );
    final rim = Rect.fromCenter(
      center: Offset(r.center.dx, r.top),
      width: r.width,
      height: 8,
    );
    canvas.drawOval(rim, Paint()..color = const Color(0xFFDDA186));
    canvas.drawOval(rim.deflate(1.6), Paint()..color = const Color(0xFF4A2E20));
  }

  void _bookend(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final back = Path()
      ..moveTo(0, h)
      ..lineTo(0, 5)
      ..lineTo(6, 0)
      ..cubicTo(w * 0.72, 2, w, h * 0.42, w, h - 4)
      ..lineTo(w - 6, h)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFFCDB797));
    final face = Path()
      ..moveTo(0, h)
      ..lineTo(0, 5)
      ..cubicTo(w * 0.62, 7, w - 6, h * 0.45, w - 6, h)
      ..close();
    canvas.drawPath(face, _ceramic(Rect.fromLTWH(0, 0, w, h)));
    canvas.drawPath(back, _line);
    canvas.drawPath(face, _line);
  }

  @override
  bool shouldRepaint(DecorPainter old) => old.kind != kind;
}
