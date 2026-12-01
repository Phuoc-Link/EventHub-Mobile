import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/models/user_model.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import 'models/update_profile_input.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(dioProvider));
});

class ProfileRepository {
  const ProfileRepository(this._dio);

  final Dio _dio;

  Future<UserModel> update(
    UpdateProfileInput input, {
    CancelToken? cancelToken,
  }) async {
    final avatar = input.avatar;
    if (avatar != null && input.removeAvatar) {
      throw ArgumentError('Choose either replacing or removing the avatar.');
    }

    final Response<Object?> response;
    try {
      if (avatar == null) {
        response = await _dio.patch<Object?>(
          ApiEndpoints.me,
          data: {
            'full_name': ?input.fullName,
            if (input.updateAddress) 'address': input.address,
            if (input.removeAvatar) 'remove_avatar': true,
          },
          cancelToken: cancelToken,
        );
      } else {
        response = await _dio.post<Object?>(
          ApiEndpoints.me,
          data: FormData.fromMap({
            '_method': 'PATCH',
            'full_name': ?input.fullName,
            // Laravel đổi trường văn bản rỗng của multipart thành null.
            if (input.updateAddress) 'address': input.address ?? '',
            'avatar': MultipartFile.fromBytes(
              avatar.bytes,
              filename: avatar.filename,
              contentType: DioMediaType.parse(avatar.mimeType),
            ),
          }),
          cancelToken: cancelToken,
        );
      }
    } on DioException catch (error) {
      throw mapDioException(error);
    }

    try {
      if (response.data case {'data': final Map<String, dynamic> data}) {
        return UserModel.fromJson(data);
      }
      throw const FormatException('Missing profile data.');
    } on FormatException {
      throw ApiException(
        httpStatus: response.statusCode ?? 0,
        code: 'INVALID_RESPONSE',
        message: AppStrings.invalidAuthResponse,
      );
    }
  }
}
