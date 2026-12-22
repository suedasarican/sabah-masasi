import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../state/journal_provider.dart';
import 'journal_lock.dart';
import 'notebook.dart';

/// Sayfaya iliştirilmiş, beyaz kenarlı fotoğraf.
class JournalPhoto extends StatefulWidget {
  const JournalPhoto(
    this.name, {
    super.key,
    this.size = 84,
    this.angle = 0,
    this.openable = false,
  });

  final String name;
  final double size;
  final double angle;

  /// Dokununca tam ekran açılır.
  final bool openable;

  @override
  State<JournalPhoto> createState() => _JournalPhotoState();
}

class _JournalPhotoState extends State<JournalPhoto> {
  late Future<Uint8List?> _bytes = _load();

  Future<Uint8List?> _load() =>
      context.read<JournalProvider>().photos.read(widget.name);

  @override
  void didUpdateWidget(JournalPhoto old) {
    super.didUpdateWidget(old);
    if (old.name != widget.name) _bytes = _load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        final missing =
            snapshot.connectionState == ConnectionState.done && bytes == null;
        return Transform.rotate(
          angle: widget.angle,
          child: GestureDetector(
            onTap: widget.openable && bytes != null
                ? () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _PhotoScreen(bytes: bytes),
                    ),
                  )
                : null,
            child: Semantics(
              image: true,
              label: 'Günlük fotoğrafı',
              child: Container(
                width: widget.size,
                height: widget.size * 1.12,
                padding: EdgeInsets.fromLTRB(5, 5, 5, widget.size * 0.14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Paper.shadow.withValues(alpha: 0.25),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: bytes == null
                    ? ColoredBox(
                        color: AppColors.foam,
                        child: missing
                            ? const Icon(
                                Icons.broken_image_outlined,
                                color: AppColors.muted,
                              )
                            : null,
                      )
                    : Image.memory(
                        bytes,
                        fit: BoxFit.cover,
                        cacheWidth:
                            (widget.size *
                                    MediaQuery.devicePixelRatioOf(context) *
                                    1.4)
                                .round(),
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.broken_image_outlined,
                          color: AppColors.muted,
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PhotoScreen extends StatelessWidget {
  const _PhotoScreen({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return JournalGate(
      child: Scaffold(
        backgroundColor: AppColors.ink,
        appBar: AppBar(
          backgroundColor: AppColors.ink,
          foregroundColor: AppColors.paper,
        ),
        body: Center(child: InteractiveViewer(child: Image.memory(bytes))),
      ),
    );
  }
}
