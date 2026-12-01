import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/models/upload_image.dart';
import 'package:mobile/features/profile/data/models/update_profile_input.dart';
import 'package:mobile/features/profile/data/profile_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

Response<Object?> _profileResponse() => Response(
  requestOptions: RequestOptions(path: '/me'),
  statusCode: 200,
  data: {
    'data': {
      'id': 7,
      'full_name': 'Nguyễn An',
      'email': 'an@example.test',
      'role': 'user',
      'avatar_url': null,
      'address': null,
    },
  },
);

void main() {
  late _MockDio dio;
  late ProfileRepository profiles;

  setUp(() {
    dio = _MockDio();
    profiles = ProfileRepository(dio);
  });

  test(
    'JSON keeps an omitted address and sends null for an explicit clear',
    () async {
      when(
        () => dio.patch<Object?>(
          '/me',
          data: any(named: 'data'),
          cancelToken: null,
        ),
      ).thenAnswer((_) async => _profileResponse());

      final renamed = await profiles.update(
        const UpdateProfileInput(fullName: 'Nguyễn An'),
      );
      final cleared = await profiles.update(
        const UpdateProfileInput(updateAddress: true, removeAvatar: true),
      );

      final bodies = verify(
        () => dio.patch<Object?>(
          '/me',
          data: captureAny(named: 'data'),
          cancelToken: null,
        ),
      ).captured;
      expect(bodies, [
        {'full_name': 'Nguyễn An'},
        {'address': null, 'remove_avatar': true},
      ]);
      expect(renamed.fullName, 'Nguyễn An');
      expect(cleared.address, isNull);
      expect(cleared.avatarUrl, isNull);
    },
  );

  test('avatar upload uses multipart POST and can clear the address in the same write', () async {
    when(
      () =>
          dio.post<Object?>('/me', data: any(named: 'data'), cancelToken: null),
    ).thenAnswer((_) async => _profileResponse());
    final bytes = Uint8List.fromList([137, 80, 78, 71]);

    await profiles.update(
      UpdateProfileInput(
        fullName: 'Nguyễn An',
        updateAddress: true,
        avatar: UploadImage(
          bytes: bytes,
          filename: 'avatar.png',
          mimeType: 'image/png',
        ),
      ),
    );

    final body =
        verify(
              () => dio.post<Object?>(
                '/me',
                data: captureAny(named: 'data'),
                cancelToken: null,
              ),
            ).captured.single
            as FormData;
    expect(Map.fromEntries(body.fields), {
      '_method': 'PATCH',
      'full_name': 'Nguyễn An',
      'address': '',
    });
    final file = body.files.single;
    expect(file.key, 'avatar');
    expect(file.value.filename, 'avatar.png');
    expect(file.value.contentType.toString(), 'image/png');
    expect(
      await file.value.finalize().expand((chunk) => chunk).toList(),
      bytes,
    );
  });
}
