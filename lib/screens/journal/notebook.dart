import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

/// Defterin kâğıt, bant ve mürekkep tonları.
abstract final class Paper {
  static const page = Color(0xFFFFFCF5);
  static const pageEdge = Color(0xFFF6EEDF);
  static const outline = Color(0xFFDCCBB2);
  static const rule = Color(0xFFE6D8C6);
  static const kraft = Color(0xFFD3B795);
  static const slip = Color(0xFFF4E6CC);
  static const shadow = Color(0xFF4A3426);

  static const tapes = [
    Color(0xFFA9BC9F),
    Color(0xFFDDA189),
    Color(0xFFE3C684),
    Color(0xFFA9B9C6),
  ];
}

enum PagePattern { plain, dotted }

/// Defterin katmanları. Tek defterde kapak ve halkalar sabit durur,
/// yalnızca [sheet] çevrilir.
enum NotebookLayer { back, sheet, rings }

/// Defter sayfası; [bound] değilse defterden ayrı, düz bir kâğıt.
class NotebookPage extends StatelessWidget {
  const NotebookPage({
    super.key,
    required this.child,
    this.pattern = PagePattern.plain,
    this.hasCover = false,
    this.tape,
    this.tapeAlignment = 0,
    this.bound = true,
    this.onTap,
  });

  final Widget child;
  final PagePattern pattern;

  /// Sayfanın arkasında karton kapak görünür.
  final bool hasCover;

  /// Üst kenardaki bandın rengi; null ise bant yok.
  final Color? tape;

  /// Bandın yatay yeri (-1 sol, 1 sağ).
  final double tapeAlignment;

  /// Spiral cilt görünür; içerik halkaların sağından başlar.
  final bool bound;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: NotebookPainter(
            pattern: pattern,
            hasCover: hasCover,
            layers: {
              NotebookLayer.back,
              NotebookLayer.sheet,
              if (bound) NotebookLayer.rings,
            },
          ),
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(bound ? 46 : 24, 28, 28, 24),
                child: child,
              ),
              if (tape != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Align(
                      alignment: Alignment(tapeAlignment, -1),
                      child: Transform.rotate(
                        angle: tapeAlignment > 0 ? 0.07 : -0.04,
                        child: SizedBox(
                          width: 74,
                          height: 21,
                          child: CustomPaint(
                            painter: TapePainter(
                              tape!,
                              dotted: tapeAlignment > 0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotebookPainter extends CustomPainter {
  const NotebookPainter({
    this.pattern = PagePattern.plain,
    this.hasCover = false,
    this.layers = const {...NotebookLayer.values},
  });

  final Set<NotebookLayer> layers;

  final PagePattern pattern;
  final bool hasCover;

  static const _left = 12.0;
  static const _top = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final page = Rect.fromLTRB(
      _left + (hasCover ? 5 : 0),
      _top + (hasCover ? 5 : 0),
      size.width - 12,
      size.height - (hasCover ? 12 : 9),
    );
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = Paper.outline;

    if (layers.contains(NotebookLayer.back)) _back(canvas, size, page, outline);
    if (layers.contains(NotebookLayer.sheet)) _sheet(canvas, page, outline);
    if (layers.contains(NotebookLayer.rings)) _rings(canvas, page);
  }

  void _back(Canvas canvas, Size size, Rect page, Paint outline) {
    const radius = Radius.circular(10);
    final back = Rect.fromLTRB(
      _left,
      _top,
      size.width - (hasCover ? 2 : 4),
      size.height - 4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(back.shift(const Offset(0, 3)), radius),
      Paint()
        ..color = Paper.shadow.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    if (hasCover) {
      final cover = RRect.fromRectAndRadius(back, const Radius.circular(12));
      canvas.drawRRect(
        cover,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(Paper.kraft, Colors.white, 0.18)!,
              Paper.kraft,
              Color.lerp(Paper.kraft, Paper.shadow, 0.14)!,
            ],
          ).createShader(back),
      );
      canvas.drawRRect(
        cover,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Color.lerp(Paper.kraft, Paper.shadow, 0.35)!,
      );
    }
    // Alttaki yaprakların kenarları.
    for (var i = 3; i > 0; i--) {
      final sheet = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          page.left + 4,
          page.top + i * 1.6,
          page.right + i * 2.2,
          page.bottom + i * 1.4,
        ),
        radius,
      );
      canvas.drawRRect(sheet, Paint()..color = Paper.pageEdge);
      canvas.drawRRect(sheet, outline);
    }
  }

  void _sheet(Canvas canvas, Rect page, Paint outline) {
    final sheet = RRect.fromRectAndRadius(page, const Radius.circular(10));
    canvas.drawRRect(sheet, Paint()..color = Paper.page);
    canvas.save();
    canvas.clipRRect(sheet);
    // Cilt tarafında kâğıt hafifçe gölgelenir.
    final gutter = Rect.fromLTWH(page.left, page.top, 34, page.height);
    canvas.drawRect(
      gutter,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Paper.shadow.withValues(alpha: 0.09),
            Paper.shadow.withValues(alpha: 0),
          ],
        ).createShader(gutter),
    );
    if (pattern == PagePattern.dotted) {
      final dot = Paint()..color = Paper.outline.withValues(alpha: 0.8);
      for (var y = page.top + 16; y < page.bottom - 6; y += 15) {
        for (var x = page.left + 34; x < page.right - 8; x += 15) {
          canvas.drawCircle(Offset(x, y), 0.8, dot);
        }
      }
    }
    canvas.restore();
    canvas.drawRRect(sheet, outline);
  }

  void _rings(Canvas canvas, Rect page) {
    const gap = 25.0;
    final count = math.max(2, ((page.height - 26) / gap).floor());
    final start = page.top + (page.height - (count - 1) * gap) / 2;
    final hole = Paint()..color = const Color(0xFFBFA98C);
    final holeInner = Paint()..color = const Color(0xFF7D6751);
    for (var i = 0; i < count; i++) {
      final y = start + i * gap;
      final x = page.left + 14;
      canvas.drawCircle(Offset(x, y), 4.6, hole);
      canvas.drawCircle(Offset(x + 0.4, y + 0.6), 3.5, holeInner);
      for (final dy in [-2.4, 1.6]) {
        final wire = Rect.fromLTRB(1, y + dy - 2.6, x + 1, y + dy + 2.6);
        final path = Path()
          ..moveTo(wire.right, y + dy)
          ..cubicTo(
            wire.right - 6,
            wire.top - 1.5,
            wire.left + 1,
            wire.top - 1,
            wire.left,
            y + dy,
          )
          ..cubicTo(
            wire.left + 1,
            wire.bottom,
            wire.left + 7,
            wire.bottom,
            page.left + 2,
            wire.bottom - 0.6,
          );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.1
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF82766B),
        );
        canvas.drawPath(
          path.shift(const Offset(0, -0.5)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFFE9E2D8),
        );
      }
    }
  }

  @override
  bool shouldRepaint(NotebookPainter old) =>
      old.pattern != pattern ||
      old.hasCover != hasCover ||
      old.layers.length != layers.length;
}

