# Nhật ký thay đổi

> 🌐 Language / Ngôn ngữ: [English](CHANGELOG.md) | **Tiếng Việt**

## [1.0.0](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) — 2026-12-14

Phiên bản ổn định đầu tiên. Xem liên kết phát hành để tra cứu phiên bản mã nguồn, kết quả CI và digest container đa kiến trúc chính xác.

### Tính năng và cải tiến

- Tùy chọn nhúng iframe HTTPS tin cậy qua biến môi trường, session cookie phân vùng an toàn; mặc định vẫn cấm nhúng.
- Rails 8.1, Ruby 3.4.13, Node.js 26, Pagy 43, dependency ứng dụng theo lockfile và Docker build nhiều giai đoạn, công bố cho AMD64 và ARM64.
- Không gian làm việc chung cho danh mục/cửa hàng với tìm kiếm quan hệ, FTS5, chế độ xem đã lưu, xuất CSV, bảng và thẻ.
- Bảy danh sách bản ghi liên quan ở trang chi tiết với phân trang phía máy chủ, cập nhật Turbo Stream và liên kết đến tài nguyên đã lọc.
- Thao tác hàng loạt có giao dịch, xác nhận xóa phụ thuộc rõ ràng và panel lọc responsive.
- Vai trò và quyền có thể cấu hình, quản trị người dùng, vô hiệu hóa phiên và lọc nhật ký theo timestamp.
- Khôi phục dữ liệu mẫu khi bật tùy chọn, tài liệu song ngữ, bộ ảnh và CI.
- Sáu trang báo cáo với truy vấn tổng hợp, quyền cấu hình, bộ lọc, liên kết chi tiết từ chỉ số và dòng bảng, khởi tạo biểu đồ theo tab, phân trang Turbo Frame và xuất CSV.
- Nhật ký thao tác tài khoản thành công, lọc và xuất báo cáo; thông báo lỗi đăng ký song ngữ và bảng báo cáo thích ứng màn hình.

### Độ tin cậy và tính chính xác

- Hiển thị nhãn lựa chọn từ xa dưới dạng văn bản, bảo toàn dấu câu khi tìm kiếm; tách phân trang và khóa cache tra cứu khỏi tùy chọn danh sách.
- Từ chối toàn bộ chỉnh sửa hàng loạt khi danh sách lựa chọn không còn đầy đủ; tính cả bản ghi không có liên kết trong khoảng số lượng tổng hợp.
- Kiểm tra tham chiếu người quản lý và áp dụng khóa ngoại trì hoãn. Cần xử lý tham chiếu mồ côi trước khi migration; không tự động xóa dữ liệu.
- Chỉ ghi nhật ký lọc khi người dùng chủ động áp dụng; đếm tự đăng ký từ sự kiện đăng ký còn lưu, không tính tài khoản do quản trị viên tạo.

Xem [README](README.vi.md) để biết cách cài đặt và phạm vi ứng dụng hiện tại.
