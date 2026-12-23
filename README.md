# Custom Backpack Designer — PackCraft Studio

**Nhánh tai-update** · [Cài MySQL, nạp danh mục mẫu và chạy API với máy ảo Android](server/README.md). App vẫn chạy cục bộ nếu chưa bật sao lưu.

Ứng dụng di động thiết kế balo theo ý thích (Đồ án chủ đề 11), xây dựng bằng **Flutter** và **Dart** cho Android, iOS và Web.

## Tính năng chính

* **Cửa hàng balo có sẵn (Tab Cửa hàng):**
  * Danh mục 6 mẫu balo với phom dáng 3D riêng biệt: **Campus (18L)**, **Laptop (24L)**, **Mini (12L)**, **Metro (20L)**, **Trail (30L)** và **Rolltop (26L)**.
  * Tìm kiếm theo tên/kiểu dáng, lọc theo danh mục (`Đi học`, `Công sở`, `Dã ngoại`), xem chi tiết mẫu và mở chỉnh sửa trực tiếp.
* **Trình thiết kế 3D & kiểm tra tương thích (Tab Tự thiết kế):**
  * Tự chọn và đổi dáng balo (Model) trực tiếp trong trình thiết kế.
  * Mô hình 3D xoay mượt bằng thao tác kéo, nút chọn nhanh góc nhìn (`Mặt trước`, `Góc 3/4`, `Hông phải`), xem toàn màn hình (phóng to/thu nhỏ, tự xoay 360°).
  * Hiển thị nhãn bộ phận đang tùy chỉnh, hỗ trợ phối nhanh (preset) và hoàn tác/làm lại (`Undo`/`Redo`).
  * Kiểm tra xung đột vị trí gắn túi hông phải (`Túi bình nước` vs `Túi khóa kéo`): hiển thị cảnh báo rõ ràng và cho phép bấm **Thay túi hiện tại**, tự động loại bỏ phí của túi cũ khi tính lại giá.
* **Lưu trữ, so sánh và chia sẻ (Tab Bộ sưu tập):**
  * Tự động lưu bản nháp đang chỉnh và danh sách thiết kế đã đặt tên bằng **SQLite (`sqflite`)** trên Android/iOS (tự động dự phòng `shared_preferences` khi chạy trên Web/Test).
  * Mở lại bản đã lưu để chỉnh sửa, xóa thiết kế, chia sẻ bản tóm tắt cấu hình & tổng tiền qua menu chia sẻ của thiết bị (`share_plus`).
  * Chọn 2 thiết kế để **So sánh** song song mô hình 3D, dung tích, màu sắc, túi hông, phụ kiện, bảng giá chi tiết và các khoản tạo nên chênh lệch.

---

## Hướng dẫn cài đặt và chạy ứng dụng

### 1. Yêu cầu môi trường
* [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart SDK `^3.14.3`)
* Git
* Một trong các thiết bị chạy sau:
  * **Android:** Điện thoại Android (bật *USB Debugging*) hoặc Android Emulator (Android Studio)
  * **iOS:** Máy Mac có Xcode và iOS Simulator
  * **Web (xem nhanh trên máy tính):** Google Chrome hoặc Microsoft Edge

Kiểm tra môi trường trước khi chạy:
```bash
flutter doctor
```

### 2. Tải mã nguồn và cài đặt thư viện
```bash
git clone https://github.com/dmanhe12/Custom-Backpack-Designer---APP.git
cd Custom-Backpack-Designer---APP
flutter pub get
```

### 3. Chạy ứng dụng

Kiểm tra các thiết bị đang kết nối:
```bash
flutter devices
```

* **Chạy trên điện thoại Android / iOS / Emulator:**
  ```bash
  flutter run
  ```
* **Chạy nhanh trên trình duyệt Chrome:**
  ```bash
  flutter run -d chrome
  ```

### 4. Chạy kiểm tra mã nguồn và bộ test tự động
```bash
flutter analyze
flutter test
```

### 5. Đóng gói file APK cài đặt cho Android
```bash
flutter build apk --release
```
File APK đầu ra nằm tại: `build/app/outputs/flutter-apk/app-release.apk`.

---

## Cấu trúc mã nguồn

```text
lib/
├── main.dart            # Điểm khởi chạy và theme giao diện PackCraft Studio
├── catalog_data.dart    # Dữ liệu danh mục sản phẩm, màu sắc, túi hông, phụ kiện & vị trí gắn
├── design.dart          # Model cấu hình thiết kế (Design) và định dạng tiền tệ
├── pricing.dart         # Hàm tính giá dùng chung (calculatePrice) và so sánh chênh lệch (comparePrices)
├── compatibility.dart   # Quy tắc kiểm tra và xử lý xung đột vị trí gắn
├── preview.dart         # Bộ dựng mô hình balo 3D xoay được
├── editor.dart          # Màn hình trình thiết kế 3D, chọn model, undo/redo, showroom 360°
├── catalog_page.dart    # Màn hình Cửa hàng, Bộ sưu tập (Thiết kế của tôi) và So sánh
├── storage_service.dart # Lưu trữ cục bộ SQLite (sqflite) và fallback SharedPreferences
└── share_helper.dart    # Tạo bản tóm tắt cấu hình và gọi menu chia sẻ (share_plus)

test/
├── pricing_test.dart        # Unit test danh mục và hàm tính giá (thêm, bỏ, thay túi, so sánh)
├── compatibility_test.dart  # Unit test phát hiện và xử lý xung đột vị trí gắn
├── share_test.dart          # Unit test đối chiếu nội dung chia sẻ với cấu hình thực tế
└── widget_test.dart         # Widget test toàn bộ luồng cửa hàng, thiết kế 3D, lưu nháp và so sánh
```
