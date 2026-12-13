# Kiểm thử và tích hợp liên tục

> 🌐 Language / Ngôn ngữ: [English](TESTING.md) | **Tiếng Việt**

[Danh mục tài liệu](README.vi.md)

Bộ kiểm thử dùng Minitest, Rails integration tests, Capybara, Selenium và SimpleCov. Các bài kiểm thử bao phủ quan hệ và validation, lọc quan hệ, xuất CSV, phân quyền, vô hiệu hóa phiên, rollback thao tác hàng loạt, bộ lọc nhật ký và luồng giao diện responsive.

Kiểm thử báo cáo bao gồm đối soát doanh thu, bộ lọc thời gian và chiều dữ liệu, phân quyền, CSV đầy đủ, phân trang, liên kết chi tiết, khởi tạo biểu đồ theo tab hiển thị và kiểm tra tràn bảng trên nhiều kích thước màn hình. Kiểm thử tài khoản bao gồm sự kiện hoạt động thành công và thông báo lỗi đăng ký dễ tiếp cận. Xem [README dự án](../README.vi.md#kiểm-thử-và-chất-lượng-mã-nguồn) để xem các lệnh kiểm thử và phạm vi đo độ bao phủ.

Kiểm thử tích hợp trang chi tiết bao gồm bảy quan hệ, liên kết Xem tất cả đúng phạm vi, phân trang HTML và Turbo Stream, chuyển hướng Turbo form đến trang đầy đủ, xử lý trang vượt giới hạn, phản hồi JSON và danh sách rỗng. Kiểm thử trình duyệt xác minh sự kiện Turbo Stream thực tế và giữ nguyên nội dung chi tiết xung quanh khi chuyển trang.

## Chạy cục bộ

```bash
bundle exec rubocop
bin/rails test
yarn build:css
CHINOOK_SYSTEM_TEST=1 bin/rails test:system
```

Đo line coverage và branch coverage của ứng dụng trong một lần chạy:

```bash
COVERAGE=1 CHINOOK_SYSTEM_TEST=1 SKIP_CSS_BUILD=1 PARALLEL_WORKERS=1 bin/rails test "test/**/*_test.rb"
```

Dùng Chrome hoặc Chromium, đặt `CHROME_BIN` nếu cần. Xem `coverage/index.html` cục bộ. Kiểm thử trình duyệt dùng fixture riêng, không dùng cơ sở dữ liệu đang phục vụ.

## Quy trình CI

[CI](../.github/workflows/ci.yml) cài dependency Ruby và frontend theo lockfile, chạy RuboCop, build CSS và chạy bộ kiểm thử Rails/trình duyệt. Ngưỡng được cấu hình là 100% line coverage của ứng dụng, không phải 100% branch coverage. Kiểm thử thành công không thay thế nghiệm thu HTTPS có xác thực hoặc đánh giá bảo mật đầy đủ.
