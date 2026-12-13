# Chinook Management

> 🌐 Language / Ngôn ngữ: [English](README.md) | **Tiếng Việt**

[![CI](https://github.com/dangkhoa2016/Rails-Chinook-Ransack/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/dangkhoa2016/Rails-Chinook-Ransack/actions/workflows/ci.yml)
![Ruby 3.4.13](https://img.shields.io/badge/Ruby-3.4.13-CC342D) ![Rails 8.1](https://img.shields.io/badge/Rails-8.1-CC0000) ![Ransack](https://img.shields.io/badge/Search-Ransack-606060) ![Hotwire](https://img.shields.io/badge/UI-Hotwire-606060) ![SQLite](https://img.shields.io/badge/Database-SQLite-003B57) [![MIT](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

**Quản lý danh mục âm nhạc, cửa hàng và phân tích kinh doanh**

Chinook Management là ứng dụng web full-stack Ruby on Rails 8.1, cung cấp giao diện quản lý thống nhất cho danh mục âm nhạc, khách hàng, nhân viên và hóa đơn trên bộ dữ liệu mẫu Chinook. Tìm kiếm dữ liệu quan hệ bằng Ransack, thao tác hàng loạt an toàn trong giao dịch, phân quyền theo vai trò và khám phá các chỉ số kinh doanh ngay trên ứng dụng.

**11 nhóm tài nguyên · 6 trang báo cáo · 80 mã quyền (61 có thể cấu hình) · Tiếng Anh và tiếng Việt**

![Phân tích doanh thu — giao diện tối, tiếng Việt](screenshots/reports-sales-dark-vi.png)

[Chạy thử](#chạy-thử) · [Tính năng](#tính-năng) · [Báo cáo](#báo-cáo--thống-kê) · [Kiểm thử](#kiểm-thử-và-chất-lượng-mã-nguồn) · [Công nghệ](#công-nghệ-sử-dụng) · [Kiến trúc](#kiến-trúc-ứng-dụng) · [Docker](#docker-và-production) · [Bộ ảnh giao diện](SCREENSHOTS.vi.md)

## Tài liệu

[Danh mục tài liệu](docs/README.vi.md) · [Báo cáo & Thống kê](docs/REPORTS.vi.md) · [Nhật ký thay đổi](CHANGELOG.vi.md) · [Ghi chú giấy phép](LICENSE-NOTES.vi.md) · [Đóng góp](.github/CONTRIBUTING.vi.md) · [Bảo mật](.github/SECURITY.vi.md) · [Hỗ trợ](.github/SUPPORT.vi.md)

## Chạy thử

Cài Ruby 3.4.13 cùng Bundler, công cụ dòng lệnh SQLite 3.34 trở lên có FTS5, Node.js 22 và Yarn Classic 1.22. Cài Git và trình biên dịch/công cụ build nếu hệ điều hành cần biên dịch gem native. Sau đó clone kho mã nguồn và chạy:

```bash
git clone https://github.com/dangkhoa2016/Rails-Chinook-Ransack.git
cd Rails-Chinook-Ransack
yarn install --frozen-lockfile
bin/setup
bin/dev
```

Mở [http://localhost:3000](http://localhost:3000). Chỉ dùng trong môi trường phát triển cục bộ cô lập: với cơ sở dữ liệu phát triển mới, `bin/setup` nạp Chinook và tạo hai tài khoản mẫu.

| Vai trò | Email | Mật khẩu |
| --- | --- | --- |
| Admin | `admin@example.com` | `password123` |
| Viewer (mặc định chỉ đọc) | `user@example.com` | `password123` |

1. Mở **Album**, tìm một album và lọc theo nghệ sĩ.
2. Mở album để xem bài hát. **Quay về kết quả** khôi phục từ khóa, bộ lọc, thứ tự sắp xếp và chế độ hiển thị.
3. Lưu chế độ xem cho tài khoản, chia sẻ URL đã lọc hoặc xuất kết quả thành CSV.
4. Với quản trị viên, mở **Báo cáo & Thống kê** để xem sáu trang báo cáo, lọc theo ngày và xuất số liệu tương ứng.
5. Với quản trị viên, chọn bản ghi để xem trước phạm vi sửa hoặc xóa hàng loạt. Sau khi thực hiện, mở **Nhật ký thao tác** để xem thay đổi.

Dùng `bin/rails db:seed` nếu lần nạp dữ liệu mẫu trước bị gián đoạn. Để xóa cơ sở dữ liệu phát triển và khôi phục dữ liệu mẫu ban đầu, chạy `RAILS_ENV=development bin/rails db:reset` (lệnh xóa dữ liệu, chỉ dùng khi phát triển cục bộ).

## Tính năng

| Nhóm | Khả năng |
| --- | --- |
| Danh mục và cửa hàng | Mười một nhóm tài nguyên, điều hướng theo quan hệ và giao diện bảng/thẻ dùng chung |
| Tìm kiếm | Bộ lọc theo quan hệ và khoảng giá trị, gợi ý từ máy chủ, sắp xếp, phân trang và chia sẻ URL đã lọc |
| Truy cập dữ liệu | Tìm chuỗi con trong tên bài hát với SQLite FTS5, chỉ mục quan hệ và ràng buộc duy nhất cho bài hát trong danh sách phát |
| Không gian làm việc | Góc nhìn đã lưu, xuất CSV và giữ ngữ cảnh tìm kiếm khi quay lại từ trang chi tiết |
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
| Dữ liệu và tìm kiếm | Active Record, SQLite, FTS5, Ransack, Pagy |
| Xác thực và phân quyền | Devise, Pundit |
| Giao diện | Hotwire (Turbo và Stimulus), Bootstrap 5, Bootstrap Icons, Choices, Chart.js |
| Công cụ frontend | Importmap, Sprockets, Sass, PostCSS, Node.js 22, Yarn Classic 1.22 |
| Chất lượng mã nguồn | Minitest, Capybara, Selenium, SimpleCov, RuboCop |
| Đóng gói và CI | Docker, GitHub Actions |

Xem [Gemfile.lock](Gemfile.lock), [package.json](package.json) và [yarn.lock](yarn.lock) để biết chi tiết các thư viện.

## Kiến trúc ứng dụng

Ứng dụng tuân theo MVC của Rails. Controller sử dụng Devise và Pundit để xác thực và phân quyền, sử dụng dịch vụ tìm kiếm dùng chung, kiểm tra kế hoạch thao tác hàng loạt hoặc truy vấn báo cáo. Active Record xử lý dữ liệu và giao dịch; các view dùng chung kết hợp Hotwire và Chart.js để hiển thị kết quả.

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
    M --> D["SQLite · chỉ mục quan hệ / FTS5"]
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
| Bài hát | 3,503 |
| Thể loại | 25 |
| Loại phương tiện | 5 |
| Danh sách phát | 18 |
| Bản ghi liên kết danh sách phát – bài hát | 8,715 |
| Khách hàng | 59 |
| Nhân viên | 8 |
| Hóa đơn | 412 |
| Dòng hóa đơn | 2,240 |

Số lượng trên mô tả dữ liệu mẫu đi kèm, không phải cơ sở dữ liệu đang chạy hoặc đã chỉnh sửa. SQLite giúp đơn giản hóa việc cài đặt và phù hợp với ứng dụng minh họa một tiến trình, không hàm ý khả năng mở rộng cho mọi môi trường production. Ứng dụng cũng quản lý bài hát trong danh sách phát, chế độ xem đã lưu và nhật ký thao tác. Xem [ghi nhận nguồn dữ liệu](THIRD_PARTY_NOTICES.vi.md).

## Xác thực và phân quyền

| Khả năng | Quản trị viên | Biên tập viên (mặc định) | Người xem (mặc định) |
| --- | --- | --- | --- |
| Duyệt, tìm kiếm danh mục và cửa hàng; xuất CSV | Có | Có | Có |
| Quản lý góc nhìn đã lưu và hồ sơ cá nhân | Có | Có | Có |
| Tạo và sửa bản ghi; sửa hàng loạt | Có | Có | Không |
| Xóa bản ghi; xóa hàng loạt | Có | Không | Không |
| Xem báo cáo kinh doanh | Có | Không (có thể cấp) | Không (có thể cấp) |
| Xuất CSV báo cáo (cần quyền xem) | Có | Không (có thể cấp riêng) | Không (có thể cấp riêng) |
| Xem thống kê quản trị | Có | Không | Không |
| Quản lý người dùng, vai trò, quyền hạn; xem nhật ký | Có | Không | Không |
| Khôi phục dữ liệu mẫu (khi bật rõ ràng) | Có | Không | Không |

Mỗi người dùng có một vai trò. Quyền Administrator được bảo vệ; Viewer, Editor và các vai trò tùy chỉnh có thể được cấp quyền tạo, sửa, xóa, sửa hàng loạt và xóa hàng loạt theo từng tài nguyên. Mọi vai trò đăng nhập giữ quyền đọc danh mục/cửa hàng, xuất CSV của giao diện quản lý và lưu góc nhìn cá nhân. Viewer mặc định chỉ đọc; thay đổi quyền ghi hoặc quyền báo cáo của vai trò này cũng ảnh hưởng tài khoản tự đăng ký. Ứng dụng định nghĩa 80 mã quyền, gồm 61 quyền có thể cấu hình và 19 quyền cố định. Mục Quản trị cung cấp quản lý người dùng, chỉnh sửa vai trò và bảng quyền có hiệu lực. Có thể cấp riêng quyền xem báo cáo kinh doanh và xuất CSV báo cáo; thống kê quản trị chỉ dành cho quản trị viên. Xem [hướng dẫn báo cáo](docs/REPORTS.vi.md) để hiểu các chỉ số và quy tắc phân quyền. Khóa tài khoản sử dụng chính sách khóa/mở khóa hiện có của Devise. Thao tác quản trị không thể loại bỏ quản trị viên khả dụng cuối cùng; việc khóa do đăng nhập thất bại vẫn có thời hạn. Production tự mở khóa theo thời gian nếu chưa cấu hình `CHINOOK_MAILER_HOST` cùng địa chỉ gửi thư thực tế (`CHINOOK_MAILER_SENDER`) và dịch vụ chuyển thư. Thay đổi vai trò hoặc trạng thái khóa của người dùng làm mất hiệu lực các phiên đăng nhập và cookie ghi nhớ hiện có.

Tự đăng ký tạo tài khoản Viewer (mã vai trò lưu trữ vẫn là `user`); giá trị vai trò gửi lên không thể cấp quyền quản trị. Các tài khoản ở phần Chạy thử là tài khoản mẫu, không phải thông tin đăng nhập production. Không công khai các tài khoản đó trên Internet.

Nhật ký quản trị ghi lại thay đổi bản ghi thành công, thao tác quản trị, đăng nhập, đăng xuất, đăng ký, cập nhật hồ sơ có thay đổi, áp dụng bộ lọc và xuất CSV của danh mục hoặc báo cáo. Nhật ký chỉ lưu tên trường lọc hoặc trường hồ sơ thay đổi, không lưu giá trị gửi lên hay mật khẩu. Trang chi tiết người dùng hiển thị thao tác do tài khoản thực hiện hoặc tác động đến tài khoản đó. Việc xem thông thường không tạo nhật ký. Có thể lọc nhật ký theo người dùng, hành động và khoảng thời gian đến giây.

### Khôi phục dữ liệu mẫu

Đối với môi trường demo cô lập, chủ động đặt `CHINOOK_DEMO_RESET=1` trước khi khởi động Rails. Quản trị viên có thể mở **Quản trị → Khôi phục dữ liệu mẫu** và xác nhận khôi phục toàn bộ mười một tài nguyên Chinook. Thao tác chạy trong một giao dịch: dữ liệu danh mục/cửa hàng đã sửa và tạo mới sẽ được thay thế bằng dữ liệu mẫu đi kèm, trong khi tài khoản, vai trò, quyền hạn, góc nhìn đã lưu và nhật ký cũ được giữ nguyên. Trang khôi phục hiển thị số bản ghi hiện tại theo tài nguyên. Hệ thống ghi thêm sự kiện khôi phục. Tính năng mặc định tắt, kể cả trong production; không bật với database chứa dữ liệu nghiệp vụ thực tế.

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

**Kết quả kiểm thử cục bộ đã ghi nhận** (Ruby 3.4.13, SQLite 3.54.1 liên kết với Ruby, Chromium):

| Hạng mục | Kết quả |
| --- | --- |
| Minitest, gồm kiểm thử trình duyệt | 550 tests, 4.809 assertions |
| Failures / errors / skips | 0 / 0 / 0 |
| Độ bao phủ dòng Ruby trong app/ | 100% (3.511/3.511) |
| Độ bao phủ nhánh | 90,3% (931/1.031) |
| RuboCop | 318 file, 0 vi phạm |

Đây là kết quả trên mã ứng dụng và bộ kiểm thử cục bộ, không phải chứng nhận bảo mật hoặc kết quả CI của mọi commit. Xem [hướng dẫn kiểm thử](docs/TESTING.vi.md).

## Docker và production

Dùng phần Chạy thử để trải nghiệm giao diện khi phát triển mà không cần proxy TLS. Docker dưới đây dành cho đánh giá môi trường production, không phải demo trình duyệt chỉ với một lệnh. Trong môi trường cục bộ cô lập, build và chạy image production với volume lưu trữ SQLite có tên.

```bash
docker build -t rails-chinook .
export SECRET_KEY_BASE="$(openssl rand -hex 64)"
docker run --name rails-chinook --detach \
  --publish 127.0.0.1:3000:3000 \
  --env SECRET_KEY_BASE \
  --mount type=volume,source=chinook-data,target=/rails/storage \
  rails-chinook
```

Khi tạo lại container, lấy `SECRET_KEY_BASE` cố định từ nơi quản lý secret của môi trường triển khai. Giữ và sao lưu volume `chinook-data`. Script khởi động chuẩn bị cơ sở dữ liệu trước khi Puma chạy. Image nhiều giai đoạn chạy bằng người dùng không có quyền root và không chứa các thư viện dành cho phát triển/kiểm thử.

Production chuyển hướng HTTP sang HTTPS. Dùng reverse proxy xử lý TLS, kết nối tới cổng đã bind và chuyển tiếp header `X-Forwarded-Proto: https`. Để kiểm tra trực tiếp container ở máy cục bộ, mô phỏng header của proxy.

```bash
curl --fail --header 'X-Forwarded-Proto: https' http://127.0.0.1:3000/up
```

Container mặc định chạy một tiến trình Puma và dùng adapter bất đồng bộ (`async`) của Action Cable trong tiến trình. Không cần Redis. Triển khai nhiều tiến trình hoặc nhiều máy cần adapter dùng chung và kiểm thử riêng.

Cơ sở dữ liệu production mới mặc định rỗng. Chỉ với demo cục bộ cô lập, thêm `--env CHINOOK_DEMO_SEED=1` vào lệnh `docker run` khi tạo volume demo mới. Không sử dụng tài khoản mẫu công khai trong môi trường có thể truy cập từ Internet. Nếu volume demo cô lập đã tồn tại, nạp dữ liệu mẫu bằng lệnh sau:

```bash
docker exec --env CHINOOK_DEMO_SEED=1 rails-chinook ./bin/rails db:seed
```

Tự đăng ký tạo tài khoản Viewer, mặc định chỉ đọc danh mục và dữ liệu bán hàng. Quyền ghi và quyền báo cáo của Viewer có thể được cấu hình; tự đăng ký không cấp quyền quản trị. Cần cấu hình chính sách đăng ký và quyền truy cập dữ liệu trước khi triển khai công khai. Rà soát cảnh báo bảo mật của thư viện và image nền, sao lưu, TLS và yêu cầu vận hành của môi trường triển khai. Khôi phục mật khẩu cần cấu hình địa chỉ gửi, URL ứng dụng và dịch vụ gửi thư; bản demo chưa cung cấp dịch vụ gửi thư production.

## Giấy phép và nguồn dữ liệu mẫu

Mã nguồn ứng dụng được phát hành theo [giấy phép MIT](LICENSE). Các thành phần của bên thứ ba vẫn tuân theo giấy phép tương ứng.

Dữ liệu mẫu có nguồn từ [Chinook Database](https://github.com/lerocha/chinook-database). Xem [thông báo bản quyền bên thứ ba](THIRD_PARTY_NOTICES.vi.md) để biết giấy phép của dự án nguồn.
