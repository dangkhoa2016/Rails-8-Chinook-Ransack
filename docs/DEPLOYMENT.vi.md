# Docker và triển khai

> 🌐 Language / Ngôn ngữ: [English](DEPLOYMENT.md) | **Tiếng Việt**

[Danh mục tài liệu](README.vi.md)

[Dockerfile](../Dockerfile) xây dựng runtime Rails production với asset biên dịch sẵn và tài khoản ứng dụng không phải root. Xem [lệnh Docker](../README.vi.md#docker-và-production) để đánh giá cục bộ trong môi trường riêng.

## Cấu hình bền vững

- Lưu `SECRET_KEY_BASE` trong hệ thống quản lý secret; giữ ổn định khi thay container.
- Gắn volume bền vững tại `/rails/storage` cho SQLite. Sao lưu cơ sở dữ liệu riêng với mã nguồn.
- Dùng HTTPS ingress đáng tin cậy và giữ nguyên kiểm tra SSL, xác thực và CSRF của Rails.
- Cấu hình mail host, người gửi và dịch vụ gửi thư nếu cần khôi phục qua email.

Production khởi tạo danh mục mẫu rỗng và không có người dùng mặc định. Chỉ bật tùy chọn seed/reset demo cho cơ sở dữ liệu mẫu có thể thay thế; không công khai thông tin đăng nhập demo.

## Phạm vi

Thiết kế SQLite một tiến trình và Action Cable async phù hợp cho demo tự chứa. Vận hành nhiều máy, dữ liệu nghiệp vụ thật, gửi thư và HTTPS production có xác thực cần nghiệm thu riêng theo môi trường. Rà soát advisory dependency và base image hiện hành trước khi triển khai.
