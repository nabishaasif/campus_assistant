import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/lost_found_item.dart';
import '../../theme/app_theme.dart';

/// Decodes a base64 photo once and keeps the bytes, so scrolling the list
/// does not decode the same picture again and again.
class _PhotoCache {
  static final _bytes = <String, Uint8List?>{};

  static Uint8List? bytesFor(LostFoundItem item) {
    final data = item.imageBase64;
    if (data == null) return null;
    final key = '${item.id}:${data.length}';
    return _bytes.putIfAbsent(key, () {
      if (_bytes.length > 60) _bytes.clear();
      try {
        return base64Decode(data);
      } on FormatException {
        return null;
      }
    });
  }
}

/// The picture of a lost or found report, or a tidy placeholder when the
/// poster did not add one (or the stored picture is broken).
///
/// Use [LostFoundPhoto.thumbnail] in list cards (a square) and
/// [LostFoundPhoto.banner] at the top of the detail sheet.
class LostFoundPhoto extends StatelessWidget {
  const LostFoundPhoto.thumbnail({
    super.key,
    required this.item,
    this.size = 88,
  }) : banner = false;

  const LostFoundPhoto.banner({super.key, required this.item})
    : banner = true,
      size = 0;

  final LostFoundItem item;
  final bool banner;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bytes = _PhotoCache.bytesFor(item);
    final radius = BorderRadius.circular(banner ? AppRadius.lg : AppRadius.md);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    Widget child;
    if (bytes == null) {
      child = _Placeholder(kind: item.kind, compact: !banner);
    } else {
      child = Image.memory(
        bytes,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        // Decode at the size it is shown, not the full stored size.
        cacheWidth: banner ? null : (size * dpr).round(),
        semanticLabel: 'Photo of ${item.title}',
        errorBuilder: (_, _, _) =>
            _Placeholder(kind: item.kind, compact: !banner),
      );
      if (banner) {
        child = GestureDetector(
          onTap: () => _openFullScreen(context, bytes),
          child: Stack(
            fit: StackFit.expand,
            children: [
              child,
              Positioned(
                right: 8,
                bottom: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_out_map, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Tap to enlarge',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }
    }

    final framed = ClipRRect(borderRadius: radius, child: child);
    if (banner) {
      // A real photo gets a 4:3 banner; the placeholder is a shorter strip
      // so an item without a picture does not waste half the sheet.
      return AspectRatio(
        aspectRatio: bytes == null ? 16 / 6 : 4 / 3,
        child: framed,
      );
    }
    return SizedBox.square(dimension: size, child: framed);
  }

  void _openFullScreen(BuildContext context, Uint8List bytes) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(item.title),
          ),
          body: Center(
            child: InteractiveViewer(
              maxScale: 4,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.kind, required this.compact});

  final LostFoundKind kind;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = kind == LostFoundKind.lost
        ? context.campus.danger
        : context.campus.success;
    final icon = kind == LostFoundKind.lost
        ? Icons.search
        : Icons.inventory_2_outlined;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.container,
            Color.lerp(accent.container, context.colors.surface, 0.55)!,
          ],
        ),
      ),
      child: Center(
        child: compact
            ? Icon(icon, size: 32, color: accent.onContainer)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 36, color: accent.onContainer),
                  const SizedBox(height: 6),
                  Text(
                    'No photo added',
                    style: context.textStyles.labelMedium?.copyWith(
                      color: accent.onContainer,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
