# QuizMaster – máy chủ phòng thi và trợ lý AI

Máy chủ Python phục vụ đăng nhập, phân quyền, phòng thi và Gemini API. Cần chạy máy chủ để đăng nhập; sau khi đăng nhập, phần luyện tập 300 câu và thi thử cục bộ sử dụng dữ liệu trên thiết bị.

## 1. Chuẩn bị

- Python 3.10 trở lên; Flutter SDK theo hướng dẫn của dự án.
- Để dùng AI, tạo khóa tại [Google AI Studio](https://aistudio.google.com/apikey): đăng nhập, chọn **Create API key** và tạo hoặc chọn project. [Hướng dẫn chính thức](https://ai.google.dev/gemini-api/docs/get-started) mô tả chi tiết; mô hình và hạn mức khả dụng phụ thuộc tài khoản. Kiểm tra [bảng giá Gemini](https://ai.google.dev/gemini-api/docs/pricing) trước khi bật gói trả phí.
- Khóa chỉ đặt trên máy chạy server. Không thêm khóa vào GitHub, mã Flutter hoặc ảnh chụp màn hình. Không gửi dữ liệu cá nhân vào AI.

## 2. Chạy máy chủ trên Windows

Mở PowerShell ở **thư mục gốc repo**, chạy:

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\python -m pip install -r requirements.txt
.\.venv\Scripts\python server.py
```

Lệnh cuối yêu cầu đặt tên và mật khẩu giảng viên (ít nhất 8 ký tự). Đây là cách cấp quyền giảng viên; người dùng đăng ký trong app chỉ có quyền học sinh. Chạy lại lệnh để tạo thêm giảng viên với tên khác.

Sau đó, trong cùng cửa sổ PowerShell:

```powershell
$env:GEMINI_API_KEY = [Environment]::GetEnvironmentVariable('GEMINI_API_KEY', 'User')
.\.venv\Scripts\python -m uvicorn server:app --host 127.0.0.1 --port 8000
```

Giữ cửa sổ mở khi sử dụng app. Không có khóa vẫn chạy được phòng thi; AI sẽ báo chưa cấu hình. Mô hình mặc định là `gemini-3.5-flash-lite`; có thể chọn mô hình được tài khoản hỗ trợ bằng biến `GEMINI_MODEL`. Nếu API báo lỗi, kiểm tra khóa, mô hình, kết nối và hạn mức tài khoản. Người chạy có thể dùng khóa của chính mình.

Cơ sở dữ liệu `quizmaster.sqlite3` được tạo tại thư mục chạy server. Không commit cơ sở dữ liệu hoặc thư mục `.venv`; chúng đã được đưa vào `.gitignore`.

## 3. Chạy app

Mở một cửa sổ terminal khác tại thư mục gốc repo:

```powershell
cd on_tap_trac_nghiem
flutter pub get
flutter devices
flutter run -d chrome
```

Có thể chọn `-d windows` hoặc Android Emulator. Với Windows/Chrome, app mặc định kết nối `127.0.0.1:8000`; Android Emulator dùng `10.0.2.2:8000`. Ứng dụng mở màn hình đăng nhập; sau khi xác thực, trang chủ hiển thị chức năng phù hợp với vai trò. Chạy Windows desktop có thể cần bật Developer Mode để Flutter tạo symbolic link. Với Android thật cùng mạng, chạy server với `--host 0.0.0.0` và dùng `flutter run --dart-define=QUIZMASTER_API_URL=http://<IP-máy-chạy-server>:8000`; đây chỉ là cách chạy debug trong mạng tin cậy. Bản release cần địa chỉ HTTPS.

## 4. Kịch bản kiểm tra

1. Đăng nhập giảng viên bằng tài khoản ở bước 2. Tại trang chủ, chọn **Tạo phòng & đề thi**, nhập tên phòng, câu hỏi và bốn phương án, chọn đáp án đúng rồi bấm **Thêm câu vào đề**. Lặp lại nếu cần; nhập thời gian làm bài (phút), tạo phòng và sao chép mã.
2. Đăng xuất, đăng ký một tài khoản học sinh và đăng nhập. Chọn **Tham gia phòng thi**, nhập mã, chọn đáp án và nộp. Câu hỏi phòng thi không hiển thị đáp án hay lời giải.
3. Đăng nhập giảng viên, mở **Phòng thi của tôi** và bấm biểu tượng biểu đồ để xem kết quả. Cũng có thể đóng phòng và chốt các câu trả lời đã lưu.
4. Trên trang chủ, chọn **Trợ lý học tập AI**. Trong chế độ luyện tập cục bộ, sau khi chọn đáp án có nút **Hỏi AI về câu này** để gửi thêm nội dung câu hỏi. Cần đăng nhập, có khóa và mạng. Máy chủ từ chối AI khi tài khoản đang làm bài thi phòng.

Khi chọn đáp án trong phòng, app gửi lựa chọn lên máy chủ. Người học có thể vào lại phòng trước hạn để khôi phục các lựa chọn đã lưu. Khi hết hạn, máy chủ chấm các lựa chọn đã nhận khi giảng viên mở kết quả; nếu mất kết nối trước khi lưu thì lựa chọn chưa gửi được sẽ không được tính. Một tài khoản chỉ có một lượt trong mỗi phòng.

## 5. Kiểm thử và giới hạn

```powershell
cd backend
.\.venv\Scripts\python -m unittest -v test_server
cd ..\on_tap_trac_nghiem
flutter test
flutter analyze --no-fatal-infos
```

Đây là sản phẩm học phần chạy trên server do nhóm hoặc giảng viên khởi động, chưa triển khai dịch vụ thường trực. Phòng mở ngay trong 24 giờ, câu hỏi do giảng viên nhập, chưa có hẹn giờ mở hoặc nhiều lượt thi. Lựa chọn chưa lưu khi mất mạng không được phục hồi; AI không thay thế tài liệu chính thức. Các câu ôn tập đóng sẵn trong app có thể đọc từ gói app, do đó muốn giữ kín đáp án phòng thi cần dùng câu hỏi riêng. Bản này không dùng làm hệ thống thi thật trên Internet nếu chưa bổ sung HTTPS, giới hạn truy cập và kiểm thử bảo mật.

Tham khảo nghiệp vụ: [Google Classroom – tạo bài kiểm tra](https://support.google.com/edu/classroom/answer/9095575) và [Wayground – cài đặt phiên](https://help.wayground.com/support/solutions/articles/158000404930-navigate-session-settings).
