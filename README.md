# 🎬 Ứng dụng xem phim trực tuyến (Flutter)

## 📌 Thông tin đề tài
- **Tên đề tài:** Xây dựng ứng dụng xem phim trực tuyến  
- **Mô tả:**  
Ứng dụng di động được phát triển bằng Flutter cho phép người dùng xem phim trực tuyến, tìm kiếm phim, xem chi tiết và phát video thông qua API.

---

## 👨‍💻 Thông tin nhóm
| MSSV     | Họ và tên                 | Lớp            | Nhóm | Đề tài |
|----------|--------------------------|----------------|------|--------|
| 20221016 | Nguyễn Hữu Huy           | DCCNTT13.10.6  | 19   | 25     |
| 20220947 | Nguyễn Hoàng Anh Quốc    | DCCNTT13.10.6  | 19   | 25     |

---

## 🚀 Công nghệ sử dụng
- **Frontend:** Flutter (Dart)
- **API:** RESTful API
- **HTTP Client:** http / dio
- **State Management:** Provider / GetX (tuỳ chọn)
- **Video Player:** video_player, chewie

---

## 📱 Chức năng chính
- 🔍 Tìm kiếm phim
- 🎞️ Hiển thị danh sách phim
- 📄 Xem chi tiết phim
- ▶️ Xem phim trực tuyến
- 📊 Hiển thị thông tin: thể loại, đánh giá, mô tả

---

## ⚙️ Yêu cầu môi trường

Cần cài đặt trước:

- Flutter SDK (>= 3.x)
- Dart SDK
- Android Studio hoặc VS Code
- Android Emulator hoặc thiết bị thật
- Git

Kiểm tra môi trường:
```bash
flutter doctor
```

---

## 📦 Cài đặt dự án

### 1. Clone project
```bash
git clone <link-repository>
cd <ten-project>
```

### 2. Cài dependencies
```bash
flutter pub get
```

---

## 🔗 Cấu hình API

File cấu hình:
```
lib/config/api_config.dart
```

Ví dụ:
```dart
class ApiConfig {
  static const String baseUrl = "https://api.example.com";
}
```

---

## ▶️ Chạy ứng dụng

### Chạy app
```bash
flutter run
```

### Build APK
```bash
flutter build apk
```

---

## 📂 Cấu trúc thư mục

```
lib/
│
├── models/        # Model dữ liệu
├── services/      # Gọi API
├── screens/       # Giao diện
├── widgets/       # Component tái sử dụng
├── providers/     # State management
├── config/        # Cấu hình
└── main.dart
```

---

## 🔄 Luồng hoạt động

1. App gọi API lấy danh sách phim
2. Hiển thị danh sách lên giao diện
3. Người dùng chọn phim
4. Xem chi tiết phim
5. Phát video từ link API

---

## 🧪 Kiểm thử

- Test API trả dữ liệu
- Test UI trên nhiều thiết bị
- Test lỗi mạng (timeout, mất kết nối)

---

## ⚠️ Lưu ý

Thêm quyền Internet:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

Đảm bảo API hoạt động trước khi chạy app.

---

## 📌 Hướng phát triển

- Đăng nhập / đăng ký
- Lưu lịch sử xem
- Gợi ý phim
- Tải phim offline
- Dark mode

---

## 📞 Liên hệ

- Nguyễn Hữu Huy  
- Nguyễn Hoàng Anh Quốc  

---
