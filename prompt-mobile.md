# Đặc tả ứng dụng di động EventHub (Flutter, Android)

EventHub là ứng dụng di động cho đề tài niên luận “Ứng dụng quản lý và đăng ký sự kiện”. Ứng dụng dùng chung cho nhiều đối tượng. Giao diện, văn bản và dữ liệu mẫu do app chuẩn bị dùng ngôn ngữ trung tính, không dùng chữ “sinh viên”, mã số sinh viên, logo hoặc tên trường. App hiển thị nội dung sự kiện do API trả về nguyên văn.

Backend Laravel đã hoàn thành. Flutter sử dụng REST API hiện có. Quy tắc làm việc nằm trong `AGENTS.md`.

## 1. Phạm vi

Triển khai UC01–UC17 trên Android.

Ưu tiên đọc tài liệu backend trong `../backend/` nếu có. Nếu không có bản cục bộ, dùng các liên kết sau. Nếu không mở được tài liệu cần thiết, báo người dùng đính kèm tệp tương ứng.

- Số hiệu use case theo [PHAM-VI.md](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/PHAM-VI.md).
- Endpoint và cấu trúc JSON đối chiếu với [README backend](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/README.md) và [routes/api.php](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/routes/api.php).
- Quy tắc nghiệp vụ theo mục 3 của [prompt-backend.md](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/prompt-backend.md).

Các nhóm chức năng:

- **Tài khoản** — Đăng ký, đăng nhập, đăng xuất, xem và sửa hồ sơ, cập nhật ảnh đại diện.
- **Người tham gia** — Khám phá, tìm và lọc sự kiện, xem chi tiết, đăng ký và hủy đăng ký từng buổi, xem sự kiện đã đăng ký.
- **Chủ sự kiện** — Tạo, sửa, hủy, xóa sự kiện đã hủy, quản lý lịch nhiều buổi và ảnh bìa, xem danh sách người đăng ký từng buổi và các sự kiện mình đã tạo.

Ngoài phạm vi gồm chế độ ngoại tuyến, thông báo đẩy, QR, thêm vào lịch, iOS, máy tính bảng, quên mật khẩu và đa ngôn ngữ.

## 2. Công nghệ

- Dùng Flutter stable đang cài trên máy và Dart null-safety.
- Dùng `flutter_riverpod` không sinh mã, `go_router`, `dio`, `flutter_secure_storage`, `image_picker`, `flutter_localizations` từ Flutter SDK, `intl` và `cached_network_image`.
- Dùng `flutter_test` và `mocktail` để kiểm thử.
- Viết model bằng `fromJson`. Giữ cấu trúc feature-first với hai tầng `data` và `presentation`.
- Giao diện Material 3 có chế độ sáng và tối. Dùng một `ColorScheme.fromSeed` và giữ nhất quán khoảng cách, kiểu chữ và bo góc của thẻ.
- Tên hiển thị là **EventHub**. Giữ application ID hiện có `com.example.mobile`.
- Trong `MaterialApp.router`, đặt `locale: const Locale('vi')`, `supportedLocales: const [Locale('vi')]` và `localizationsDelegates: GlobalMaterialLocalizations.delegates` để các widget Material, gồm bộ chọn ngày giờ, hiển thị tiếng Việt. Khởi tạo `initializeDateFormatting('vi')` trước khi dùng `intl` để định dạng ngày giờ.

