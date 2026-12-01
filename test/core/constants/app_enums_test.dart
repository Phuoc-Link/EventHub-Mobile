import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/constants/app_enums.dart';

void main() {
  test('distinguishes event, schedule and registration status labels', () {
    expect(EventStatus.fromJson('dong_dang_ky').label, 'Đóng đăng ký');
    expect(ScheduleStatus.fromJson('dong_dang_ky').label, 'Đã đầy');
    expect(
      RegistrationStatus.fromJson('da_huy_dang_ky').label,
      'Đã hủy đăng ký',
    );
    expect(RegistrationStatus.fromJson('da_huy'), RegistrationStatus.unknown);
  });

  test('shows a neutral label for an unknown API status', () {
    expect(EventStatus.fromJson('new_status'), EventStatus.unknown);
    expect(ScheduleStatus.fromJson(null), ScheduleStatus.unknown);
    expect(RegistrationStatus.fromJson(null).label, 'Không xác định');
  });
}
