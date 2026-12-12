# Tự triển khai hệ thống

> 🌐 Language / Ngôn ngữ: [English](DEPLOYMENT.md) | **Tiếng Việt**

[Danh mục tài liệu](README.vi.md)

Triển khai demo dữ liệu mẫu cô lập trên một máy chủ. Không cần credentials, token riêng của tác giả hoặc dịch vụ trả phí.

## 1. Image

Pull image công khai hoặc build từ source đã phát hành:

```bash
docker pull ghcr.io/dangkhoa2016/rails-8-chinook-ransack:v1.0.0

git clone https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack.git
cd Rails-8-Chinook-Ransack
git checkout v1.0.0
docker build -t rails-8-chinook-ransack .
```

Chọn một image cho các lệnh tiếp theo. Dùng immutable digest từ release để tái lập chính xác.

## 2. Biến môi trường riêng

Dùng file env riêng ngoài Git checkout (quyền 0600) hoặc secret manager của hosting. [env.sample](../env.sample) chỉ để tham khảo, không chứa secret thật. Tạo SECRET_KEY_BASE bằng `openssl rand -hex 64` và giữ ổn định khi restart.

| Biến | Quy định production |
|---|---|
| RAILS_ENV | production |
| SECRET_KEY_BASE | Secret ngẫu nhiên riêng, giữ ổn định |
| CHINOOK_ALLOWED_HOSTS | DNS hostname chính xác, cách nhau bằng dấu phẩy, không scheme/port; cho phép loopback |
| CHINOOK_ALLOW_REGISTRATION | Mặc định 0; chỉ bật 1 sau khi rà soát public access |
| CHINOOK_DEMO_SEED / CHINOOK_DEMO_RESET | 0 khi vận hành bình thường |
| ADMIN_EMAIL / ADMIN_PASSWORD | Cặp riêng chỉ dùng seed; tối thiểu 16 ký tự |
| USER_EMAIL / USER_PASSWORD | Cặp Viewer riêng tùy chọn, chỉ dùng seed |
| PORT / RAILS_MAX_THREADS / RAILS_MIN_THREADS / WEB_CONCURRENCY | 3000 / 5 / 2 / 0 |
| CHINOOK_MAILER_HOST / CHINOOK_MAILER_SENDER | Tùy chọn; cấu hình riêng backend gửi thư |
| RAILS_LOG_LEVEL | info |

Không đặt SECRET_KEY_BASE_DUMMY ở runtime. Tạo tài khoản và đổi mật khẩu production thông thường yêu cầu tối thiểu 12 ký tự; không tự đổi mật khẩu cũ. Không cần Rails master key khi cung cấp SECRET_KEY_BASE qua ENV.

## 3. Khởi động

Ví dụ: tạo `$HOME/.config/chinook/runtime.env` với các biến runtime ở trên, không chứa credentials seed, giới hạn quyền file.

```bash
docker volume create chinook-data
docker run -d --name rails-8-chinook-ransack --restart unless-stopped \
  --env-file "$HOME/.config/chinook/runtime.env" \
  -p 127.0.0.1:3000:3000 \
  --mount type=volume,source=chinook-data,target=/rails/storage \
  ghcr.io/dangkhoa2016/rails-8-chinook-ransack:v1.0.0
docker logs --tail 50 rails-8-chinook-ransack
curl -fsS -H 'X-Forwarded-Proto: https' http://127.0.0.1:3000/up
```

Thay bằng rails-8-chinook-ransack nếu tự build. Entrypoint chuẩn bị SQLite. Volume phải cho phép người dùng non-root rails ghi. SQLite và Action Cable async dành cho một tiến trình ứng dụng.

## 4. Provision dữ liệu mẫu

Dùng volume mới cô lập. Inject ADMIN_EMAIL và ADMIN_PASSWORD từ secret manager của bạn, không ghi mật khẩu vào command history. Sau đó:

```bash
docker exec --env CHINOOK_DEMO_SEED=1 \
  --env ADMIN_EMAIL --env ADMIN_PASSWORD \
  rails-8-chinook-ransack ./bin/rails db:seed
unset ADMIN_EMAIL ADMIN_PASSWORD USER_EMAIL USER_PASSWORD
```

Có thể truyền cả hai biến Viewer bằng --env bổ sung. Import production thay thế email, địa chỉ đường phố/thanh toán, mã bưu điện, điện thoại/fax, công ty trong dữ liệu mẫu mới, giữ quan hệ và thống kê địa lý. Không tự sửa bản ghi hiện hữu. Reset production nếu bật rõ ràng sẽ phục hồi mẫu đã anonymize và xóa chỉnh sửa. Không seed/reset database nghiệp vụ thật. Tắt cả hai biến khi vận hành bình thường.