Cấu trúc thư mục đề xuất:

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── config/app_config.dart
│   ├── constants/
│   │   ├── api_endpoints.dart
│   │   ├── app_enums.dart
│   │   └── app_strings.dart
│   ├── network/
│   │   ├── dio_client.dart
│   │   ├── auth_interceptor.dart
│   │   └── api_exception.dart
│   ├── pagination/
│   │   ├── page_result.dart
│   │   └── paginated_notifier.dart
│   ├── router/
│   │   ├── app_router.dart
│   │   └── main_shell.dart
│   ├── storage/token_storage.dart
│   ├── theme/app_theme.dart
│   ├── utils/
│   │   ├── date_formatter.dart
│   │   └── snackbar_helper.dart
│   └── widgets/
│       ├── status_badge.dart
│       ├── network_image_box.dart
│       ├── empty_state_view.dart
│       ├── confirm_dialog.dart
│       └── loading_view.dart
└── features/
    ├── auth/
    │   ├── data/models/{user_model,login_result}.dart
    │   ├── data/auth_repository.dart
    │   └── presentation/
    │       ├── providers/auth_provider.dart
    │       └── screens/{splash,login,register}_screen.dart
    ├── events/
    │   ├── data/
    │   │   ├── models/{event_summary,my_event_summary,event_detail,schedule_model,creator_model}.dart
    │   │   ├── event_repository.dart
    │   │   └── event_request_builder.dart
    │   └── presentation/
    │       ├── providers/{explore,my_events,event_detail,event_form}_provider.dart
    │       ├── screens/{explore,event_detail,event_form,my_events}_screen.dart
    │       └── widgets/{event_card,schedule_item_card,schedule_form_tile,event_filter_sheet,image_picker_field,owner_actions_menu}.dart
    ├── registrations/
    │   ├── data/models/{registration_model,registered_event,participant_model}.dart
    │   ├── data/registration_repository.dart
    │   └── presentation/
    │       ├── providers/{my_registrations,registration_actions,participants}_provider.dart
    │       └── screens/{my_registrations,schedule_participants}_screen.dart
    └── profile/
        ├── data/profile_repository.dart
        └── presentation/screens/{profile,edit_profile}_screen.dart
