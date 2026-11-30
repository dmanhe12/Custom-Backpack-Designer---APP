# Custom-Backpack-Designer---APP
Ứng dụng thiết kế balo theo ý thích

Custom Backpack Designer là đồ án chủ đề 11. Nhóm chọn Flutter và ngôn ngữ Dart để phát triển ứng dụng cho Android và iOS. Người dùng có thể thử các cách phối balo, xem giá thay đổi theo từng lựa chọn rồi lưu lại hai phương án để so sánh. Các đoạn dưới đây mô tả chức năng và cách triển khai dự kiến của nhóm.

Màn hình danh mục hiển thị dung tích và giá gốc của từng mẫu balo. Khi chọn một mẫu, người dùng sẽ thấy các màu, loại túi và phụ kiện mà mẫu đó hỗ trợ. Ở màn hình thiết kế, mỗi lần đổi màu, thêm túi hoặc tháo phụ kiện, hình xem trước sẽ cập nhật theo. Nhóm dự kiến dùng `Stack` của Flutter để xếp ảnh thân balo, túi và phụ kiện thành từng lớp, kèm nhãn chú thích trên hình nhìn từ phía trước hoặc bên hông.

Một mẫu có thể hỗ trợ hai phụ kiện nhưng chỉ đủ chỗ để gắn một trong hai. Ví dụ, nếu túi bình nước và túi khóa kéo dùng chung vị trí bên phải, ứng dụng cần chỉ rõ hai túi đang tranh cùng vị trí và hướng dẫn người dùng bỏ một túi. Nhóm dự kiến dùng `ChangeNotifier` và `provider` để hình xem trước, cảnh báo và bảng giá cùng cập nhật từ cấu hình đang chỉnh.

Bảng giá hiển thị giá gốc và từng khoản phụ thu. Khi người dùng thay túi, ứng dụng sẽ trừ phí của túi cũ trước khi cộng phí của túi mới. Chẳng hạn, với giá minh họa 400.000 đ cho thân balo và 40.000 đ cho túi bình nước, tổng là 440.000 đ. Nếu thêm áo trùm mưa giá 60.000 đ, tổng tăng lên 500.000 đ. Phần tính giá và kiểm tra xung đột sẽ được viết bằng Dart để có thể kiểm thử từng quy tắc riêng.

Người dùng có thể đặt tên cho hai thiết kế, chẳng hạn “Đi học” và “Đi mưa”, rồi đối chiếu dung tích, màu, loại túi, phụ kiện và giá. Khi bấm chia sẻ một thiết kế, ứng dụng dự kiến dùng `share_plus` để mở menu chia sẻ của điện thoại với bản tóm tắt cấu hình và tổng tiền.

Nhóm dự kiến dùng SQLite qua thư viện `sqflite` để lưu danh mục, thiết kế đã đặt tên và bản đang chỉnh dở ngay trên thiết bị. Khi mở lại ứng dụng, người dùng có thể tiếp tục bản nháp hoặc mở một thiết kế đã lưu để chỉnh sửa.

Mã nguồn được quản lý bằng Git và GitHub. Nhóm dự kiến dùng `flutter_test` để kiểm tra các thao tác thêm, bỏ, thay phụ kiện và `integration_test` để kiểm tra luồng lưu rồi mở lại thiết kế. Trong báo cáo, nhóm sẽ minh họa một xung đột trước và sau khi xử lý, đồng thời dùng bảng phụ thu của hai thiết kế hợp lệ để giải thích chênh lệch giá.

Mô hình balo 3D xoay được là phần mở rộng tùy chọn. Nếu triển khai, màu thân balo và phụ kiện trên mô hình sẽ khớp với cấu hình người dùng đang chọn.
