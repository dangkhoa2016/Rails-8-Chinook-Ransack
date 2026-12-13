# Báo cáo & Thống kê

> 🌐 Language / Ngôn ngữ: [English](REPORTS.md) | **Tiếng Việt**

[Danh mục tài liệu](README.vi.md)

Phân hệ báo cáo phân tích dữ liệu Chinook hiện tại mà không sửa dữ liệu nghiệp vụ. Quản trị viên có thể cấp riêng quyền xem báo cáo kinh doanh và xuất CSV thông qua trình chỉnh sửa vai trò hiện có. Thống kê quản trị chỉ dành cho quản trị viên.

| Trang | Nội dung |
| --- | --- |
| Tổng quan kinh doanh | Doanh thu hóa đơn, doanh thu chi tiết, đối soát, số khách hàng và số lượng bán, xu hướng doanh thu, quốc gia và thể loại |
| Phân tích doanh thu | Số hóa đơn theo thời gian, địa điểm thanh toán, doanh thu chi tiết theo nghệ sĩ, album và thể loại |
| Phân tích khách hàng | Chi tiêu, tần suất mua hàng, phân bố địa lý và lần mua đầu tiên |
| Phân tích âm nhạc | Cơ cấu danh mục, doanh số bài hát/nghệ sĩ/album/thể loại, bài hát chưa bán, giá, thời lượng và danh sách phát |
| Hiệu quả nhân viên | Doanh thu từ khách hàng hiện được phân công, cơ cấu quản lý và chức danh |
| Thống kê quản trị | Trạng thái tài khoản, quyền có hiệu lực, đăng ký, phân bố vai trò và nhật ký thao tác |

## Bộ lọc và định nghĩa

- Chọn toàn bộ thời gian, năm gần nhất có hóa đơn hoặc hoạt động đã ghi nhận, hoặc khoảng ngày tùy chọn tính cả hai ngày biên. Nhóm theo ngày, tháng, quý hoặc năm. Khoảng ngày sử dụng múi giờ của ứng dụng (mặc định UTC).
- Quốc gia thanh toán lọc số liệu dựa trên hóa đơn; báo cáo âm nhạc có thêm bộ lọc thể loại. Thống kê hiện trạng danh mục, khách hàng, phân công và tài khoản được phân biệt với số liệu giao dịch và hoạt động. Khách không mua trong phạm vi chọn vẫn có thể mua ngoài phạm vi đó.
- Doanh thu hóa đơn là tổng giá trị hóa đơn đã lưu. Doanh thu chi tiết là tổng đơn giá nhân số lượng. Báo cáo hiển thị chênh lệch mà không sửa dữ liệu kế toán. Định dạng đô la theo quy ước của ứng dụng mẫu; không quy đổi tiền tệ.
- Lần mua đầu tiên dựa trên hóa đơn sớm nhất của khách hàng. Doanh thu theo nhân viên dựa trên phân công khách hàng hiện tại, không phải sự kiện bán hàng lịch sử của nhân viên. Không suy diễn lợi nhuận, lượt nghe hoặc thời gian nghe nhạc.
- Mỗi báo cáo có các thẻ chỉ số thích ứng màn hình và từng tab biểu đồ riêng. Biểu đồ hiển thị tối đa 10 nhóm phân loại hoặc 120 kỳ thời gian gần nhất; biểu đồ doughnut có hơn 10 nhóm sẽ chuyển thành biểu đồ cột. Bảng phân trang 20 dòng trong bộ nhớ sau khi truy vấn báo cáo đã tính kết quả. Liên kết ở thẻ chỉ số và dòng bảng mở bảng chi tiết đã lọc trong tab trình duyệt mới; có liên kết đến bản ghi nguồn khi phù hợp. Turbo Frame phân trang độc lập từng bảng mà không dựng lại biểu đồ hay đặt lại các tab khác. CSV chứa đầy đủ nhóm và chỉ số trong phạm vi đã lọc, không phụ thuộc phân trang.

## Phân quyền và triển khai

[Policy báo cáo](../app/policies/report_policy.rb) kiểm tra quyền báo cáo và quyền đọc tài nguyên nguồn cần thiết. Xuất CSV cần thêm quyền xuất báo cáo. Người dùng không phải quản trị viên chỉ có quyền báo cáo kinh doanh khi được cấp. Migration bổ sung mã quyền vào các bản cài đặt hiện có, không tự cấp thêm quyền cho vai trò thường.

[Bộ lọc và truy vấn](../app/queries/reports) sử dụng danh sách cách nhóm cho phép, giá trị lọc được ràng buộc và phép tổng hợp Active Record. Chart.js được cài theo Yarn lockfile và build cục bộ cùng tài nguyên frontend hiện tại. Stimulus khởi tạo biểu đồ khi tab được hiển thị (chỉ trì hoãn hiển thị trên trình duyệt, không trì hoãn truy vấn cơ sở dữ liệu) và quản lý vòng đời biểu đồ qua điều hướng Turbo và đổi giao diện sáng/tối. Không cần bảng dữ liệu, dịch vụ cache hoặc tác vụ định kỳ mới.

Thao tác áp dụng bộ lọc hợp lệ và xuất CSV được ghi nhật ký với tên trường lọc, không ghi giá trị bộ lọc. Đăng nhập, đăng xuất, đăng ký và cập nhật hồ sơ thành công cũng được tính vào thống kê quản trị. Biểu đồ, chi tiết và CSV đăng ký đếm các sự kiện tự đăng ký đã ghi nhận theo ngày sự kiện, không tính tài khoản do quản trị viên tạo hoặc tài khoản demo; không tính các lượt đăng ký trước đây chưa được ghi nhật ký. Nhật ký hồ sơ chỉ lưu tên trường thay đổi; thay đổi mật khẩu được ghi bằng tên trường password. Xem trang, chuyển tab và phân trang Turbo Frame không tạo sự kiện báo cáo. Tab hoạt động trống giải thích phạm vi thời gian và có liên kết đến nhật ký. Ô văn bản có thể bị hiểu là công thức bảng tính được xử lý an toàn. Bộ lọc không hợp lệ không trả dữ liệu báo cáo.
