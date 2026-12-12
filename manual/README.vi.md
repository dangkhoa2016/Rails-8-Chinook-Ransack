# Khám phá Chinook với Active Record và Ransack

> 🌐 Language / Ngôn ngữ: [English](README.md) | **Tiếng Việt**

[Về README tiếng Việt](../README.vi.md)

Các ví dụ chỉ đọc dưới đây thay cho ghi chú thử nghiệm. Chạy trên môi trường phát triển cục bộ đã nạp dữ liệu mẫu, không chạy trên production.

```bash
bin/rails console
```

## Quan hệ và tổng hợp

Xem album, nghệ sĩ và bài hát liên quan; thống kê album theo nghệ sĩ.

```ruby
album = Album.first
album.artist
album.tracks.count
album.genres.distinct.count

Album.group(:artist_id).having("COUNT(*) > ?", 5).count
```

## Tìm kiếm quan hệ

Tìm theo tên album hoặc tên nghệ sĩ liên quan bằng các thuộc tính Ransack được cho phép; xem SQL sinh ra mà không sửa bản ghi.

```ruby
Album.ransack(title_cont: "John").result.limit(10).to_a
Album.ransack(artist_name_cont: "John").result.limit(10).to_a
Album.ransack(title_or_artist_name_cont: "ac").result.to_sql
```

Xem [Album](../app/models/album.rb) và [dịch vụ tìm kiếm](../app/services/search) để biết danh sách thuộc tính được phép và cách ứng dụng xử lý bộ lọc.

Có thể khám phá dữ liệu mẫu mà không thay đổi dữ liệu. Các script lịch sử dùng để sửa ngẫu nhiên timestamp hoặc xóa tệp cơ sở dữ liệu cục bộ không thuộc quy trình cài đặt được hỗ trợ.
