# Kiến trúc ứng dụng

> 🌐 Language / Ngôn ngữ: [English](ARCHITECTURE.md) | **Tiếng Việt**

[Danh mục tài liệu](README.vi.md)

Chinook Management là ứng dụng MVC theo quy ước Rails, không phải tập hợp microservices.

## Luồng yêu cầu

1. Trình duyệt gửi yêu cầu qua routing của Rails. Devise xác thực tài khoản; Pundit kiểm tra quyền trên tài nguyên.
2. Controller chuyển việc lọc có cấu trúc cho [dịch vụ tìm kiếm](../app/services/search). Danh sách thuộc tính và quan hệ được phép giới hạn truy vấn Ransack.
3. Active Record thực hiện truy vấn quan hệ, validation và giao dịch cơ sở dữ liệu. Pagy phân trang; SQLite FTS5 tăng tốc tìm chuỗi con trong tên bài hát.
4. View và helper dùng chung hiển thị bảng, thẻ, panel lọc và biểu mẫu modal. Turbo và Stimulus cập nhật giao diện mà không cần SPA riêng.

## Dữ liệu và phân quyền

[Các model](../app/models) biểu diễn danh mục/cửa hàng Chinook, bộ lọc lưu, sự kiện nhật ký, tài khoản và quyền theo vai trò. Mỗi người dùng có một vai trò; ứng dụng định nghĩa các quyền. [Policy](../app/policies) bảo vệ thao tác, không chỉ ẩn menu. Thay đổi phiên bản session vô hiệu hóa phiên hiện tại khi quản trị viên đổi vai trò hoặc trạng thái khóa.

Cập nhật hàng loạt và xóa bản ghi phụ thuộc sử dụng giao dịch. Kế hoạch xóa kiểm tra quyền trên tài nguyên liên quan, xác minh xác nhận có thời hạn theo bản ghi được chọn và từ chối xóa nhân viên khi cần chuyển giao trách nhiệm. Nhật ký lưu thao tác thành công và tên trường lọc thay vì toàn bộ giá trị lọc được gửi.

## Báo cáo và nhật ký hoạt động

[Các truy vấn báo cáo](../app/queries/reports) kiểm tra tính hợp lệ của bộ lọc, tổng hợp giao dịch phù hợp và xác định dòng chi tiết theo phạm vi. Policy kiểm tra quyền xem báo cáo và quyền đọc tài nguyên nguồn, với quyền xuất CSV riêng. View dùng chung hiển thị thẻ chỉ số và tab biểu đồ; Stimulus khởi tạo biểu đồ khi hiển thị, Turbo Frame phân trang dữ liệu bảng trong bộ nhớ. Phân hệ dùng cơ sở dữ liệu và Rails stack hiện tại. Xem [hướng dẫn báo cáo](REPORTS.vi.md).

Thao tác tài khoản thành công, áp dụng bộ lọc và xuất báo cáo đóng góp vào thống kê quản trị. Nhật ký lưu tên trường thay đổi, không lưu giá trị nhạy cảm được gửi lên.

## Giới hạn runtime

SQLite, một tiến trình Rails/Puma và Action Cable nội bộ giúp ứng dụng mẫu tự vận hành. Không yêu cầu Redis hay dịch vụ frontend độc lập. Xem [triển khai](DEPLOYMENT.vi.md) về giới hạn vận hành và [ghi chú học tập](../manual/README.vi.md) về ví dụ truy vấn chỉ đọc.