test/
├── core/
└── features/
```

- `main.dart` khởi chạy app trong `ProviderScope`. `app.dart` cấu hình router, theme và locale.
- `core/widgets` chứa thành phần dùng chung. `EventCard` nằm trong `features/events` và được dùng cho cả ba danh sách. Mỗi màn chuẩn bị dữ liệu cho thẻ từ model đúng với endpoint. Màn chi tiết dùng `EventDetail`.
- Dùng chung `paginated_notifier` cho Khám phá, Sự kiện của tôi, Đã đăng ký và Người đăng ký. Hỗ trợ tải trang đầu, tải thêm, làm mới và xử lý lỗi.
- Dùng `flutter_secure_storage` để lưu token. Chuỗi hiển thị dùng chung và thông báo lỗi nằm trong `core/constants/app_strings.dart`.
- Có thể thêm hoặc gộp tệp nhỏ để phù hợp với quá trình triển khai. Giữ ranh giới giữa hai tầng và ghi thay đổi lớn vào mục **Quyết định phát sinh**.

## 3. Cấu hình môi trường

- Đọc địa chỉ gốc từ `API_BASE_URL` qua `--dart-define`. App tự nối `/api/v1`. Bản debug mặc định dùng `http://10.0.2.2:8000`. Bản release cần khai báo URL HTTPS. Nếu thiếu hoặc sai cấu hình, hiển thị thông báo rõ ràng trước khi gọi API.
- Emulator dùng `10.0.2.2:8000`. Điện thoại thật kết nối đến IP LAN của máy chạy backend. Hai thiết bị cần cùng mạng Wi-Fi. Chạy backend bằng `php artisan serve --host=0.0.0.0`.
- Khai báo quyền `INTERNET` trong manifest chính của Android. Chỉ bật `usesCleartextTraffic` trong manifest debug.
- Mặc định nghiệm thu và demo bằng `flutter run` hoặc APK debug kết nối backend local. Chỉ build và nghiệm thu APK release khi backend HTTPS đã triển khai.

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000
flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.10:8000
```

- `image_url` và `avatar_url` là URL tuyệt đối hoặc `null`. Cấu hình `APP_URL` của backend theo địa chỉ thiết bị truy cập được. Trong bản debug, nếu URL ảnh trả về trỏ tới `localhost` hoặc `127.0.0.1`, có thể dùng scheme, host và port từ `API_BASE_URL`, giữ nguyên đường dẫn và query. Ghi cách xử lý vào **Quyết định phát sinh**.
- Dùng trình chọn ảnh hệ thống của `image_picker`.

## 4. Lớp gọi API

- Dùng một `Dio` với `baseUrl = <API_BASE_URL>/api/v1` và header `Accept: application/json`. Timeout kết nối và nhận là 15 giây. Dùng timeout 60 giây khi tải ảnh.
- Interceptor gắn `Authorization: Bearer <token>` khi có token. Với `401` của endpoint cần xác thực, gọi callback `onUnauthorized` để xử lý phiên. Interceptor không import trực tiếp provider và bỏ qua cơ chế này với endpoint đăng nhập.
- Phản hồi thành công có dạng `{"data": ...}`. Danh sách có `data`, `meta` và `links`. Đọc `current_page`, `per_page`, `last_page`, `total` từ `meta`. Nếu `links.next` khác `null`, gọi trang `current_page + 1` cùng bộ lọc hiện tại.
- Ánh xạ lỗi `{code, message, errors?}` sang `ApiException(httpStatus, code, message, fieldErrors)`. Mất mạng hoặc timeout được ánh xạ thành `NetworkException`. Thông báo mặc định là “Không kết nối được máy chủ. Kiểm tra mạng và thử lại.” Áp dụng ngoại lệ cho thao tác tạo sự kiện như quy định dưới bảng.

| Tình huống | Hành vi |
|---|---|
| `401 UNAUTHENTICATED` khi gọi API cần xác thực | Xóa token, về Đăng nhập và báo phiên đã hết hạn. |
| `403 FORBIDDEN` | Hiện thông báo từ máy chủ. |
| `404 NOT_FOUND` | Với màn chi tiết, hiện “Không tìm thấy” và nút quay lại. Làm mới danh sách liên quan nếu phù hợp. |
| `422 INVALID_CREDENTIALS` | Hiện lỗi chung trong form đăng nhập. |
| `422 VALIDATION_FAILED` | Gắn `errors[field][0]` vào đúng ô. Ví dụ `schedules.0.capacity` là ô Sức chứa của buổi đầu tiên trong request. |
| `429 TOO_MANY_REQUESTS` | Đọc `Retry-After`, báo “Thử lại sau N giây” và vô hiệu hóa thao tác tương ứng trong thời gian đó. |
| `413 PAYLOAD_TOO_LARGE` | Báo “Tệp quá lớn”. Xử lý theo HTTP status kể cả khi body không phải JSON. |
| `500 INTERNAL_ERROR` và lỗi khác | Hiện thông báo chung. Cho thử lại với thao tác đọc. |
| `409` | Hiện thông báo từ máy chủ và xử lý theo bảng bên dưới. |

**Timeout khi tạo sự kiện:** Nếu `POST /events` bị timeout, mất kết nối trong lúc gửi hoặc trả lỗi `5xx`, giữ dữ liệu form và báo **Chưa xác nhận được kết quả**. Cho người dùng kiểm tra **Sự kiện của tôi** trước khi quyết định gửi lại. Không tự gửi lại yêu cầu tạo, vì lần đầu có thể đã tạo sự kiện thành công.

| Mã `409` | Hành vi |
|---|---|
| `SCHEDULE_FULL` | Tải lại chi tiết sự kiện để cập nhật số chỗ và nút đăng ký. |
| `SCHEDULE_NOT_EDITABLE`, `SCHEDULE_ALREADY_STARTED` | Tải lại chi tiết. Cập nhật nút theo cờ mới và trạng thái chỉ đọc của buổi trong form nếu phù hợp. |
| `EVENT_VERSION_CONFLICT` | Hiện hộp thoại “Sự kiện vừa được thay đổi” với nút “Tải lại dữ liệu mới”. Báo trước rằng tải lại sẽ thay phần dữ liệu đang nhập. |
| `EVENT_CANCELLED`, `EVENT_LOCKED` | Tải lại chi tiết và cập nhật nút. Nếu lỗi xảy ra khi lưu form sửa, báo lý do trước khi đóng form. |
| `SCHEDULE_HAS_ACTIVE_REGISTRATIONS`, `CAPACITY_BELOW_ACTIVE_REGISTRATIONS` | Gắn lỗi vào buổi liên quan nếu xác định được. Nếu không xác định được, hiện thông báo chung cho form. |
| `EVENT_NOT_CANCELLED`, `EVENT_HAS_ACTIVE_REGISTRATIONS` | Tải lại chi tiết và cập nhật nút Xóa. |

Dùng các cờ `can_register`, `can_cancel_registration`, `can_edit`, `can_cancel_event` và `can_delete` do server trả về để quyết định việc hiển thị hoặc bật nút. Server kiểm tra lại quyền và điều kiện khi nhận yêu cầu.

**Ngày giờ**

- API dùng ngày `DD-MM-YYYY`, giờ `HH:mm:ss` và timestamp `DD-MM-YYYY HH:mm:ss`. Các giá trị này biểu diễn giờ Việt Nam. Phân tích nghiêm ngặt và từ chối ngày giờ không tồn tại.
- Hiển thị theo `dd/MM/yyyy` và `HH:mm`, giữ giờ Việt Nam trên mọi thiết bị.
- Khi kiểm tra giờ bắt đầu ở tương lai, hiểu ngày giờ của buổi là UTC+7, chuyển thành mốc UTC rồi so sánh với giờ hiện tại theo UTC. Không dùng múi giờ của thiết bị để diễn giải giờ từ API.
- Bộ chọn giờ hiển thị `HH:mm`. Chỉ thêm `:00` khi người dùng chọn giờ mới hoặc đổi giờ. Với giờ lấy từ API mà người dùng giữ nguyên, gửi lại đủ `HH:mm:ss`, kể cả khi giây khác `00`.

## 5. Mô hình dữ liệu theo API

- `User`: `id`, `full_name`, `email`, `role`, `avatar_url`, `address`. `avatar_url` và `address` có thể là `null`.
- `POST /login` trả `data` gồm `token`, `token_type`, `expires_at` và `user`.
- `POST /register` trả `201` và `data` là `User`. Sau khi đăng ký thành công, chuyển về Đăng nhập với email điền sẵn.
- Dữ liệu chung của sự kiện gồm `id`, `title`, `image_url`, `status`, `created_at`, `cancelled_at`. `image_url` và `cancelled_at` có thể là `null`.

| Endpoint | Model | Trường bổ sung |
|---|---|---|
| `GET /events` | `EventSummary` | `representative_schedule` gồm `id`, `date`, `start_time`, `end_time`, `location`. Buổi đại diện có thể nằm ngoài khoảng ngày lọc. Dùng `status` cấp sự kiện cho nhãn trên thẻ. |
| `GET /me/events` | `MyEventSummary` | `schedules[]`, `can_edit`, `can_cancel_event`, `can_delete`. |
| `GET /me/registrations` | `RegisteredEvent` | `schedules[]` chỉ gồm các buổi người dùng còn đăng ký. Có thể gồm buổi đã kết thúc hoặc buổi của sự kiện đã hủy. |
| `GET /events/{id}` | `EventDetail` | `description`, `creator{id,full_name,email,avatar_url}`, `version`, `updated_at`, `schedules[]`, `can_edit`, `can_cancel_event`, `can_delete`. |

- `Schedule` trong chi tiết và danh sách cá nhân gồm `id`, `date`, `start_time`, `end_time`, `location`, `capacity`, `registered_count`, `remaining_slots`, `status`, `my_registration`, `can_register`, `can_cancel_registration`. `my_registration` là `null` nếu người dùng chưa từng đăng ký buổi đó.
- `Registration` gồm `id`, `schedule_id`, `status`, `registered_at`, `cancelled_at`. `cancelled_at` là `null` khi đăng ký còn hiệu lực.
- `Participant` gồm `id`, `user{id,full_name,email}`, `registered_at`.

| Loại | Mã | Nhãn |
|---|---|---|
| Sự kiện, buổi | `mo_dang_ky` | Mở đăng ký |
| Sự kiện | `dong_dang_ky` | Đóng đăng ký |
| Buổi | `dong_dang_ky` | Đã đầy |
| Buổi | `dang_dien_ra` | Đang diễn ra |
| Sự kiện, buổi | `da_ket_thuc` | Đã kết thúc |
| Sự kiện | `da_huy` | Đã hủy |
| Đăng ký | `da_dang_ky` | Đã đăng ký |
| Đăng ký | `da_huy_dang_ky` | Đã hủy đăng ký |

Model bỏ qua trường dư, chấp nhận `null` ở trường hợp lệ và ánh xạ mã trạng thái chưa biết thành `unknown`, hiển thị **Không xác định**.

## 6. Màn hình và luồng

Dùng `go_router` để chuyển hướng theo trạng thái đăng nhập. Thanh điều hướng dưới dùng `StatefulShellRoute` với bốn tab **Khám phá**, **Đã đăng ký**, **Sự kiện của tôi** và **Hồ sơ**.

1. **Khởi động:** Đọc token từ bộ nhớ an toàn. Nếu có token, gọi `GET /me`. `401` đưa về Đăng nhập. Khi lỗi mạng, hiển thị màn Thử lại và giữ token.
2. **Đăng nhập và đăng ký:** Kiểm tra định dạng email, mật khẩu bắt buộc, cho ẩn hoặc hiện mật khẩu. Form đăng ký gửi `full_name` (2–100 ký tự sau khi cắt khoảng trắng), `email` (tối đa 254 ký tự), `password` (tối thiểu 8 ký tự, tối đa 72 byte UTF-8) và `password_confirmation` khớp mật khẩu. Dùng phản hồi backend để hiển thị lỗi. Đối chiếu [RegisterRequest.php](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/app/Http/Requests/V1/Auth/RegisterRequest.php).
3. **Khám phá:** Hiển thị ảnh bìa, tiêu đề, trạng thái sự kiện, ngày giờ và địa điểm buổi đại diện. Tìm với `q` và debounce 400 ms. Bộ lọc có `status`, `start_date`, `end_date`. Trạng thái lọc gồm `mo_dang_ky`, `dong_dang_ky`, `da_ket_thuc`, `da_huy`. Khi bỏ lọc trạng thái, bỏ tham số `status` để xem sự kiện chưa hủy và còn buổi chưa kết thúc. Gửi ngày theo `DD-MM-YYYY`, kiểm tra từ ngày ≤ đến ngày nếu có cả hai. Hỗ trợ kéo để làm mới và tải thêm khi cuộn đến cuối.
4. **Chi tiết sự kiện:** Hiển thị ảnh, tiêu đề, trạng thái, mô tả, tên và email người tạo, cùng danh sách buổi. Mỗi buổi hiển thị ngày giờ, địa điểm, số người đăng ký, sức chứa, số chỗ còn lại và trạng thái. Hiện **Đăng ký** hoặc **Hủy đăng ký** theo `can_register` và `can_cancel_registration`. Buổi có đăng ký còn hiệu lực hiện nhãn **Đã đăng ký**. Sự kiện đã hủy có thông báo rõ ràng và vẫn cho hủy đăng ký nếu cờ cho phép. Hiện **Sửa**, **Hủy sự kiện**, **Xóa** theo cờ tương ứng. Hiện **Người đăng ký** ở từng buổi khi `creator.id == currentUser.id`, kể cả khi sự kiện đã hủy hoặc buổi đã kết thúc.
5. **Đăng ký và hủy đăng ký:** Gọi `POST /schedules/{id}/registration` với body rỗng khi đăng ký. Gọi `PATCH /schedules/{id}/registration` với đúng `{"status":"da_huy_dang_ky"}` khi hủy đăng ký. Chờ server xác nhận rồi tải lại chi tiết và làm mới tab **Đã đăng ký**.
6. **Đã đăng ký:** Gọi `GET /me/registrations`. Mỗi sự kiện dùng một thẻ, chỉ hiển thị các buổi API trả về cho người đang đăng nhập. Khi rỗng, hiện nút **Khám phá sự kiện**.
7. **Sự kiện của tôi:** Gọi `GET /me/events`. Hiển thị danh sách và nút **Tạo sự kiện**.
8. **Tạo và sửa sự kiện:** Dùng chung một form.
   - Tiêu đề 3–120 ký tự, mô tả bắt buộc tối đa 3.000 ký tự, ảnh bìa tùy chọn và 1–30 buổi.
   - Mỗi buổi có ngày, giờ bắt đầu, giờ kết thúc, địa điểm bắt buộc tối đa 200 ký tự và sức chứa từ 1 đến 1.000. Mỗi ngày chỉ có một buổi. Giờ kết thúc phải sau giờ bắt đầu trong cùng ngày. Buổi mới hoặc còn sửa được phải bắt đầu trong tương lai theo giờ Việt Nam.
   - Cho chọn, xem trước, thay và xóa ảnh bìa. Chấp nhận JPG, PNG và WebP tối đa 5.120 KiB. Có thể dùng `image_picker` với `maxWidth: 1920` và `imageQuality: 85` để giảm kích thước. Kiểm tra định dạng và dung lượng thực tế của tệp sau khi chọn. Nếu vẫn vượt giới hạn, yêu cầu chọn ảnh khác.
   - Khi sửa, nạp dữ liệu bằng `GET /events/{id}`. Gửi `version` và các trường thay đổi. Nếu đổi lịch, gửi toàn bộ `schedules`. Buổi cũ giữ `id`, buổi mới bỏ `id`. Buổi `dang_dien_ra` hoặc `da_ket_thuc` hiển thị chỉ đọc và gửi nguyên giá trị `id`, `date`, `start_time`, `end_time`, `location`, `capacity`. Bỏ buổi khỏi danh sách là yêu cầu xóa buổi. Hỏi xác nhận trước khi bỏ. Server từ chối xóa buổi còn người đăng ký.
   - Khi không tải ảnh mới, dùng JSON với `POST /events` để tạo hoặc `PATCH /events/{id}` để sửa. Khi tải ảnh mới, gửi multipart bằng `POST /events` khi tạo hoặc `POST /events/{id}` kèm `_method=PATCH` khi sửa. Trường file là `image`. Nếu gửi `schedules` trong multipart, gửi một trường văn bản chứa mảng JSON.
   - Xóa ảnh bằng `remove_image: true` trong JSON hoặc `remove_image=1` trong multipart. Mỗi yêu cầu dùng một thao tác ảnh. Hỏi xác nhận khi rời form còn thay đổi chưa lưu.
9. **Hủy sự kiện:** Hỏi xác nhận và nêu hệ quả. Gọi `PATCH /events/{id}` với đúng `{"status":"da_huy"}`.
10. **Xóa sự kiện:** Hiển thị thao tác khi `can_delete` là `true`. Sau khi xác nhận, gọi `DELETE /events/{id}` với body rỗng. Xóa thành công thì về **Sự kiện của tôi** và làm mới.
11. **Người đăng ký:** Gọi `GET /schedules/{id}/registrations`. Hiển thị tên, email, thời điểm đăng ký và tổng số từ `meta.total`. Hỗ trợ phân trang.
12. **Hồ sơ:** Hiển thị dữ liệu `GET /me`. Dùng `PATCH /me` với JSON để sửa `full_name` (2–100 ký tự), `address` (tối đa 255 ký tự) hoặc xóa ảnh bằng `remove_avatar: true`. Gửi `address: null` trong JSON để xóa địa chỉ. Khi tải avatar mới, dùng `POST /me` với multipart và trường file `avatar`, có thể kèm `_method=PATCH`. Avatar áp dụng cùng giới hạn loại tệp và dung lượng với ảnh bìa. Trường bỏ qua giữ nguyên giá trị. Sau khi lưu, cập nhật người dùng hiện tại trong `auth_provider`. Từ GĐ1, tab Hồ sơ có nút **Đăng xuất**. Sau khi xác nhận, gọi `POST /logout` với body rỗng và xóa token cục bộ kể cả khi API báo lỗi.

Ở GĐ1, lập bảng đối chiếu màn hình với UC01–UC17 theo `PHAM-VI.md` và đưa vào README mobile.

## 7. Quy tắc trải nghiệm

- Màn dữ liệu hiển thị trạng thái đang tải và lỗi có nút **Thử lại**. Với danh sách rỗng, hiển thị hướng dẫn hoặc hành động phù hợp.
- Hỏi xác nhận khi đăng xuất, hủy đăng ký, hủy sự kiện, xóa sự kiện, xóa buổi hoặc thoát form còn thay đổi chưa lưu.
- Vô hiệu hóa nút trong khi gửi yêu cầu ghi để tránh bấm hai lần. Form cuộn được khi bàn phím mở.
- Sau thao tác ghi thành công, làm mới các provider liên quan trong Chi tiết, Khám phá, Đã đăng ký và Sự kiện của tôi.
- Dùng ảnh thay thế khi ảnh là `null` hoặc tải lỗi. Kiểm tra văn bản dài để tránh tràn giao diện.
- Nút biểu tượng có nhãn trợ năng. Vùng chạm tối thiểu 48 dp. Kiểm tra tương phản ở cả hai chế độ sáng và tối.

## 8. Kiểm thử

- **Unit test:** Phân tích và định dạng ngày giờ, từ chối ngày sai như `31-02`, so sánh với giờ hiện tại theo đúng múi giờ và giữ nguyên số giây của giờ chưa đổi. Kiểm thử ánh xạ lỗi API và thông báo.
- **Unit test model:** Dùng response mẫu của từng endpoint ở mục 5. Có ca Khám phá chứa `representative_schedule` và ca danh sách cá nhân hoặc chi tiết có `schedules`.
- **Unit test request builder:** Kiểm tra JSON và multipart, `version`, toàn bộ `schedules`, giữ `id` buổi cũ, bỏ `id` buổi mới, giữ nguyên giờ có giây khác `00` và gửi đúng `remove_image`.
- **Widget test:** Form đăng nhập hiện lỗi từ server, thẻ buổi hiện nút đúng cờ `can_*`, form sự kiện hiển thị buổi bị khóa ở chế độ chỉ đọc, và lỗi `422` tại `schedules.0.capacity` xuất hiện ở ô **Sức chứa** của buổi đầu tiên.
- Dùng `mocktail` để mô phỏng repository. Test tự động chạy độc lập với mạng.
- Rà thủ công theo mục 10 trên emulator hoặc điện thoại thật.

## 9. Giai đoạn

Dừng chờ xác nhận sau mỗi giai đoạn theo `AGENTS.md`.

1. **GĐ1 — Nền tảng và tài khoản:** Thiết lập trên dự án Flutter hiện có, gồm theme, locale tiếng Việt, router, cấu hình môi trường, lớp API, Splash, Đăng nhập, Đăng ký và tab Hồ sơ tối giản có nút Đăng xuất. Nghiệm thu khi đăng nhập được bằng `user1@eventhub.test`, mở lại app vẫn giữ phiên hợp lệ, token sai hoặc hết hạn đưa về Đăng nhập và đăng xuất xóa phiên cục bộ.
2. **GĐ2 — Khám phá và chi tiết:** Làm danh sách, tìm, lọc, phân trang và chi tiết. Chưa thêm nút ghi. Nghiệm thu khi danh sách mặc định chỉ hiện sự kiện chưa hủy còn buổi chưa kết thúc, lọc `da_ket_thuc` thấy **Gặp gỡ Cộng đồng** và lọc `da_huy` thấy hai sự kiện đã hủy trong dữ liệu demo nguyên trạng.
3. **GĐ3 — Đăng ký:** Làm đăng ký và hủy đăng ký từng buổi, cùng tab **Đã đăng ký**. Nghiệm thu khi buổi đầy ẩn nút Đăng ký, luồng đăng ký → hủy → đăng ký lại hoạt động và test mô phỏng `SCHEDULE_FULL` xác nhận app tải lại chi tiết.
4. **GĐ4 — Sự kiện của tôi và tạo:** Làm danh sách, form tạo, lịch nhiều buổi, ảnh và ánh xạ lỗi theo ô. Nghiệm thu khi chủ tạo được sự kiện hai buổi kèm ảnh, sự kiện xuất hiện trong **Sự kiện của tôi** và **Khám phá**, test `event_request_builder` đạt và test mô phỏng phản hồi `422 VALIDATION_FAILED` với `errors["schedules.0.capacity"]` hiển thị lỗi tại ô **Sức chứa** của buổi đầu tiên.
5. **GĐ5 — Sửa, hủy, xóa và người đăng ký:** Làm form sửa có `version` và buổi chỉ đọc, thao tác hủy, xóa và màn danh sách người đăng ký. Nghiệm thu khi lỗi lệch `version` mở hộp thoại tải lại, **Seminar Đã hủy còn đăng ký** ẩn nút Xóa đến khi người cuối hủy và chủ tải lại dữ liệu, còn **Buổi giao lưu Đã hủy** xóa được ngay. Dùng response mô phỏng để kiểm tra xử lý `EVENT_HAS_ACTIVE_REGISTRATIONS`.
6. **GĐ6 — Hồ sơ và hoàn thiện:** Hoàn thành sửa hồ sơ và avatar, rà trạng thái tải/rỗng/lỗi, chế độ tối và README mobile. Nghiệm thu khi sửa hồ sơ, thay và xóa avatar thành công, giao diện hiển thị đầy đủ trạng thái cần thiết và chạy trọn kịch bản mục 10. Demo qua LAN dùng APK debug theo mục 3. Khi backend HTTPS đã triển khai, thay URL ví dụ bằng URL thật, build release và thử kết nối.

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://eventhub.example.com
```

