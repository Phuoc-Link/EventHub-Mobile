import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/event_form_field_strings.dart';
import '../../../../core/widgets/event_cover.dart';
import '../../data/models/event_image.dart';

class ImagePickerField extends StatefulWidget {
  const ImagePickerField({
    super.key,
    required this.image,
    required this.onChanged,
    this.error,
    this.enabled = true,
    this.pickImage,
    this.onPickingChanged,
    this.existingUrl,
  });

  final EventImage? image;
  final ValueChanged<EventImage?> onChanged;
  final String? error;
  final bool enabled;
  final Future<XFile?> Function()? pickImage;
  final ValueChanged<bool>? onPickingChanged;
  final String? existingUrl;

  @override
  State<ImagePickerField> createState() => _ImagePickerFieldState();
}

class _ImagePickerFieldState extends State<ImagePickerField> {
  static const _maxBytes = 5120 * 1024;

  bool _picking = false;
  String? _pickerError;

  Future<XFile?> _pickFromGallery() => ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1920,
    imageQuality: 85,
  );

  Future<void> _selectImage() async {
    if (_picking || !widget.enabled) return;
    setState(() {
      _picking = true;
      _pickerError = null;
    });
    widget.onPickingChanged?.call(true);

    try {
      final file = await (widget.pickImage ?? _pickFromGallery)();
      if (file == null || !mounted) return;
      if (await file.length() > _maxBytes) {
        _showError(EventFormFieldStrings.tooLargeCover);
        return;
      }

      final bytes = await file.readAsBytes();
      if (!mounted || !widget.enabled) return;
      if (bytes.length > _maxBytes) {
        _showError(EventFormFieldStrings.tooLargeCover);
        return;
      }

      // Kiểm tra dữ liệu sau khi trình chọn ảnh xử lý tệp vì tên tệp có thể sai.
      final format = _detectFormat(bytes);
      if (format == null) {
        _showError(EventFormFieldStrings.unsupportedCover);
        return;
      }

      widget.onChanged(
        EventImage(
          bytes: bytes,
          filename: 'cover.${format.extension}',
          mimeType: format.mimeType,
        ),
      );
    } on PlatformException {
      _showError(EventFormFieldStrings.coverUnavailable);
    } on FileSystemException {
      _showError(EventFormFieldStrings.coverUnavailable);
    } finally {
      if (mounted) {
        setState(() => _picking = false);
        widget.onPickingChanged?.call(false);
      }
    }
  }

  void _showError(String message) {
    if (mounted) setState(() => _pickerError = message);
  }

  void _removeImage() {
    setState(() => _pickerError = null);
    widget.onChanged(null);
  }

  static ({String extension, String mimeType})? _detectFormat(Uint8List bytes) {
    bool startsWithBytes(List<int> signature, [int offset = 0]) {
      if (bytes.length < offset + signature.length) return false;
      for (var index = 0; index < signature.length; index++) {
        if (bytes[offset + index] != signature[index]) return false;
      }
      return true;
    }

    if (startsWithBytes(const [0xff, 0xd8, 0xff])) {
      return (extension: 'jpg', mimeType: 'image/jpeg');
    }
    if (startsWithBytes(const [
      0x89,
      0x50,
      0x4e,
      0x47,
      0x0d,
      0x0a,
      0x1a,
      0x0a,
    ])) {
      return (extension: 'png', mimeType: 'image/png');
    }
    if (startsWithBytes('RIFF'.codeUnits) &&
        startsWithBytes('WEBP'.codeUnits, 8)) {
      return (extension: 'webp', mimeType: 'image/webp');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canChoose = widget.enabled && !_picking;
    final image = widget.image;
    final existingUrl = widget.existingUrl;
    final error = _pickerError ?? widget.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(EventFormFieldStrings.cover, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Material(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: image == null && existingUrl != null
                ? EventCover(url: existingUrl)
                : image == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: OutlinedButton.icon(
                        onPressed: canChoose ? _selectImage : null,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text(EventFormFieldStrings.chooseCover),
                      ),
                    ),
                  )
                : Image.memory(
                    image.bytes,
                    fit: BoxFit.cover,
                    semanticLabel: EventFormFieldStrings.coverPreview,
                    errorBuilder: (_, _, _) => const Center(
                      child: Text(EventFormFieldStrings.coverUnavailable),
                    ),
                  ),
          ),
        ),
        if (image != null || existingUrl != null)
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: canChoose ? _selectImage : null,
                icon: const Icon(Icons.collections_outlined),
                label: const Text(EventFormFieldStrings.changeCover),
              ),
              TextButton.icon(
                onPressed: canChoose ? _removeImage : null,
                icon: const Icon(Icons.delete_outline),
                label: const Text(EventFormFieldStrings.removeCover),
              ),
            ],
          ),
        if (_picking)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(
              semanticsLabel: EventFormFieldStrings.loadingCover,
            ),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
