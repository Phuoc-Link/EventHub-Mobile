enum EventStatus {
  open('mo_dang_ky', 'Mở đăng ký'),
  closed('dong_dang_ky', 'Đóng đăng ký'),
  ended('da_ket_thuc', 'Đã kết thúc'),
  cancelled('da_huy', 'Đã hủy'),
  unknown(null, 'Không xác định');

  const EventStatus(this.apiValue, this.label);

  factory EventStatus.fromJson(String? value) => values.firstWhere(
    (status) => status.apiValue == value,
    orElse: () => unknown,
  );

  final String? apiValue;
  final String label;
}

enum ScheduleStatus {
  open('mo_dang_ky', 'Mở đăng ký'),
  full('dong_dang_ky', 'Đã đầy'),
  ongoing('dang_dien_ra', 'Đang diễn ra'),
  ended('da_ket_thuc', 'Đã kết thúc'),
  unknown(null, 'Không xác định');

  const ScheduleStatus(this.apiValue, this.label);

  factory ScheduleStatus.fromJson(String? value) => values.firstWhere(
    (status) => status.apiValue == value,
    orElse: () => unknown,
  );

  final String? apiValue;
  final String label;
}

enum RegistrationStatus {
  active('da_dang_ky', 'Đã đăng ký'),
  cancelled('da_huy_dang_ky', 'Đã hủy đăng ký'),
  unknown(null, 'Không xác định');

  const RegistrationStatus(this.apiValue, this.label);

  factory RegistrationStatus.fromJson(String? value) => values.firstWhere(
    (status) => status.apiValue == value,
    orElse: () => unknown,
  );

  final String? apiValue;
  final String label;
}
