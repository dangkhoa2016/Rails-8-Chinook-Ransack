# Chính sách bảo mật

> 🌐 Language / Ngôn ngữ: [English](SECURITY.md) | **Tiếng Việt**

Báo cáo lỗ hổng nghi ngờ riêng tư cho [người bảo trì](mailto:i.am@dangkhoa.dev). Cung cấp SHA commit, thành phần bị ảnh hưởng, bước tái lập và tác động; che secret và dữ liệu cá nhân. Không đăng chi tiết khai thác hoặc thông tin đăng nhập trong issue công khai.

Repository phục vụ học tập và portfolio với dữ liệu mẫu, không phải chứng nhận bảo mật hay dịch vụ hosting. Giữ nguyên SSL, CSRF, xác thực và phân quyền. Không công khai thông tin đăng nhập demo. Rà soát advisory hiện hành và nghiệm thu môi trường trước khi dùng dữ liệu thật.

Xem [giới hạn triển khai](../docs/DEPLOYMENT.vi.md).

## Checklist triển khai public

Dùng database mẫu mới đã anonymize, mật khẩu mạnh riêng, secret ổn định, hostname chính xác và TLS. Tắt seed/reset và signup trừ khi chủ động bật. Xác minh rate limit, CSP, phân quyền, mail recovery, lưu giữ dữ liệu và backup/restore. Rà soát advisory upstream; hardening không đồng nghĩa không còn lỗ hổng.