## 5. HTTPS và truy cập public

Chỉ mở 80/443 và giữ app port riêng. Cấu hình CHINOOK_ALLOWED_HOSTS bằng hostname DNS thật. Ví dụ Caddy cài trên host:

```caddyfile
chinook.example.com {
    reverse_proxy 127.0.0.1:3000
}
```

Trỏ DNS tới máy chủ, kiểm tra TLS, forwarded headers tin cậy gồm X-Forwarded-Proto và WebSocket. Không tin tùy ý header forwarding từ client. Kiểm tra /up, đăng nhập, locale, Turbo navigation và charts bằng trình duyệt.

Production mặc định tắt tự đăng ký. Admin có thể provision Viewer riêng. Trước khi mở signup public, rà soát dữ liệu liên hệ, thông báo quyền riêng tư, xóa tài khoản, lưu giữ audit, mail recovery và chống lạm dụng. Chưa triển khai xác nhận email. Viewer đọc/xuất CSV catalog/store; quyền báo cáo tùy chọn. Không cấp quyền sửa dữ liệu/quản trị cho public.

Rate limit một tiến trình trả HTTP 429 cho authentication POST (20/IP/5 phút), workspace (300/tài khoản/phút) và export (10/tài khoản/phút). Bộ đếm reset khi restart; vẫn cần edge rate limit, giới hạn kích thước/kết nối và IP client chính xác. CSP giới hạn script same-origin và nonce theo session; giữ inline styles để tương thích UI. Permissions Policy chặn camera, microphone, geolocation, USB và payment. Giữ SSL, CSRF và authorization.

Nhúng iframe mặc định tắt. Chỉ khi hosting tin cậy yêu cầu, đặt `CHINOOK_IFRAME_ENABLED=1` và `CHINOOK_FRAME_ANCESTORS` thành danh sách origin HTTPS chính xác của trang cha, phân cách bằng dấu phẩy. Không dùng wildcard, path hoặc origin HTTP. Chế độ này thay chính sách cấm iframe và dùng session cookie Secure, HttpOnly, SameSite=None, Partitioned. Giữ HTTPS, CSRF và Host Authorization. Kiểm tra đăng nhập, đăng xuất và điều hướng trên trình duyệt thực tế; mức hỗ trợ cookie phân vùng tùy trình duyệt. Session được phân vùng theo trang cấp cao nhất.

## 6. Backup, restore và nâng cấp

Giữ runtime secret riêng. Dừng app trước khi copy toàn bộ storage kể cả SQLite sidecar; không copy file database đang chạy.

```bash
umask 077
mkdir -p "$HOME/chinook-backups"
backup="$HOME/chinook-backups/storage-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir "$backup"
docker stop rails-8-chinook-ransack
docker cp rails-8-chinook-ransack:/rails/storage/. "$backup/"
docker start rails-8-chinook-ransack
```

Nếu copy lỗi, giữ volume cũ và khởi động lại container. Lưu backup offsite an toàn. Restore vào volume khác có quyền ghi bằng helper container do operator quản lý, boot image tương ứng, kiểm tra integrity, tài khoản, counts và FTS. Không ghi đè volume tốt duy nhất.

Trước nâng cấp, giữ digest image cũ và volume backup, thử image mới trên volume restore rồi tạo lại container với secret/hostnames/storage cũ. Migration không đảo ngược cần snapshot database trước nâng cấp tương ứng để rollback. Không prune volume trong nâng cấp thông thường.

## 7. Xử lý lỗi và phạm vi bảo mật

| Hiện tượng | Kiểm tra |
|---|---|
| 403 host bị chặn | CHINOOK_ALLOWED_HOSTS và proxy Host |
| Redirect loop | HTTPS ingress và X-Forwarded-Proto |
| Catalog rỗng/không login | Seed riêng một lần |
| 429 | Cửa sổ rate limit và proxy/client IP |
| Mất session | Secret ổn định và SQLite bền vững |
| SQLite readonly | Quyền sở hữu và mount volume |
| Recovery email lỗi | Cấu hình mail và delivery backend |

Rà soát advisory Ruby, JS, Debian và SQLite đóng gói trước public exposure. FTS5 CVE-2026-152923 chưa giải quyết cho đến khi xác minh runtime library đã vá. Hardening ứng dụng không phải bản vá lỗ hổng bộ nhớ upstream. Đây là dự án học tập/demo, không phải chứng nhận production security cho dữ liệu thật.
