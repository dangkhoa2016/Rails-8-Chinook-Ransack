# Docker và triển khai

> 🌐 Language / Ngôn ngữ: [English](DEPLOYMENT.md) | **Tiếng Việt**

[Danh mục tài liệu](README.vi.md)

[Dockerfile](../Dockerfile) xây dựng runtime Rails production với asset biên dịch sẵn và tài khoản ứng dụng không phải root. Xem [lệnh Docker](../README.vi.md#docker-và-production) để đánh giá cục bộ trong môi trường riêng.

## Cấu hình bền vững

- Lưu `SECRET_KEY_BASE` trong hệ thống quản lý secret; giữ ổn định khi thay container.
- Gắn volume bền vững tại `/rails/storage` cho SQLite. Sao lưu cơ sở dữ liệu riêng với mã nguồn.
- Dùng HTTPS ingress đáng tin cậy và giữ nguyên kiểm tra SSL, xác thực và CSRF của Rails.
- Cấu hình mail host, người gửi và dịch vụ gửi thư nếu cần khôi phục qua email.

Production khởi tạo danh mục mẫu rỗng và không có người dùng mặc định. Chỉ bật `CHINOOK_DEMO_SEED=1` cho database mẫu có thể thay thế, kèm `ADMIN_EMAIL` và `ADMIN_PASSWORD` riêng (ít nhất 16 ký tự, không dùng mật khẩu mẫu công khai). `USER_EMAIL` và `USER_PASSWORD` là cặp tùy chọn. Giá trị mặc định cục bộ chỉ dùng trong development/test. Credentials seed không tự đổi mật khẩu tài khoản hiện hữu. Tắt seed/reset khi vận hành public bình thường. Rails nhận `SECRET_KEY_BASE` trực tiếp từ ENV; chỉ dùng credentials mã hóa và master key riêng khi cần. Không đặt `SECRET_KEY_BASE_DUMMY` khi chạy ứng dụng.

## Phạm vi

Thiết kế SQLite một tiến trình và Action Cable async phù hợp cho demo tự chứa. Vận hành nhiều máy, dữ liệu nghiệp vụ thật, gửi thư và HTTPS production có xác thực cần nghiệm thu riêng theo môi trường. Rà soát advisory dependency và base image hiện hành trước khi triển khai.
