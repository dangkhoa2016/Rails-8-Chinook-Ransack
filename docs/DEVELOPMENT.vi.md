# Phát triển cục bộ

> 🌐 Language / Ngôn ngữ: [English](DEVELOPMENT.md) | **Tiếng Việt**

[Danh mục tài liệu](README.vi.md)

## Cài đặt

Dùng Ruby 3.4.13, Bundler, SQLite có FTS5, Node.js 26 và Yarn Classic 1.22. Làm theo [hướng dẫn chạy thử](../README.vi.md#chạy-thử).

Nạp cặp biến quản trị riêng theo hướng dẫn chạy thử trước khi setup; không có credential mặc định.

```bash
yarn install --frozen-lockfile
bin/setup
unset ADMIN_EMAIL ADMIN_PASSWORD USER_EMAIL USER_PASSWORD
bin/dev
```

Chạy migration với `bin/rails db:migrate`. Dùng `bin/rails console` để thực hành chỉ đọc theo [tài liệu học tập](../manual/README.vi.md). Cơ sở dữ liệu development mặc định là cục bộ; không trỏ development hoặc test vào dữ liệu production.

## Thay đổi

Giữ nguyên kiểm tra quyền tại controller, danh sách trường tìm kiếm được phép, ranh giới giao dịch và ràng buộc cơ sở dữ liệu. Cập nhật bản dịch giao diện tiếng Anh và tiếng Việt đồng thời. Bổ sung kiểm thử model, integration hoặc trình duyệt phù hợp khi hành vi thay đổi; xem [kiểm thử](TESTING.vi.md).

Dữ liệu demo gốc nằm trong [db/data/](../db/data/). Chỉ sử dụng quy trình seed/reset được hỗ trợ với dữ liệu mẫu có thể thay thế. Không commit tệp cơ sở dữ liệu, secret môi trường, master key hoặc log sinh tự động.

Khi đóng góp, làm theo [hướng dẫn đóng góp](../.github/CONTRIBUTING.vi.md).
