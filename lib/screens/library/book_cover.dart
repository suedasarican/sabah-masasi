import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/book.dart';

/// Kitap kapağı. Görsel yoksa ya da yüklenemezse baş harfle bir kapak çizer.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    this.book,
    this.url,
    this.title,
    this.width = 56,
  });

  final Book? book;
  final String? url;
  final String? title;
  final double width;

  @override
  Widget build(BuildContext context) {
    final imageUrl = url ?? book?.thumbnailUrl;
    final name = title ?? book?.title ?? '?';
    final height = width * 1.5;
    final fallback = Container(
      width: width,
      height: height,
      color: AppColors.latte,
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: TextStyle(
          fontFamily: AppFonts.serif,
          fontSize: width * 0.45,
          fontWeight: FontWeight.w700,
          color: AppColors.espresso,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: imageUrl == null
          ? fallback
          : Image.network(
              imageUrl,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : fallback,
            ),
    );
  }
}
