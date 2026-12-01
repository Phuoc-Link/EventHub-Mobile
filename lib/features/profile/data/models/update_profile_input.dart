import '../../../../core/models/upload_image.dart';

final class UpdateProfileInput {
  const UpdateProfileInput({
    this.fullName,
    this.address,
    this.updateAddress = false,
    this.avatar,
    this.removeAvatar = false,
  });

  final String? fullName;
  final String? address;
  // Khi gửi địa chỉ, null có nghĩa là xóa giá trị đã lưu.
  final bool updateAddress;
  final UploadImage? avatar;
  final bool removeAvatar;
}