## 10. Kịch bản demo

Tài khoản seed gồm `owner@eventhub.test`, `user1@eventhub.test` và `user2@eventhub.test`. Mật khẩu của ba tài khoản demo là `password123`.

1. `user1` đăng nhập, tìm “hội thảo”, đăng ký một buổi, thấy buổi trong **Đã đăng ký**, hủy rồi đăng ký lại.
2. `user1` mở **Thực hành Thiết kế API**, kiểm tra nhãn **Đã đầy**, số chỗ còn lại bằng 0 và nút Đăng ký bị ẩn. Để thử `SCHEDULE_FULL` qua giao diện, chủ tạo một buổi tương lai có sức chứa 1. Hai người tham gia cùng mở chi tiết. Người thứ nhất lấy chỗ cuối, rồi người thứ hai bấm đăng ký từ màn chi tiết cũ. App báo hết chỗ và tải lại.
3. Chủ tạo sự kiện hai buổi kèm ảnh bìa. Kiểm tra sự kiện xuất hiện trong **Sự kiện của tôi** và **Khám phá**.
4. Chủ mở cùng một sự kiện trên hai thiết bị và lưu thay đổi mô tả từ thiết bị thứ nhất. Lưu từ form cũ trên thiết bị thứ hai để kiểm tra `EVENT_VERSION_CONFLICT`.
5. Chủ xem danh sách người đăng ký một buổi và đối chiếu tổng số.
6. Chủ hủy sự kiện vừa tạo khi còn buổi chưa bắt đầu. Sau đó mở **Seminar Đã hủy còn đăng ký** và kiểm tra nút Xóa bị ẩn. `user1` mở sự kiện từ **Đã đăng ký** và hủy đăng ký còn lại. Chủ tải lại chi tiết, thấy nút Xóa và xóa sự kiện.
7. Ngắt mạng khi đang dùng app. Kiểm tra app hiện thông báo kết nối và có thể phục hồi sau khi kết nối lại.
8. Đăng xuất rồi mở lại app. Kiểm tra app về màn Đăng nhập.

