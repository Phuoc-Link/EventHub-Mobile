import 'image_upload_field.dart';

class AvatarPickerField extends ImageUploadField {
  const AvatarPickerField({
    super.key,
    required super.image,
    required super.onChanged,
    super.existingUrl,
    super.error,
    super.enabled,
    super.pickImage,
    super.onPickingChanged,
  }) : super.avatar();
}
