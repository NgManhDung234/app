# Lịch sử cập nhật

## 2.0.0

### Tính năng

- Mở ứng dụng bằng màn hình đăng nhập; phân quyền giảng viên và học sinh qua máy chủ. Học sinh tự đăng ký; giảng viên do người quản trị tạo.
- Giảng viên soạn câu hỏi và tạo phòng thi có mã mời, xem kết quả và đóng phòng. Học sinh dùng mã để tham gia, chọn đáp án và nộp bài. Máy chủ chấm điểm và không gửi đáp án trong dữ liệu đề thi.
- Trợ lý AI Gemini hỗ trợ câu hỏi Flutter/Dart, bao gồm ngữ cảnh câu đang ôn; yêu cầu AI từ tài khoản đang làm bài thi phòng bị từ chối.
- Lịch sử thi thử cục bộ và câu sai được tách theo tài khoản. Dữ liệu cũ không gắn tài khoản vẫn nằm trên thiết bị nhưng không tự chuyển sang tài khoản mới.
- Giữ lại ôn tập song ngữ, thi thử, thống kê và ngân hàng 300 câu hỏi của phiên bản trước.

### Cài đặt và giới hạn

- Đăng nhập và phòng thi cần chạy máy chủ Python; AI cần thêm khóa Gemini. Xem [hướng dẫn máy chủ](backend/README.md).
- Phòng mở ngay trong 24 giờ và mỗi học sinh có một lượt; ứng dụng lưu các lựa chọn lên server trong khi thi. Khi hết giờ, server chốt các lựa chọn đã nhận khi xem kết quả.
- Ứng dụng dùng địa chỉ server dành cho Android Emulator nếu không cấu hình địa chỉ khác. Với điện thoại thật cần tự chạy hoặc triển khai server và build cấu hình địa chỉ phù hợp.
- Trên máy phát triển Windows có thể cần bật Developer Mode để Flutter tạo liên kết; nếu Kotlin gặp lỗi cache khi dự án và Pub cache nằm ở hai ổ đĩa khác nhau, thử đặt biến `PUB_CACHE` sang cùng ổ với dự án rồi chạy lại `flutter pub get` và build. Nếu lệnh build tự chạy `pub get` bị vướng symlink, sau khi cài phụ thuộc thành công có thể thử `flutter build apk --debug --no-pub`.
- Bản này dành cho học phần, không phải hệ thống thi triển khai công khai; AI có thể không sẵn sàng hoặc trả lời chưa chính xác.

## 1.0.0

Ôn tập cục bộ song ngữ, thi thử tính giờ, thống kê và ôn câu sai. APK của v1 không có tính năng trực tuyến của v2.
