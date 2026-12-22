# Mẫu Laptop trong PackCraft

Mở **Laptop → Tự thiết kế**. Màn thiết kế và màn 360° dùng Three.js. Ảnh nhỏ ở danh mục và chế độ dự phòng dùng trình vẽ Flutter cũ để tránh tạo một WebView cho mỗi thẻ.

## Các tệp nguồn

- `model.py` tạo model trong Blender. Hệ trục trong hàm dựng dùng X ngang, Y lên, Z hướng ra trước. Mỗi đơn vị tương ứng 1 cm trong thiết kế.
- `laptop.glb` chứa tất cả các biến thể, kể cả các bộ phận loại trừ nhau. Dùng `display.glb` để xem một cấu hình riêng sau khi chạy script. Khi chỉnh file Blender, giữ tên nhóm và tâm xoay, xuất cả các phần đang ẩn vào `laptop.glb`.
- `viewer.js` xử lý vật liệu, ánh sáng, góc nhìn và vị trí. Màu, tên thêu, sticker và vân vải được áp dụng khi chạy.
- `lib/studio_preview.dart` gửi cấu hình từ Design. Các quy tắc giá, tương thích và lưu trữ tiếp tục do Flutter quản lý.
- `assets/laptop/index.html` được tạo tự động. Tệp này chứa cả GLB lẫn mã Three.js để WebView không cần truy cập Internet. Flutter Web dùng iframe cùng nguồn. Android và iOS dùng webview_flutter. Nếu WebGL 2 không khả dụng, giao diện dùng lại hình học dự phòng.

## Tạo lại tài nguyên

Chạy từ thư mục gốc dự án trong PowerShell. Bỏ qua lệnh Blender nếu đã chỉnh GLB bằng tay. Script Blender chạy riêng trong chế độ nền và thay thế các tệp xuất.

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' -b --factory-startup --python-exit-code 1 -P tools/laptop/model.py
npm.cmd ci --prefix tools/laptop
node tools/laptop/build.mjs
flutter pub get
flutter test
flutter run -d chrome
```

Sau khi đổi GLB hoặc JavaScript, đóng và chạy lại app. Không cần Blender hay Node khi chỉ chạy bản đã đóng gói.

## Kiểm tra thủ công

1. Chọn Laptop, thay đổi màu thân, ngăn phụ, quai, màu khóa và chất liệu.
2. Gắn túi bình nước, bật bình, đổi vị trí và đổi bên. Thay bằng túi khóa kéo và kiểm tra thay đổi giá.
3. Thử USB, túi lưới, đai ngực, khóa sau, móc khóa, thêu tên, sticker, dải phản quang và áo mưa.
4. Mở 360°, xoay, thu phóng, xuất PNG. Lưu và mở lại rồi so sánh cấu hình.
