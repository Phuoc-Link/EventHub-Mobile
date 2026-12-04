abstract final class AppStrings {
  static const appName = 'EventHub';

  static const explore = 'Khám phá';
  static const registered = 'Đã đăng ký';
  static const manage = 'Quản lý';
  static const manageEvents = 'Quản lý sự kiện';
  static const profile = 'Hồ sơ';
  static const createEvent = 'Tạo sự kiện';
  static const profileAddress = 'Địa chỉ';
  static const noAddress = 'Chưa có địa chỉ';

  static const checkingSession = 'Đang kiểm tra phiên đăng nhập…';
  static const sessionExpired = 'Phiên đăng nhập đã hết hạn';
  static const authError =
      'Không thể kiểm tra phiên đăng nhập. Vui lòng thử lại.';
  static const invalidAuthResponse =
      'Máy chủ trả dữ liệu tài khoản không hợp lệ. Vui lòng thử lại.';
  static const tokenStorageError =
      'Không thể lưu phiên đăng nhập trên thiết bị. Vui lòng thử lại.';
  static const logoutStorageError =
      'Không thể xóa phiên trên thiết bị. Vui lòng thử lại.';
  static const logOut = 'Đăng xuất';
  static const confirmLogOutTitle = 'Đăng xuất khỏi EventHub?';
  static const confirmLogOutMessage =
      'Bạn sẽ cần đăng nhập lại để tiếp tục sử dụng ứng dụng.';
  static const cancel = 'Hủy';
  static const tryAgain = 'Thử lại';

  static const signInTitle = 'Đăng nhập EventHub';
  static const signIn = 'Đăng nhập';
  static const signingIn = 'Đang đăng nhập…';
  static const createAccountTitle = 'Tạo tài khoản EventHub';
  static const signUp = 'Đăng ký';
  static const signingUp = 'Đang đăng ký…';
  static const signUpLink = 'Chưa có tài khoản? Đăng ký';
  static const signInLink = 'Đã có tài khoản? Đăng nhập';
  static const accountCreated = 'Đã tạo tài khoản. Bạn có thể đăng nhập.';

  static const fullName = 'Họ và tên';
  static const email = 'Email';
  static const password = 'Mật khẩu';
  static const passwordConfirmation = 'Xác nhận mật khẩu';
  static const showPassword = 'Hiện mật khẩu';
  static const hidePassword = 'Ẩn mật khẩu';

  static const enterFullName = 'Vui lòng nhập họ và tên.';
  static const fullNameLength = 'Họ và tên phải từ 2 đến 100 ký tự.';
  static const enterEmail = 'Vui lòng nhập email.';
  static const invalidEmail = 'Vui lòng nhập email hợp lệ.';
  static const emailLength = 'Email không được dài quá 254 ký tự.';
  static const enterPassword = 'Vui lòng nhập mật khẩu.';
  static const passwordTooShort = 'Mật khẩu cần ít nhất 8 ký tự.';
  static const passwordTooLong = 'Mật khẩu không được dài quá 72 byte.';
  static const invalidPassword = 'Mật khẩu có ký tự không hợp lệ.';
  static const confirmPassword = 'Vui lòng xác nhận mật khẩu.';
  static const passwordMismatch = 'Mật khẩu xác nhận không khớp.';
  static const invalidCredentials = 'Email hoặc mật khẩu không chính xác.';

  static const networkUnavailable =
      'Không kết nối được máy chủ. Kiểm tra mạng và thử lại.';
  static const unexpectedError = 'Đã xảy ra lỗi. Vui lòng thử lại.';
  static const fileTooLarge = 'Tệp quá lớn.';
  static const retryLater =
      'Bạn đã gửi quá nhiều yêu cầu. Vui lòng thử lại sau.';
  static const missingApiBaseUrl =
      'Thiếu API_BASE_URL. Hãy truyền địa chỉ backend bằng '
      '--dart-define=API_BASE_URL=... khi chạy hoặc build ứng dụng.';
  static const invalidApiBaseUrl =
      'API_BASE_URL phải là địa chỉ HTTP hoặc HTTPS hợp lệ, '
      'không chứa thông tin đăng nhập, tham số hay phần neo.';
  static const requiresHttps =
      'API_BASE_URL phải dùng HTTPS khi chạy ngoài chế độ debug.';

  static const eventDetails = 'Chi tiết sự kiện';
  static const eventSchedule = 'Lịch trình';
  static const aboutEvent = 'Giới thiệu sự kiện';
  static const eventOrganizer = 'Người tổ chức';
  static const noEventSchedules = 'Sự kiện chưa có lịch trình.';
  static const openDirections = 'Chỉ đường';
  static const directionsUnavailable = 'Không mở được Google Maps.';
  static const eventNotFound = 'Không tìm thấy sự kiện.';
  static const readFailed = 'Không tải được dữ liệu.';
  static const goBack = 'Quay lại';
  static const loadingDetails = 'Đang tải chi tiết sự kiện';
  static const invalidEventResponse =
      'Máy chủ trả dữ liệu sự kiện không hợp lệ.';
  static const alreadyRegistered = 'Bạn đã đăng ký';
  static const registerSchedule = 'Đăng ký';
  static const registerScheduleAgain = 'Đăng ký lại';
  static const cancelRegistration = 'Hủy đăng ký';
  static const confirmRegistrationCancellation = 'Hủy đăng ký?';
  static const keepRegistration = 'Giữ đăng ký';
  static const savingRegistration = 'Đang gửi yêu cầu';

  static String retryAfter(int seconds) => 'Thử lại sau $seconds giây';

  static String registrationCount(int registered, int capacity) =>
      '$registered / $capacity chỗ đã đăng ký';

  static String remainingSeats(int count) => 'Còn $count chỗ';

  static String registrationSaved(String date) => 'Đã đăng ký ngày $date.';

  static String registrationCancelled(String date) =>
      'Đã hủy đăng ký ngày $date.';

  static String registrationCancellationQuestion(String date) =>
      'Bạn muốn hủy đăng ký buổi ngày $date?';
}
