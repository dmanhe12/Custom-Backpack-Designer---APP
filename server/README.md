# PackCraft trên MySQL 8

Máy mới hãy làm theo [các bước cài đặt](#cài-mới-trên-máy-khác). Không chạy lại schema.sql và seed.sql trên database đang dùng.

## Chạy lại

Mở máy ảo Android rồi chạy từ thư mục gốc dự án trong PowerShell.

```powershell
./server/start.ps1 -Device emulator-5554
```

Giữ cửa sổ này mở trong lúc dùng app. Nếu adb có trong PATH, API vẫn chạy và chỉ khởi động lại máy ảo, chạy riêng `adb.exe -s emulator-5554 reverse tcp:43871 tcp:43871`. Kiểm tra bằng `(Invoke-RestMethod http://127.0.0.1:43871/catalog).products.Count`.

Bản debug đã cài trên máy ảo có bật sao lưu. Khi biên dịch lại, dùng `flutter run -d emulator-5554 --dart-define=PACKCRAFT_MYSQL=true`. Bản release và bản web không gửi dữ liệu.

## Phạm vi

- Flutter vẫn đọc dữ liệu cục bộ và dùng danh mục trong mã. Mỗi lần mở hoặc lưu thành công, app gửi bản sao một chiều đến API trên localhost. Nếu API tắt, mở lại app sau khi bật API và đăng nhập lại hồ sơ cần sao lưu. Không tự khôi phục từ MySQL.
- PUT /shop ghi toàn bộ hồ sơ, địa chỉ, yêu thích, giỏ và đơn mô phỏng theo từng tài khoản cục bộ. PUT /designs ghi thiết kế và bản nháp dùng chung trên thiết bị. Hai nhóm có mã riêng, vì vậy một thiết bị có thể tạo nhiều dòng profiles. Xóa dữ liệu ứng dụng sẽ làm mất mã liên kết.
- Mỗi lần ghi thay thế dữ liệu thuộc nhóm tương ứng trong một giao dịch. ID tự tăng của đơn và địa chỉ có thể thay đổi. Đây là bản sao trạng thái hiện tại, không lưu lịch sử phiên bản. Bảng reviews chưa có luồng ghi từ app.
- Chỉ dùng cho phát triển trên máy cá nhân. API chỉ nghe 127.0.0.1, không công khai cổng ra mạng. Không dùng cho đơn hàng thật.

## Cài mới trên máy khác

Trên Windows, cài Flutter kèm Dart 3.14.3 trở lên, Android SDK, Node.js 24, MySQL Server 8.0.18+ và MySQL Workbench. Khởi động MySQL trên cổng 3306. Trong PowerShell tại thư mục gốc chạy

```powershell
flutter pub get
npm.cmd ci --prefix server
```

Trong Workbench, kết nối localhost bằng tài khoản quản trị và kiểm tra chưa có schema packcraft. Chạy lần lượt [schema.sql](schema.sql) rồi [seed.sql](seed.sql), dừng nếu gặp lỗi. Kết quả mong đợi là 12 bảng, 9 mẫu, 5 chất liệu, 15 màu, 17 phụ kiện. File seed chỉ chứa danh mục dùng chung. Khi danh mục Flutter thay đổi có thể xuất lại bằng `flutter test server/catalog_test.dart` trước khi cài mới.

Tạo tài khoản riêng trên máy mới trong Workbench. Chạy từng câu, giữ mật khẩu MySQL tạo ở câu đầu để nhập vào bước tiếp theo. Nếu tài khoản đã tồn tại, dừng lại và kiểm tra với người quản trị.

```sql
CREATE USER 'packcraft_app'@'localhost' IDENTIFIED BY RANDOM PASSWORD;
GRANT SELECT, INSERT, UPDATE, DELETE ON packcraft.* TO 'packcraft_app'@'localhost';
SHOW STATUS LIKE 'Caching_sha2_password_rsa_public_key';
```

Lưu toàn bộ giá trị cột Value của câu cuối, gồm cả dòng BEGIN PUBLIC KEY và END PUBLIC KEY, dưới dạng văn bản nhiều dòng vào file public_key.pem trong thư mục Downloads. Sau đó chạy

```powershell
./server/configure.ps1 -PublicKey "$HOME/Downloads/public_key.pem"
npm.cmd test --prefix server
```

Script lưu cấu hình riêng trong %LOCALAPPDATA%/PackCraft. Không gửi db.json hoặc mật khẩu lên Git. Mở máy ảo, xem mã thiết bị bằng `flutter devices`, sau đó làm theo mục Chạy lại ở trên. Chạy API và Flutter ở hai cửa sổ PowerShell riêng.

Chạy `npm.cmd test --prefix server` để kiểm thử giao dịch với MySQL thật. Kiểm thử dùng hồ sơ ngẫu nhiên riêng và dọn hồ sơ sau khi chạy.
