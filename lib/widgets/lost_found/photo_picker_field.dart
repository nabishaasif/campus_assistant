import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../theme/app_theme.dart';
import '../../utils/image_compressor.dart';

/// Opens the camera or gallery and returns the raw bytes, or null when the
/// user backs out. Replaced in tests.
typedef PhotoSource = Future<Uint8List?> Function(ImageSource source);

Future<Uint8List?> _pickWithImagePicker(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    // A first cheap shrink by the platform; ImageCompressor does the rest.
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 85,
  );
  return file?.readAsBytes();
}

/// Optional photo for a Lost & Found report.
///
/// Shows an "Add a photo (optional)" box with Camera and Gallery buttons.
/// After picking, the picture is compressed and shown as a preview with
/// Change and Remove. [onChanged] gets the base64 JPEG, or null when the
/// photo is removed. Posting without a photo is always allowed.
class PhotoPickerField extends StatefulWidget {
  const PhotoPickerField({
    super.key,
    required this.onChanged,
    this.onBusyChanged,
    this.pick,
    this.compress,
  });

  final ValueChanged<String?> onChanged;

  /// True while the picture is being compressed (so the form can wait).
  final ValueChanged<bool>? onBusyChanged;
  final PhotoSource? pick;

  /// Turns picked bytes into base64 text; defaults to ImageCompressor.
  final Future<String> Function(Uint8List bytes)? compress;

  @override
  State<PhotoPickerField> createState() => _PhotoPickerFieldState();
}

class _PhotoPickerFieldState extends State<PhotoPickerField> {
  Uint8List? _preview;
  bool _busy = false;

  Future<void> _choose(ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    Uint8List? raw;
    try {
      raw = await (widget.pick ?? _pickWithImagePicker)(source);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            source == ImageSource.camera
                ? 'Could not open the camera. Check the app permission.'
                : 'Could not open your photos. Check the app permission.',
          ),
        ),
      );
      return;
    }
    if (raw == null || !mounted) return;

    _setBusy(true);
    try {
      final encoded = await (widget.compress ?? ImageCompressor.toBase64Jpeg)(
        raw,
      );
      if (encoded.length > ImageCompressor.maxBase64Length) {
        throw const FormatException('too big');
      }
      if (!mounted) return;
      setState(() => _preview = base64Decode(encoded));
      widget.onChanged(encoded);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('That picture could not be used. Try another one.'),
        ),
      );
    } finally {
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    if (mounted) setState(() => _busy = value);
    widget.onBusyChanged?.call(value);
  }

  void _remove() {
    setState(() => _preview = null);
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(AppRadius.lg);
    if (_busy) {
      return _frame(
        context,
        border,
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            SizedBox(height: 8),
            Text('Preparing photo...'),
          ],
        ),
      );
    }

    final preview = _preview;
    if (preview != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: border,
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.memory(
                preview,
                fit: BoxFit.cover,
                semanticLabel: 'Selected photo',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showSourceSheet(context),
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('Change photo'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextButton.icon(
                  onPressed: _remove,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove photo'),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return _frame(
      context,
      border,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.add_a_photo_outlined,
            size: 32,
            color: context.colors.onSurfaceVariant,
          ),
          const SizedBox(height: 6),
          Text('Add a photo (optional)', style: context.textStyles.titleSmall),
          const SizedBox(height: 2),
          Text(
            'A picture helps people recognise the item.',
            style: context.textStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => _choose(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Camera'),
              ),
              OutlinedButton.icon(
                onPressed: () => _choose(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _frame(BuildContext context, BorderRadius border, Widget child) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        borderRadius: border,
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Center(child: child),
    );
  }

  Future<void> _showSourceSheet(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) await _choose(source);
  }
}
