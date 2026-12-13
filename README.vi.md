# Rails 8 Chinook Ransack

> 🌐 Language / Ngôn ngữ: [English](README.md) | **Tiếng Việt**

[![CI](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/actions/workflows/ci.yml)
![Ruby 3.4.13](https://img.shields.io/badge/Ruby-3.4.13-CC342D) ![Rails 8.1](https://img.shields.io/badge/Rails-8.1-CC0000) ![Ransack](https://img.shields.io/badge/Search-Ransack-606060) ![Hotwire](https://img.shields.io/badge/UI-Hotwire-606060) ![SQLite](https://img.shields.io/badge/Database-SQLite-003B57) [![MIT](https://img.shields.io/badge/License-MIT-blue)](LICENSE) [![Release](https://img.shields.io/badge/Release-v1.0.0-blue)](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) [![GHCR](https://img.shields.io/badge/GHCR-Public-2496ED)](https://github.com/users/dangkhoa2016/packages/container/package/rails-8-chinook-ransack)

**Tìm kiếm dữ liệu quan hệ nâng cao · Quản lý danh mục âm nhạc và cửa hàng · Phân tích kinh doanh**

Rails 8 Chinook Ransack phát triển bộ dữ liệu mẫu Chinook thành ứng dụng Rails full-stack để khám phá, tìm kiếm, quản lý và phân tích dữ liệu cửa hàng âm nhạc có liên kết.

Xây dựng trên dịch vụ tìm kiếm Ransack dùng chung, SQLite FTS5 (Full-Text Search 5, tìm kiếm toàn văn) và Hotwire, ứng dụng kết hợp truy vấn association nhiều cấp, không gian làm việc tương tác, thao tác hàng loạt trong giao dịch, phân quyền theo vai trò có thể cấu hình và báo cáo tích hợp — theo kiến trúc MVC của Rails, không cần SPA hoặc dịch vụ tìm kiếm riêng.

[Chạy thử](#chạy-thử) · [Điểm nổi bật](#điểm-nổi-bật-kỹ-thuật) · [Tính năng](#tính-năng) · [Báo cáo](#báo-cáo--thống-kê) · [Kiểm thử](#kiểm-thử-và-chất-lượng-mã-nguồn) · [Công nghệ](#công-nghệ-sử-dụng) · [Kiến trúc](#kiến-trúc-ứng-dụng) · [Docker](#docker-và-production) · [Bộ ảnh giao diện](SCREENSHOTS.vi.md)

## Chạy thử

Cài Ruby 3.4.13 cùng Bundler, Node.js 26, Yarn Classic 1.22, Git và công cụ dòng lệnh SQLite 3.34 trở lên có FTS5 với tokenizer trigram.

Trên Ubuntu/Debian, ví dụ các gói hệ thống cần cho bước cài đặt và biên dịch gem native (không thay thế hướng dẫn cài Ruby hoặc Node.js của hệ điều hành):

```bash
sudo apt-get update
sudo apt-get install -y build-essential git pkg-config libyaml-dev libsqlite3-dev sqlite3
```

Trước khi chạy `bin/setup`, kiểm tra bản SQLite CLI thực sự được chọn qua `PATH` và khả năng tạo bảng FTS5 với tokenizer trigram:

```bash
command -v sqlite3
sqlite3 --version
sqlite3 :memory: "CREATE VIRTUAL TABLE fts_check USING fts5(name, tokenize='trigram');"
```

Lệnh cuối phải chạy thành công. Nếu gặp lỗi `no such module: fts5` hoặc tokenizer không được hỗ trợ, hãy cài bản SQLite CLI tương thích và điều chỉnh `PATH`. Chỉ kiểm tra phiên bản SQLite là chưa đủ. Nếu lần setup trước đã để lại cơ sở dữ liệu thiếu bảng FTS5, hãy sao lưu cơ sở dữ liệu đó trước khi tạo lại; không xóa dữ liệu cần giữ.

Trước khi setup, nạp `ADMIN_EMAIL` và `ADMIN_PASSWORD` từ môi trường riêng hoặc secret manager. Mật khẩu seed ít nhất 16 ký tự. Nếu cần Viewer, cấu hình thêm cả `USER_EMAIL` và `USER_PASSWORD`. Không commit credential hoặc ghi mật khẩu vào command history.

Sau đó clone kho mã nguồn và chạy:

```bash
git clone https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack.git
cd Rails-8-Chinook-Ransack
yarn install --frozen-lockfile
bin/setup
unset ADMIN_EMAIL ADMIN_PASSWORD USER_EMAIL USER_PASSWORD
bin/dev
```

Mở [http://localhost:3000](http://localhost:3000). Đăng nhập bằng tài khoản riêng đã cấu hình. Không có tài khoản hoặc mật khẩu seed mặc định.

1. Đăng nhập bằng tài khoản Viewer, chọn **Tiếng Việt**, rồi mở **Âm Nhạc → Bộ Sưu Tập** và lọc theo nghệ sĩ `AC/DC`.
2. Mở album để xem bài hát. **Quay về kết quả** khôi phục từ khóa, bộ lọc, thứ tự sắp xếp và chế độ hiển thị.
3. Lưu chế độ xem cho tài khoản, chia sẻ URL đã lọc hoặc xuất kết quả thành CSV.
4. Với quản trị viên, mở **Báo cáo & Thống kê** để xem sáu trang báo cáo, lọc theo ngày và xuất số liệu tương ứng.
5. Với quản trị viên, chọn bản ghi để xem trước phạm vi sửa hoặc xóa hàng loạt. Sau khi thực hiện, mở **Nhật ký thao tác** để xem thay đổi.

Dùng `bin/rails db:seed` nếu lần nạp dữ liệu mẫu trước bị gián đoạn. Để xóa cơ sở dữ liệu phát triển và khôi phục dữ liệu mẫu ban đầu, chạy `RAILS_ENV=development bin/rails db:reset` (lệnh xóa dữ liệu, chỉ dùng khi phát triển cục bộ).

## Tổng quan dự án

![Phân tích doanh thu — giao diện tối, tiếng Việt](screenshots/reports-sales-dark-vi.png)

| Dữ liệu và tìm kiếm | Nghiệp vụ và phân tích | Chất lượng kỹ thuật |
| --- | --- | --- |
| 11 nhóm tài nguyên · 15.607 dòng dữ liệu mẫu | 80 mã quyền hạn · 6 trang báo cáo | [Kết quả CI](.github/workflows/ci.yml) |
| 92 khai báo trường tìm kiếm · 12 model hỗ trợ Ransack | 40 thẻ KPI · 32 mục phân tích | Ngưỡng line coverage Ruby trong app/ 100% |

[Release v1.0.0](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) · [Docker image công khai](https://github.com/users/dangkhoa2016/packages/container/package/rails-8-chinook-ransack) · [35 ảnh giao diện](SCREENSHOTS.vi.md)

## Tài liệu

[Danh mục tài liệu](docs/README.vi.md) · [Báo cáo & Thống kê](docs/REPORTS.vi.md) · [Nhật ký thay đổi](CHANGELOG.vi.md) · [Ghi chú giấy phép](LICENSE-NOTES.vi.md) · [Đóng góp](.github/CONTRIBUTING.vi.md) · [Bảo mật](.github/SECURITY.vi.md) · [Hỗ trợ](.github/SUPPORT.vi.md)

## Điểm nổi bật kỹ thuật

### Tìm kiếm dữ liệu quan hệ nâng cao và FTS5 kết hợp

**Ransack là lớp truy vấn cốt lõi, không chỉ là ô tìm kiếm.** Toàn bộ 11 controller tài nguyên danh mục và cửa hàng dùng chung quy trình lọc. 12 model khai báo allowlist thuộc tính và association. Các dịch vụ tìm kiếm chứa 92 khai báo trường và ứng dụng có 17 vị trí gọi Ransack trực tiếp (số đếm tĩnh từ mã nguồn, không phải số predicate được kiểm thử độc lập).

Tìm qua association nhiều cấp, kết hợp điều kiện OR, chọn nhiều bản ghi liên quan bằng autocomplete phía máy chủ và lọc khoảng số hoặc ngày. Với điều kiện tìm tên bài hát được hỗ trợ, chỉ mục SQLite FTS5 trigram thu hẹp tập ứng viên trước khi Ransack áp dụng lại điều kiện gốc. Không cần máy chủ tìm kiếm riêng.

![Bộ lọc album nâng cao — giao diện tối](screenshots/albums-filters-dark-en.png)

```mermaid
flowchart LR
    UI["Không gian tìm kiếm"] --> S["Định nghĩa + phân tích bộ lọc"]
    S --> F["Filterable dùng chung"]
    F --> N["Active Record scopes / FTS5 tùy điều kiện"]
    N --> R["Predicate Ransack"]
    R --> Q["Tập bản ghi khớp bộ lọc"]
    Q --> P["Pagy + Hotwire"]
    Q --> E["Xuất CSV"]
```

Ví dụ truy vấn qua hai quan hệ (dòng hóa đơn → hóa đơn → khách hàng):

```ruby
InvoiceLine.includes(:customer)
  .ransack(invoice_customer_first_name_or_invoice_customer_last_name_cont: query)
  .result
```

Các [dịch vụ tìm kiếm](app/services/search) và [Filterable concern](app/controllers/concerns/filterable.rb) ánh xạ dữ liệu đầu vào được chấp nhận sang predicate hoặc scope Active Record rõ ràng. Giao diện sử dụng cùng tập bản ghi khớp bộ lọc với chức năng xuất toàn bộ kết quả ra CSV; Pundit chịu trách nhiệm phân quyền. Xem [ví dụ truy vấn](manual/README.vi.md).

### Không gian làm việc tương tác với Hotwire

Chuyển giữa bảng và thẻ, lưu chế độ xem cá nhân, chia sẻ URL đã lọc, cấu hình sắp xếp và kích thước trang, quay lại từ chi tiết mà không mất ngữ cảnh tìm kiếm. Bảy danh sách liên quan dùng Turbo Stream nguyên bản và Pagy để chỉ cập nhật vùng bản ghi liên quan. Bảng báo cáo dùng Turbo Frame độc lập, giữ nguyên biểu đồ và KPI. Không cần SPA riêng.

### Thao tác hàng loạt trong giao dịch và phân quyền chi tiết

Xem trước sửa và xóa có kiểm tra phụ thuộc cho tối đa 50 bản ghi. Giao dịch sửa được hoàn tác khi dữ liệu không hợp lệ; có thể xóa giá trị trường tùy chọn. Quản lý vai trò tùy chỉnh qua 80 mã quyền hạn (61 có thể cấu hình), bảo vệ quản trị viên khả dụng cuối cùng và vô hiệu hóa phiên khi thay đổi vai trò hoặc trạng thái khóa.

![Xem trước thao tác xóa có phụ thuộc](screenshots/bulk-delete-dependencies-light-en.png)

### Truy vết hoạt động và phân tích kinh doanh tích hợp

Lọc nhật ký theo tác nhân, hành động và thời gian tới giây. Nhật ký lưu tên trường thay vì mật khẩu hoặc giá trị bộ lọc đã gửi. Sáu trang báo cáo cung cấp 40 thẻ KPI và 32 mục phân tích, biểu đồ Chart.js, bộ lọc ngày và cách nhóm, liên kết chi tiết và xuất CSV. Khôi phục demo được bật rõ ràng sẽ thay thế 15.607 dòng dữ liệu mẫu trong một giao dịch, bảo toàn tài khoản, vai trò, quyền hạn, chế độ xem đã lưu và lịch sử hoạt động.

![Nhật ký thao tác trên thiết bị di động](screenshots/admin-activity-log-mobile-dark-vi.png)

## Tính năng

| Nhóm | Khả năng |
| --- | --- |
| Danh mục và cửa hàng | Mười một nhóm tài nguyên, điều hướng theo quan hệ và giao diện bảng/thẻ dùng chung |
| Tìm kiếm | Bộ lọc theo quan hệ và khoảng giá trị, gợi ý tự động từ máy chủ, sắp xếp, phân trang và chia sẻ URL đã lọc |
| Truy cập dữ liệu | Tìm chuỗi con trong tên bài hát với SQLite FTS5, chỉ mục cơ sở dữ liệu và ràng buộc duy nhất cho bài hát trong danh sách phát |
| Không gian làm việc | Chế độ xem đã lưu, xuất CSV và giữ ngữ cảnh tìm kiếm khi quay lại từ trang chi tiết |
| Bản ghi liên quan | Bảy danh sách ở trang chi tiết, phân trang phía máy chủ bằng Pagy, cập nhật bằng Turbo Stream và liên kết đến danh sách tài nguyên đã lọc |
| Thao tác hàng loạt | Chọn rõ bản ghi và xem trước tối đa 50 bản ghi; hoàn tác giao dịch sửa khi dữ liệu không hợp lệ; có thể xóa giá trị của trường tùy chọn; xem trước và xác nhận xóa bản ghi phụ thuộc |
| Phân quyền và truy vết | Xác thực Devise, chính sách Pundit, quản lý người dùng và vai trò, thống kê quản trị và nhật ký thao tác có bộ lọc |
| Báo cáo & Thống kê | Sáu trang với chỉ số tổng hợp, bộ lọc theo tiêu chí phân tích, biểu đồ Chart.js, liên kết chi tiết từ chỉ số và dòng bảng, phân trang Turbo Frame và xuất CSV |
| Giao diện | Bootstrap và Hotwire, tương thích nhiều màn hình, hỗ trợ tiếng Anh/Việt và lưu lựa chọn sáng/tối |

![Danh sách bài hát — giao diện di động, tiếng Việt](screenshots/tracks-table-mobile-dark-vi.png)

![Bảng quyền theo vai trò — giao diện tối, tiếng Việt](screenshots/admin-permissions-dark-vi.png)

Xem [bộ ảnh giao diện](SCREENSHOTS.vi.md) để tham khảo bộ lọc, chọn bản ghi hàng loạt, chế độ tối và giao diện trên thiết bị di động.

## Báo cáo & Thống kê

| Trang | Nội dung phân tích |
| --- | --- |
| Tổng quan kinh doanh | Doanh thu hóa đơn, doanh thu theo dòng hóa đơn, chênh lệch, xu hướng và số lượng bán |
| Phân tích doanh thu | Số hóa đơn, địa điểm thanh toán, doanh thu theo nghệ sĩ, album và thể loại |
| Phân tích khách hàng | Chi tiêu, tần suất mua, phân bố địa lý và lần mua đầu tiên |
| Phân tích âm nhạc | Cơ cấu danh mục, xếp hạng doanh số, bài hát chưa bán và danh sách phát |
| Hiệu quả nhân viên | Doanh thu theo phân công khách hàng hiện tại, cơ cấu quản lý và chức danh |
| Thống kê quản trị | Tài khoản, vai trò, quyền có hiệu lực và nhật ký hoạt động |

Sáu trang hiển thị tổng cộng 40 thẻ chỉ số và 32 mục phân tích, tính cả các chỉ số xuất hiện trên nhiều trang. Chọn khoảng ngày và cách nhóm theo ngày, tháng, quý hoặc năm. Chỉ số và dòng bảng mở trang chi tiết theo phạm vi đã lọc; biểu đồ được khởi tạo khi tab hiển thị, còn Turbo Frame phân trang từng bảng độc lập. CSV báo cáo giữ đầy đủ kết quả phù hợp với bộ lọc. Xem [hướng dẫn báo cáo](docs/REPORTS.vi.md) để hiểu cách tính, quyền truy cập và giới hạn số liệu.

![Tổng quan kinh doanh — giao diện di động, tiếng Việt](screenshots/reports-overview-mobile-dark-vi.png)

## Công nghệ sử dụng

| Lớp | Công nghệ |
| --- | --- |
| Môi trường chạy và web | Ruby 3.4.13, Rails 8.1, Puma |
| Dữ liệu và tìm kiếm | Active Record, SQLite, FTS5, Ransack, Pagy 43 |
| Xác thực và phân quyền | Devise, Pundit |
| Giao diện | Hotwire (Turbo và Stimulus), Bootstrap 5, Bootstrap Icons, Choices, Chart.js 4 |
| Công cụ frontend | Importmap, Sprockets, cssbundling-rails, Sass, PostCSS, Node.js 26, Yarn Classic 1.22 |
| Chất lượng mã nguồn | Minitest, Capybara, Selenium, SimpleCov, RuboCop |
| Đóng gói và CI | Docker, GitHub Actions |

Xem [Gemfile.lock](Gemfile.lock), [package.json](package.json) và [yarn.lock](yarn.lock) để biết chi tiết các thư viện.

## Kiến trúc ứng dụng

Ứng dụng tuân theo MVC của Rails. Controller sử dụng Devise và Pundit để xác thực và phân quyền, sử dụng dịch vụ tìm kiếm dùng chung, kiểm tra kế hoạch thao tác hàng loạt hoặc truy vấn báo cáo. Active Record xử lý dữ liệu và giao dịch; các view dùng chung kết hợp Hotwire và Chart.js để hiển thị kết quả.

Danh sách tài nguyên dùng Pagy 43 để phân trang phía máy chủ. Bảy danh sách ở trang chi tiết (album của nghệ sĩ; bài hát của album, danh sách phát, thể loại và loại phương tiện; hóa đơn của khách hàng; dòng hóa đơn) dùng Pagy và Turbo Stream để chỉ cập nhật vùng bản ghi liên quan. Liên kết Xem tất cả mở danh sách tài nguyên đã lọc tương ứng. Riêng bảng báo cáo phân trang kết quả tổng hợp trong bộ nhớ bằng các Turbo Frame độc lập; Stimulus khởi tạo Chart.js khi tab biểu đồ hiển thị.

```mermaid
flowchart TD
    B["Trình duyệt · Bootstrap / Hotwire / Stimulus / Chart.js"] --> C["Rails routes và controllers"]
    A["Devise / Pundit"] -.-> C
    C --> S["Định nghĩa và phân tích bộ lọc · Ransack"]
    C --> U["Xem trước và xác minh thao tác hàng loạt"]
    C --> R["Bộ lọc và truy vấn tổng hợp báo cáo"]
    C --> M["Active Record · giao dịch và nhật ký"]
    S --> M
    U --> M
    R --> M
    M --> D["SQLite · chỉ mục cơ sở dữ liệu / FTS5"]
    C --> V["Views và helpers dùng chung · phân trang Pagy"]
    V --> B
```

| Đường dẫn | Trách nhiệm |
| --- | --- |
| [app/controllers](app/controllers) | Xử lý HTTP, thao tác tài nguyên, phân trang và thao tác hàng loạt |
| [app/models](app/models) | Quan hệ dữ liệu, kiểm tra hợp lệ và tính toàn vẹn |
| [app/policies](app/policies) | Phân quyền theo vai trò |
| [app/services/search](app/services/search) | Định nghĩa, phân tích bộ lọc và tìm kiếm quan hệ dùng chung |
| [app/queries/reports](app/queries/reports) | Bộ lọc, chỉ số tổng hợp và truy vấn chi tiết báo cáo |
| [app/helpers](app/helpers), [app/views](app/views), [app/javascript](app/javascript) | Giao diện, biểu mẫu và hành vi tương tác dùng chung |
| [config](config), [db](db) | Cấu hình môi trường chạy, lược đồ và dữ liệu mẫu |
| [test](test) | Kiểm thử mô hình, tích hợp và trình duyệt |

Tham khảo [ví dụ Active Record và Ransack chỉ đọc](manual/README.vi.md) để khám phá mô hình dữ liệu.

## Bộ dữ liệu mẫu Chinook

Chinook mô phỏng cửa hàng nội dung đa phương tiện với nghệ sĩ, album, bài hát, danh sách phát, khách hàng, nhân viên và hóa đơn. Bộ dữ liệu mẫu được lưu trong [11 tệp CSV](db/data) và nạp bằng trình nhập dùng chung cho seed và khôi phục dữ liệu demo. Dữ liệu bao gồm:

| Thực thể | Số bản ghi |
| --- | ---: |
| Nghệ sĩ | 275 |
| Album | 347 |
| Bài hát | 3.503 |
| Thể loại | 25 |
| Loại phương tiện | 5 |
| Danh sách phát | 18 |
| Bản ghi liên kết danh sách phát – bài hát | 8.715 |
| Khách hàng | 59 |
| Nhân viên | 8 |
| Hóa đơn | 412 |
| Dòng hóa đơn | 2.240 |

Số lượng trên mô tả dữ liệu mẫu đi kèm, không phải cơ sở dữ liệu đang chạy hoặc đã chỉnh sửa. SQLite giúp đơn giản hóa việc cài đặt và phù hợp với ứng dụng minh họa một tiến trình, không hàm ý khả năng mở rộng cho mọi môi trường production. Ứng dụng cũng quản lý bài hát trong danh sách phát, chế độ xem đã lưu và nhật ký thao tác. Xem [ghi nhận nguồn dữ liệu](THIRD_PARTY_NOTICES.vi.md).

## Xác thực và phân quyền

| Khả năng | Quản trị viên | Biên tập viên (mặc định) | Người xem (mặc định) |
| --- | --- | --- | --- |
| Duyệt, tìm kiếm danh mục và cửa hàng; xuất CSV | Có | Có | Có |
| Quản lý chế độ xem đã lưu và hồ sơ cá nhân | Có | Có | Có |
| Tạo và sửa bản ghi; sửa hàng loạt | Có | Có | Không |
| Xóa bản ghi; xóa hàng loạt | Có | Không | Không |
| Xem báo cáo kinh doanh | Có | Không (có thể cấp) | Không (có thể cấp) |
| Xuất CSV báo cáo (cần quyền xem) | Có | Không (có thể cấp riêng) | Không (có thể cấp riêng) |
| Xem thống kê quản trị | Có | Không | Không |
| Quản lý người dùng, vai trò, quyền hạn; xem nhật ký | Có | Không | Không |
| Khôi phục dữ liệu mẫu (khi bật rõ ràng) | Có | Không | Không |

Mỗi người dùng có một vai trò. Quyền Administrator được bảo vệ; Viewer, Editor và các vai trò tùy chỉnh có thể được cấp quyền tạo, sửa, xóa, sửa hàng loạt và xóa hàng loạt theo từng tài nguyên. Mọi vai trò đăng nhập giữ quyền đọc danh mục/cửa hàng, xuất CSV của giao diện quản lý và lưu chế độ xem cá nhân. Viewer mặc định chỉ đọc; thay đổi quyền ghi hoặc quyền báo cáo của vai trò này cũng ảnh hưởng tài khoản tự đăng ký.

Ứng dụng định nghĩa 80 mã quyền hạn, gồm 61 quyền có thể cấu hình và 19 quyền cố định. Mục Quản trị cung cấp quản lý người dùng, chỉnh sửa vai trò và bảng quyền có hiệu lực. Có thể cấp riêng quyền xem báo cáo kinh doanh và xuất CSV báo cáo; thống kê quản trị chỉ dành cho quản trị viên. Xem [hướng dẫn báo cáo](docs/REPORTS.vi.md) để hiểu các chỉ số và quy tắc phân quyền.

Khóa tài khoản sử dụng chính sách khóa/mở khóa hiện có của Devise. Thao tác quản trị không thể loại bỏ quản trị viên khả dụng cuối cùng; việc khóa do đăng nhập thất bại vẫn có thời hạn.

Trong production, Devise mở khóa tài khoản theo thời gian khi `CHINOOK_MAILER_HOST` không có giá trị hoặc chỉ chứa khoảng trắng; khi có giá trị host không rỗng, Devise cũng bật mở khóa qua email. Việc gửi email thực tế cần cấu hình địa chỉ gửi (`CHINOOK_MAILER_SENDER`) và dịch vụ gửi thư hoạt động. Mở khóa tài khoản và đặt lại mật khẩu là hai thao tác riêng. Thay đổi vai trò hoặc trạng thái khóa của người dùng làm mất hiệu lực các phiên đăng nhập và cookie ghi nhớ hiện có.

Tự đăng ký tạo tài khoản Viewer (mã vai trò lưu trữ vẫn là `user`); giá trị vai trò gửi lên không thể cấp quyền quản trị. Không công khai credential quản trị. Kiểm tra tài khoản hiện hữu và đổi mật khẩu từng bị lộ trước khi triển khai public; thay đổi biến seed không cập nhật tài khoản hiện hữu.

Nhật ký quản trị ghi lại thay đổi bản ghi thành công, thao tác quản trị, đăng nhập, đăng xuất, đăng ký, cập nhật hồ sơ có thay đổi, áp dụng bộ lọc và xuất CSV của danh mục hoặc báo cáo. Nhật ký chỉ lưu tên trường lọc hoặc trường hồ sơ thay đổi, không lưu giá trị gửi lên hay mật khẩu. Trang chi tiết người dùng hiển thị thao tác do tài khoản thực hiện hoặc tác động đến tài khoản đó. Việc xem thông thường không tạo nhật ký. Có thể lọc nhật ký theo người dùng, hành động và khoảng thời gian đến giây.

### Khôi phục dữ liệu mẫu

Đối với môi trường demo cô lập, chủ động đặt `CHINOOK_DEMO_RESET=1` trước khi khởi động Rails. Quản trị viên có thể mở **Quản trị → Khôi phục dữ liệu mẫu** và xác nhận khôi phục toàn bộ mười một tài nguyên Chinook. Thao tác chạy trong một giao dịch: dữ liệu danh mục/cửa hàng đã sửa và tạo mới sẽ được thay thế bằng dữ liệu mẫu đi kèm, trong khi tài khoản, vai trò, quyền hạn, chế độ xem đã lưu và nhật ký cũ được giữ nguyên. Trang khôi phục hiển thị số bản ghi hiện tại theo tài nguyên. Hệ thống ghi thêm sự kiện khôi phục. Tính năng mặc định tắt, kể cả trong production; không bật với database chứa dữ liệu nghiệp vụ thực tế.

## Phát triển và cấu hình

`bin/dev` chạy Rails và trình theo dõi tài nguyên frontend từ `Procfile.dev`. Đổi cổng bằng `PORT=4000 bin/dev`. Để chạy riêng Rails sau khi biên dịch tài nguyên frontend:

```bash
yarn build:css
bin/rails server
```

Các file SQLite nằm trong `storage/`. Rails nạp `db/structure.sql`, trong đó có chỉ mục FTS5 để tìm theo tên bài hát. Chạy `bin/rails db:migrate` để thêm chỉ mục và áp dụng ràng buộc mỗi bài hát chỉ xuất hiện một lần trong một playlist. Xem [env.sample](env.sample) để biết các biến cấu hình môi trường Rails, cổng, số luồng và worker của Puma. Thiết lập biến môi trường rõ ràng cho môi trường chạy; tệp mẫu không tự động được nạp. Môi trường phát triển dùng adapter bất đồng bộ (`async`) cho Action Cable.

## Kiểm thử và chất lượng mã nguồn

Dùng RuboCop để kiểm tra cú pháp Ruby, các lỗi thường gặp và quy ước Rails. CI chạy cùng lệnh kiểm tra.

```bash
bundle exec rubocop
```

```bash
bin/rails test
yarn build:css
CHINOOK_SYSTEM_TEST=1 bin/rails test:system
```

Lệnh đầu chạy các kiểm thử Rails không thuộc nhóm system test bằng Minitest. Bộ kiểm thử trình duyệt dùng Capybara và Selenium với Chrome hoặc Chromium. Đặt `CHROME_BIN` nếu cần chọn đường dẫn trình duyệt cụ thể.

SimpleCov đo độ bao phủ dòng mã và nhánh. Sau khi biên dịch tài nguyên frontend, đo độ bao phủ cho các file Ruby trong `app/` với một lần chạy toàn bộ kiểm thử.

```bash
COVERAGE=1 CHINOOK_SYSTEM_TEST=1 SKIP_CSS_BUILD=1 PARALLEL_WORKERS=1 bin/rails test "test/**/*_test.rb"
```

Mở `coverage/index.html` để xem các dòng và nhánh chưa có kiểm thử. [GitHub Actions](.github/workflows/ci.yml) dùng cùng lệnh đo và yêu cầu độ bao phủ dòng mã Ruby của ứng dụng đạt 100% (không phải độ bao phủ nhánh 100%) khi có push lên `main` hoặc pull request nhắm vào `main`.

**Kết quả kiểm thử:** xem [CI workflow](.github/workflows/ci.yml) và [Release v1.0.0](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) để tra cứu kết quả của phiên bản đã phát hành. Badge CI phản ánh trạng thái của nhánh main. Xem [hướng dẫn kiểm thử](docs/TESTING.vi.md).

## Docker và production

Dùng phần Chạy thử để trải nghiệm giao diện khi phát triển mà không cần proxy TLS. Docker dưới đây dành cho đánh giá môi trường production, không phải demo trình duyệt chỉ với một lệnh. Container v1.0.0 hướng đến `linux/amd64` và `linux/arm64`. Xem [Release v1.0.0](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) để tra cứu digest đã công bố và kết quả native build, smoke test. Docker tự chọn kiến trúc phù hợp. Dùng volume SQLite có tên:

```bash
docker pull ghcr.io/dangkhoa2016/rails-8-chinook-ransack:v1.0.0
export SECRET_KEY_BASE="$(openssl rand -hex 64)"
docker run --name rails-8-chinook-ransack --detach \
  --publish 127.0.0.1:3000:3000 \
  --env SECRET_KEY_BASE \
  --mount type=volume,source=chinook-data,target=/rails/storage \
  ghcr.io/dangkhoa2016/rails-8-chinook-ransack:v1.0.0
```

Để build image riêng từ mã nguồn đã checkout, chạy `docker build -t rails-8-chinook-ransack .` và thay tên image khi khởi chạy.

Khi tạo lại container, lấy `SECRET_KEY_BASE` cố định từ nơi quản lý secret của môi trường triển khai. Giữ và sao lưu volume `chinook-data`. Script khởi động chuẩn bị cơ sở dữ liệu trước khi Puma chạy. Image nhiều giai đoạn chạy bằng người dùng không có quyền root và không chứa các thư viện dành cho phát triển/kiểm thử.

Production chuyển hướng HTTP sang HTTPS. Dùng reverse proxy xử lý TLS, kết nối tới cổng đã bind và chuyển tiếp header `X-Forwarded-Proto: https`. Để kiểm tra trực tiếp container ở máy cục bộ, mô phỏng header của proxy.

```bash
curl --fail --header 'X-Forwarded-Proto: https' http://127.0.0.1:3000/up
```

Container mặc định chạy một tiến trình Puma và dùng adapter bất đồng bộ (`async`) của Action Cable trong tiến trình. Không cần Redis. Triển khai nhiều tiến trình hoặc nhiều máy cần adapter dùng chung và kiểm thử riêng.

Cơ sở dữ liệu production mới mặc định rỗng. Development và test khi chủ động bật seed yêu cầu `ADMIN_EMAIL` và `ADMIN_PASSWORD` riêng. Production cần thêm `CHINOOK_DEMO_SEED=1`. Mọi mật khẩu seed ít nhất 16 ký tự; cặp Viewer (`USER_EMAIL`, `USER_PASSWORD`) là tùy chọn. Credentials seed không tự đổi mật khẩu tài khoản hiện hữu.

Với volume demo cô lập, truyền các biến từ nơi quản lý secret chỉ cho lệnh seed:

```bash
docker exec --env CHINOOK_DEMO_SEED=1 \
  --env ADMIN_EMAIL --env ADMIN_PASSWORD \
  rails-8-chinook-ransack ./bin/rails db:seed
```

Có thể truyền thêm `--env USER_EMAIL --env USER_PASSWORD` sau khi cấu hình cả hai biến. Tắt `CHINOOK_DEMO_SEED` khi chạy ứng dụng bình thường. Dùng image đã được nghiệm thu cho release này.

Tự đăng ký tạo tài khoản Viewer, mặc định có quyền đọc và xuất CSV trong giao diện quản lý danh mục và dữ liệu bán hàng; đây không phải mức công khai phù hợp với dữ liệu kinh doanh mật. Quyền ghi và quyền báo cáo của Viewer có thể được cấu hình; tự đăng ký không cấp quyền quản trị. Cần cấu hình chính sách đăng ký và quyền truy cập dữ liệu trước khi triển khai công khai. Rà soát cảnh báo bảo mật hiện hành của thư viện và image nền, quy trình sao lưu và khôi phục, TLS và yêu cầu vận hành của môi trường triển khai. Khôi phục mật khẩu cần cấu hình địa chỉ gửi, URL ứng dụng và dịch vụ gửi thư; bản demo chưa cung cấp dịch vụ gửi thư production.

Để tự triển khai đầy đủ, xem [hướng dẫn self-hosting](docs/DEPLOYMENT.vi.md). Production dùng host allowlist rõ ràng, mặc định tắt signup, yêu cầu mật khẩu tài khoản tối thiểu 12 ký tự, anonymize dữ liệu liên hệ mẫu và bật rate limit cùng security headers.

## Giấy phép và nguồn dữ liệu mẫu

Mã nguồn ứng dụng được phát hành theo [giấy phép MIT](LICENSE). Các thành phần của bên thứ ba vẫn tuân theo giấy phép tương ứng.

Dữ liệu mẫu có nguồn từ [Chinook Database](https://github.com/lerocha/chinook-database). Xem [thông báo bản quyền bên thứ ba](THIRD_PARTY_NOTICES.vi.md) để biết giấy phép của dự án nguồn.
