# AGENTS.md — Quy tắc làm việc cho AI xây dựng ứng dụng Flutter EventHub

Đọc file này trước, sau đó đọc `prompt-mobile.md` (đặc tả). Khi hai file mâu thuẫn, hỏi người dùng, không tự chọn.

## 1. Nguồn sự thật
- Hợp đồng API: ưu tiên `../backend/README.md` và `prompt-backend.md` (mục 3, 6, 8) nếu có trên máy; không có thì dùng repo `Phuoc-Link/EventHub-Backend`. Không mở được thì báo người dùng đính kèm file, không đoán. Quy tắc nghiệp vụ ở mục 3 là chuẩn.
- Phạm vi: UC01–UC18 (số hiệu theo `PHAM-VI.md`). Thông báo hiển thị trong app. QR, thông báo đẩy, điểm rèn luyện và đồng bộ lịch nằm ngoài phạm vi hiện tại.
- Đây là ứng dụng quản lý và đăng ký sự kiện nói chung: giao diện không nhắc "sinh viên" hay tên trường.
- Nếu API khác tài liệu hoặc thiếu trường, ghi vào mục "Sai lệch API" và hỏi người dùng. Khi người dùng duyệt thay đổi liên quan đến cả hai phần, đọc thêm `backend/AGENTS.md` và cập nhật hợp đồng ở cả hai dự án.

## 2. Quy trình
1. Mỗi giai đoạn: nêu kế hoạch ngắn → làm → chạy kiểm tra → báo cáo → **dừng chờ người dùng đồng ý** rồi mới sang giai đoạn kế tiếp.
2. Không làm trước phần của giai đoạn sau. Không thêm thư viện ngoài danh sách trong đặc tả khi chưa hỏi.
3. Gặp chỗ không rõ: hỏi một câu ngắn kèm phương án đề xuất. Việc nhỏ, đổi lại dễ thì tự quyết và ghi vào bảng "Quyết định phát sinh" (README mobile).
4. Commit theo Conventional Commits (`feat:`, `fix:`, `test:`, `docs:`, `chore:`), mỗi commit một việc. Không commit file khóa ký, `.env`, token.

## 3. Quy ước mã
- Dart null-safety, `flutter analyze` không cảnh báo, `dart format` sạch.
- Cấu trúc feature-first theo đặc tả (data + presentation). Giao diện không gọi `dio` trực tiếp; đi qua repository → provider. Danh sách phân trang dùng chung `paginated_notifier`, không viết lại từng màn.
- Chuỗi hiển thị cho người dùng bằng tiếng Việt, gom vào một nơi (`core/l10n/strings.dart` hoặc tương đương). Tên biến, lớp và comment kỹ thuật bằng tiếng Anh hoặc tiếng Việt không dấu nhất quán; comment giải thích "vì sao" bằng tiếng Việt có dấu, ngắn.
- Không hard-code địa chỉ máy chủ, token, mật khẩu. Token lưu bằng `flutter_secure_storage`.
- Không dùng `print`; dùng `debugPrint` có điều kiện hoặc logger nhỏ, không log token và mật khẩu.
- Mọi thao tác ghi: khóa nút khi đang gửi, không gửi hai lần.
- Tìm địa điểm qua API EventHub. Form giữ phần địa chỉ do chủ nhập và mã địa điểm tùy chọn. Hiển thị nguồn Google Maps cạnh gợi ý và bảo toàn ô nhập tay khi gợi ý lỗi.
- Làm mới danh sách và số chưa đọc theo phiên hiện tại. Kiểm thử thông báo hủy chỉ hiển thị nội dung và thông báo của buổi đã xóa vẫn đọc được.

## 4. Báo cáo cuối mỗi giai đoạn
Dùng đúng nhãn, chỉ ghi nhãn nào đã thật sự làm:
- `[Đã viết code]` file chính đã thêm/sửa.
- `[Đã chạy flutter analyze]` / `[Đã chạy dart format]` / `[Đã chạy flutter test]`: dán kết quả (số test đạt/lỗi).
- `[Đã chạy thử trên emulator/thiết bị]`: nêu thiết bị, kịch bản đã bấm, kết quả. Nếu không chạy được thì ghi `[Chưa chạy thử trên máy]` và nói lý do. Không viết "đã hoạt động" khi chưa chạy.
- **Sai lệch API** (nếu có), **Quyết định phát sinh**, **Việc cần người dùng làm** (ví dụ bật backend, đổi `API_BASE_URL`).
- Cuối báo cáo: đối chiếu các mục nghiệm thu của giai đoạn, nêu mục nào chưa đạt.

## 5. Trung thực
- Không bịa kết quả test, không nói "tương thích" khi chưa kiểm tra.
- Không bỏ qua hoặc sửa test cho qua. Test hỏng thì báo và sửa nguyên nhân.
- Nếu không build được (thiếu SDK, thiếu thiết bị), nói thẳng và nêu phần đã kiểm tra được bằng `flutter analyze`/`flutter test`.