/// Yırtık kenarlı kâğıt bant.
class TapePainter extends CustomPainter {
  const TapePainter(this.color, {this.dotted = false});

  final Color color;
  final bool dotted;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, 0);
    path.lineTo(size.width, 0);
    const teeth = 6;
    final step = size.height / teeth;
    for (var i = 0; i < teeth; i++) {
      path
        ..lineTo(size.width - 2.5, step * (i + 0.5))
        ..lineTo(size.width, step * (i + 1));
    }
    path.lineTo(0, size.height);
    for (var i = teeth; i > 0; i--) {
      path
        ..lineTo(2.5, step * (i - 0.5))
        ..lineTo(0, step * (i - 1));
    }
    path.close();
    canvas.drawPath(
      path.shift(const Offset(0, 1.2)),
      Paint()
        ..color = Paper.shadow.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.9));
    canvas.save();
    canvas.clipPath(path);
    final light = Paint()..color = Colors.white.withValues(alpha: 0.45);
    if (dotted) {
      for (var row = 0; row < 3; row++) {
        for (var x = row.isEven ? 6.0 : 11.0; x < size.width; x += 10) {
          canvas.drawCircle(Offset(x, 4 + row * 6.5), 1.3, light);
        }
      }
    } else {
      canvas.drawRect(
        Rect.fromLTWH(0, 2, size.width, 1),
        Paint()..color = Colors.white.withValues(alpha: 0.25),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(TapePainter old) =>
      old.color != color || old.dotted != dotted;
}

/// Yazının satırlara oturması için ortak ölçüler. [ruled] çizgileri tam
/// satır aralığıyla çizer; yazı boyutu büyütülse de çizgiler kaymaz.
abstract final class Ruled {
  static const fontSize = 15.5;
  static const _height = 1.75;

  static const strut = StrutStyle(
    fontFamily: AppFonts.sans,
    fontSize: fontSize,
    height: _height,
    forceStrutHeight: true,
  );

  static const style = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: fontSize,
    height: _height,
    letterSpacing: 0,
    color: AppColors.ink,
  );

  static double lineHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(fontSize) * _height;

  static Widget lines(
    BuildContext context, {
    required Widget child,
    int minLines = 0,
    bool visible = true,
  }) {
    final line = lineHeight(context);
    return CustomPaint(
      painter: visible ? _RulePainter(line) : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: double.infinity,
          minHeight: line * minLines,
        ),
        child: child,
      ),
    );
  }
}

class _RulePainter extends CustomPainter {
  const _RulePainter(this.line);

  final double line;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Paper.rule
      ..strokeWidth = 1;
    for (var y = line; y <= size.height + 1; y += line) {
      final at = y - line * 0.13;
      canvas.drawLine(Offset(0, at), Offset(size.width, at), paint);
    }
  }

  @override
  bool shouldRepaint(_RulePainter old) => old.line != line;
}

/// Etiket: "#huzur".
class TagPill extends StatelessWidget {
  const TagPill(this.tag, {super.key, this.onTap, this.onRemove});

  final String tag;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.foam,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap ?? onRemove,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  '#$tag',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.espresso,
                  ),
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.close,
                  size: 14,
                  color: AppColors.coffee,
                  semanticLabel: 'Etiketi kaldır',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
