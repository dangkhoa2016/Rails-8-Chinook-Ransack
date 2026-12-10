# Exploring Chinook with Active Record and Ransack

[Back to English README](../README.md) · [Về README tiếng Việt](../README.vi.md)

These read-only examples replace exploratory console notes. Run them in a seeded local development environment, not against production. / Các ví dụ chỉ đọc dưới đây thay cho ghi chú thử nghiệm. Chạy trên môi trường phát triển cục bộ đã nạp dữ liệu mẫu, không chạy trên production.

```bash
bin/rails console
```

## Associations and aggregates / Quan hệ và tổng hợp

Inspect an album and its artist and tracks; aggregate albums by artist. / Xem album, nghệ sĩ và bài hát liên quan; thống kê album theo nghệ sĩ.

```ruby
album = Album.first
album.artist
album.tracks.count
album.genres.distinct.count

Album.group(:artist_id).having("COUNT(*) > ?", 5).count
```

## Relational search / Tìm kiếm quan hệ

Search by album title or related artist name using allowlisted Ransack attributes. Inspect the generated SQL without updating records. / Tìm theo tên album hoặc tên nghệ sĩ liên quan bằng các thuộc tính Ransack được cho phép; xem SQL sinh ra mà không sửa bản ghi.

```ruby
Album.ransack(title_cont: "John").result.limit(10).to_a
Album.ransack(artist_name_cont: "John").result.limit(10).to_a
Album.ransack(title_or_artist_name_cont: "ac").result.to_sql
```

See [Album](../app/models/album.rb) and [search services](../app/services/search) for the current allowlists and application filter implementation. / Xem các liên kết trên để biết danh sách thuộc tính được phép và cách ứng dụng xử lý bộ lọc.

The bundled sample data can be inspected without changing it. Historical scripts that randomized timestamps or deleted local database files are not part of the supported setup workflow. / Có thể khám phá dữ liệu mẫu mà không thay đổi dữ liệu. Các script lịch sử dùng để sửa ngẫu nhiên timestamp hoặc xóa tệp cơ sở dữ liệu cục bộ không thuộc quy trình cài đặt được hỗ trợ.
