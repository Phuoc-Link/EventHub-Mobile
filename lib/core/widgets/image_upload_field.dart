import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/event_form_field_strings.dart';
import '../constants/image_upload_strings.dart';
import '../models/upload_image.dart';
import 'account_avatar.dart';
import 'event_cover.dart';

class ImageUploadField extends StatefulWidget {
  const ImageUploadField({
    super.key,
    required this.image,
    required this.onChanged,
    this.error,
    this.enabled = true,
    this.pickImage,
    this.onPickingChanged,
    this.existingUrl,
  }) : _isAvatar = false;

  const ImageUploadField.avatar({
    super.key,
    required this.image,
    required this.onChanged,
    this.error,
    this.enabled = true,
    this.pickImage,
    this.onPickingChanged,
    this.existingUrl,
  }) : _isAvatar = true;

  final bool _isAvatar;
  final UploadImage? image;
  final ValueChanged<UploadImage?> onChanged;
  final String? error;
  final bool enabled;
  final Future<XFile?> Function()? pickImage;
  final ValueChanged<bool>? onPickingChanged;
  final String? existingUrl;

  @override
  State<ImageUploadField> createState() => _ImageUploadFieldState();
}

class _ImageUploadFieldState extends State<ImageUploadField> {
  static const _maxBytes = 5120 * 1024;
  static const _avatarDiameter = 90.0;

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
        _showError(ImageUploadStrings.tooLarge);
        return;
      }

      final bytes = await file.readAsBytes();
      if (!mounted || !widget.enabled) return;
      if (bytes.length > _maxBytes) {
        _showError(ImageUploadStrings.tooLarge);
        return;
      }

      // Kiểm tra dữ liệu sau khi trình chọn ảnh xử lý tệp vì tên tệp có thể sai.
      final format = _detectFormat(bytes);
      if (format == null) {
        _showError(ImageUploadStrings.unsupportedType);
        return;
      }

      final filename = widget._isAvatar ? 'avatar' : 'cover';
      widget.onChanged(
        UploadImage(
          bytes: bytes,
          filename: '$filename.${format.extension}',
          mimeType: format.mimeType,
        ),
      );
    } on PlatformException {
      _showError(ImageUploadStrings.unavailable);
    } on FileSystemException {
      _showError(ImageUploadStrings.unavailable);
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
    final isAvatar = widget._isAvatar;
    final image = widget.image;
    final existingUrl = widget.existingUrl;
    final hasImage = image != null || existingUrl != null;
    final error = _pickerError ?? widget.error;

    return Column(
      crossAxisAlignment: isAvatar
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (isAvatar) ...[
          _avatarPreview(image, existingUrl),
          const SizedBox(height: 8),
        ] else ...[
          Text(EventFormFieldStrings.cover, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _coverPreview(theme, image, existingUrl, canChoose),
        ],
        if (isAvatar && !hasImage)
          TextButton.icon(
            onPressed: canChoose ? _selectImage : null,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text(ImageUploadStrings.chooseAvatar),
          ),
        if (hasImage)
          Wrap(
            alignment: isAvatar ? WrapAlignment.center : WrapAlignment.start,
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: canChoose ? _selectImage : null,
                icon: const Icon(Icons.collections_outlined),
                label: Text(
                  isAvatar
                      ? ImageUploadStrings.changeAvatar
                      : EventFormFieldStrings.changeCover,
                ),
              ),
              TextButton.icon(
                onPressed: canChoose ? _removeImage : null,
                icon: const Icon(Icons.delete_outline),
                label: Text(
                  isAvatar
                      ? ImageUploadStrings.removeAvatar
                      : EventFormFieldStrings.removeCover,
                ),
              ),
            ],
          ),
        if (_picking)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(
              semanticsLabel: isAvatar
                  ? ImageUploadStrings.loadingAvatar
                  : EventFormFieldStrings.loadingCover,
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

  Widget _avatarPreview(UploadImage? image, String? existingUrl) {
    if (image == null) {
      return Semantics(
        image: true,
        label: ImageUploadStrings.avatar,
        child: AccountAvatar(url: existingUrl, diameter: _avatarDiameter),
      );
    }
    return ClipOval(
      child: Image.memory(
        image.bytes,
        width: _avatarDiameter,
        height: _avatarDiameter,
        fit: BoxFit.cover,
        semanticLabel: ImageUploadStrings.avatarPreview,
        errorBuilder: (_, _, _) =>
            const AccountAvatar(diameter: _avatarDiameter),
      ),
    );
  }

  Widget _coverPreview(
    ThemeData theme,
    UploadImage? image,
    String? existingUrl,
    bool canChoose,
  ) {
    return AspectRatio(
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
    );
  }
}
