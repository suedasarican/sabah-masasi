import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../models/book.dart';
import 'shelf_layout.dart';

/// Kapağı olmayan kitapların sırt renkleri.
const _palette = [
  Color(0xFFCB9440), // hardal
  Color(0xFF43586A), // lacivert
  Color(0xFF86A67F), // adaçayı
  Color(0xFFC4654A), // kiremit
  Color(0xFFE9DAC0), // krem
  Color(0xFF7690A3), // gri mavi
  Color(0xFF73303B), // bordo
  Color(0xFF57713B), // zeytin
  Color(0xFF8F7865), // vizon
  Color(0xFFB0707F), // gül kurusu
  Color(0xFFD9BC7A), // saman
  Color(0xFF3F6B66), // petrol
];

Color paletteColorOf(Book book) =>
    _palette[(stableHash(book.id) ~/ 7) % _palette.length];

/// Sırtın üzerindeki yazı için okunaklı renk.
Color inkOn(Color c) => c.computeLuminance() > 0.26
    ? const Color(0xFF3B291E)
    : const Color(0xFFFBF1DF);

Color shade(Color c, double amount) => amount >= 0
    ? Color.lerp(c, Colors.white, amount)!
    : Color.lerp(c, const Color(0xFF1E120A), -amount)!;

final _cache = <String, Future<Color?>>{};

/// Kapak görselinin baskın rengi; görsel açılamazsa null.
/// Sonuç uygulama açık kaldıkça hatırlanır, başarısızlık hatırlanmaz.
Future<Color?> coverColor(String url) => _cache.putIfAbsent(url, () async {
  final color = await _load(url);
  if (color == null) unawaited(_cache.remove(url));
  return color;
});

Future<Color?> _load(String url) {
  final done = Completer<Color?>();
  final stream = ResizeImage(
    NetworkImage(url),
    width: 32,
  ).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) async {
      stream.removeListener(listener);
      try {
        final data = await info.image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        done.complete(data == null ? null : dominantColor(data));
      } on Object {
        done.complete(null);
      } finally {
        info.dispose();
      }
    },
    onError: (_, _) {
      stream.removeListener(listener);
      if (!done.isCompleted) done.complete(null);
    },
  );
  stream.addListener(listener);
  return done.future;
}

/// RGBA piksellerden baskın rengi seçer; canlı renkler gri ve beyaz
/// zeminlere göre daha ağır basar.
Color? dominantColor(ByteData rgba) {
  final buckets = <int, List<double>>{};
  for (var i = 0; i + 3 < rgba.lengthInBytes; i += 4) {
    if (rgba.getUint8(i + 3) < 128) continue;
    final r = rgba.getUint8(i), g = rgba.getUint8(i + 1);
    final b = rgba.getUint8(i + 2);
    final hi = [r, g, b].reduce((a, c) => a > c ? a : c);
    final lo = [r, g, b].reduce((a, c) => a < c ? a : c);
    final weight = 0.25 + (hi - lo) / 255 * 2;
    final sum = buckets.putIfAbsent(
      (r >> 5) << 6 | (g >> 5) << 3 | b >> 5,
      () => [0, 0, 0, 0],
    );
    sum[0] += r * weight;
    sum[1] += g * weight;
    sum[2] += b * weight;
    sum[3] += weight;
  }
  if (buckets.isEmpty) return null;
  final best = buckets.values.reduce((a, b) => a[3] >= b[3] ? a : b);
  final color = Color.fromARGB(
    255,
    best[0] ~/ best[3],
    best[1] ~/ best[3],
    best[2] ~/ best[3],
  );
  // Rafın sıcak tonlarıyla uyum için aşırı parlak ve koyu uçları yumuşat.
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withSaturation(hsl.saturation.clamp(0.0, 0.62))
      .withLightness(hsl.lightness.clamp(0.2, 0.86))
      .toColor();
}