Nếu cần khôi phục dữ liệu mẫu, xác nhận `DB_DATABASE` trỏ đến CSDL demo riêng trước khi chạy `php artisan migrate:fresh --seed`. Lệnh này xóa toàn bộ bảng và dữ liệu của CSDL đích.

Một số nội dung của `DemoSeeder` hiện nhắc đến sinh viên hoặc trường. Dùng các mẫu đó để kiểm tra trạng thái trong môi trường dev. Chuẩn bị sự kiện có nội dung trung tính trên CSDL demo riêng khi trình bày.

## 11. Giao nộp

- Mã nguồn Flutter và `README.md` hướng dẫn chạy trên emulator, điện thoại thật và build APK. Giải thích `--dart-define`, quyền `INTERNET`, cấu hình cleartext ở bản debug, IP LAN và tường lửa cổng 8000.
- README có bảng đối chiếu UC01–UC17, mục **Quyết định phát sinh** và mục **Sai lệch API** khi có.
- Giữ chuỗi bí mật và APK ký thật ngoài Git.
- Nếu quá trình triển khai phát sinh thay đổi nghiệp vụ, hợp đồng API hoặc phạm vi đã được người dùng chấp thuận, cập nhật `prompt-mobile.md` cùng với thay đổi mã. Ghi quyết định hoặc sai lệch trong báo cáo giai đoạn và README mobile.