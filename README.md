# QuizMaster – Ôn tập trắc nghiệm song ngữ

QuizMaster là ứng dụng Flutter dành cho học phần INT1449 – Lập trình di động, chủ đề 32. Phiên bản 2.0 bổ sung tài khoản, phòng thi và trợ lý AI cho bộ 300 câu hỏi Flutter/Dart song ngữ Việt – Anh.

## Chức năng

- Đăng nhập với vai trò giảng viên hoặc học sinh; học sinh có thể tự đăng ký, tài khoản giảng viên được tạo trên máy chủ.
- Luyện tập theo chủ đề hoặc luyện nhanh, xem đáp án và lời giải; thi thử cục bộ, xem thống kê và ôn lại câu sai.
- Giảng viên soạn câu hỏi, tạo phòng thi, chia sẻ mã và xem kết quả. Học sinh tham gia bằng mã; đáp án không được gửi trong dữ liệu đề thi.
- Trợ lý Gemini trả lời câu hỏi Flutter/Dart, có thể nhận ngữ cảnh câu đang luyện tập; server từ chối yêu cầu AI từ tài khoản đang làm bài thi phòng.

## Bắt đầu

1. Cài Flutter/Dart và Python theo hướng dẫn trong [backend/README.md](backend/README.md).
2. Tạo tài khoản giảng viên và khởi động máy chủ Python. Cấu hình khóa Gemini trên máy chủ nếu muốn dùng AI; không đưa khóa lên GitHub.
3. Chạy ứng dụng Flutter, đăng nhập, sau đó chọn chức năng theo vai trò.

Hướng dẫn cài đặt chi tiết và kịch bản thử hai vai trò: [backend/README.md](backend/README.md). Tài liệu dự án Flutter: [on_tap_trac_nghiem/README.md](on_tap_trac_nghiem/README.md). Nhật ký dùng AI: [docs/ai](docs/ai). Lịch sử thay đổi: [CHANGELOG.md](CHANGELOG.md).

## Lưu ý khi sử dụng

Đây là sản phẩm học phần: máy chủ cần được khởi động riêng và ứng dụng cần kết nối để đăng nhập. SQLite lưu tài khoản, phòng và bài nộp trên máy chạy server; khi clone repo cần tạo tài khoản giảng viên mới. Gemini cần khóa API riêng và kết nối Internet. Thi thử cục bộ và lịch sử ôn tập dùng dữ liệu trên thiết bị.

Mặc định máy chủ lắng nghe trên máy cục bộ. Muốn chạy trên thiết bị khác, cần cấu hình địa chỉ server theo hướng dẫn và kết nối phù hợp. Đề phòng thi do giảng viên nhập riêng; bộ câu hỏi ôn tập được đóng gói trong ứng dụng nên không dùng để giữ bí mật đáp án. Các phiên bản APK cũ trước v2 không chứa các chức năng mới.
