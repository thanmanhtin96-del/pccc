# Tra cứu Tiêu chuẩn & Quy chuẩn PCCC / Kiến trúc (Xiaomi 15)

## Cách build file cài đặt APK bằng GitHub Actions
1. Tạo một repository mới trên GitHub và tải toàn bộ các file trong gói này lên nhánh `main` (giữ nguyên cấu trúc `.github/workflows/build-apk.yml`, `pubspec.yaml`, `lib/main.dart`).
2. Vào tab **Actions** trên GitHub -> chọn **Build Android APK** -> chờ khoảng 2-3 phút.
3. Tải file **PCCC-KienTruc-Lookup-APK** trong mục **Artifacts**, giải nén lấy `app-release.apk` và cài lên **Xiaomi 15**.

## Tính năng chính
- **Nạp trực tiếp file `.pdf` (có lớp chữ), `.txt`, `.md` hoặc dán văn bản** vào Kho tài liệu và phân loại (`Quy chuẩn PCCC`, `Tiêu chuẩn PCCC`, `Tiêu chuẩn Kiến trúc`, `Quy chuẩn Xây dựng`, `Tài liệu khác`).
- **Thêm / Bật-Tắt / Xóa** từng tài liệu ngay trên điện thoại.
- **Chọn phạm vi tra cứu**: Lọc theo **1 loại tài liệu chỉ định** hoặc tìm trên **Toàn bộ tài liệu đang bật**.
- **Trả lời & dẫn đoạn nguồn gốc** kèm nút sao chép trích dẫn.
