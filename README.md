# Xây dựng website quản lý mặt hàng điện tử gia dụng

Đồ án chuyên ngành – Website "Điện Gia Dụng Mạnh"

- Sinh viên: Lâm Minh Thiện – MSSV 110123047 – Lớp DA23TTA
- Giảng viên hướng dẫn: TS. Nguyễn Trần Diễm Hạnh
- Khoa Công nghệ Thông tin – Trường Kỹ thuật và Công nghệ

## Nội dung đã thực hiện

- Phân hệ bán hàng: xem, tìm kiếm, lọc sản phẩm theo danh mục, thương hiệu, nước sản xuất, giá; giỏ hàng (Session); đặt hàng, theo dõi và hủy đơn; sổ địa chỉ giao hàng; tra cứu bảo hành.
- Phân hệ quản trị: quản lý danh mục, nhóm sản phẩm, thông số theo nhóm, thương hiệu, nước sản xuất, sản phẩm, chính sách bảo hành; xử lý đơn hàng, phiếu giao hàng, thanh toán COD, phiếu bảo hành, sửa chữa; quản lý nhân viên.
- Báo cáo doanh thu theo tuần, tháng, quý và năm (chỉ quản trị viên).
- Phân quyền ba vai trò: Admin, NhanVien, KhachHang; mật khẩu băm PBKDF2.
- Cơ sở dữ liệu SQL Server: bảng, khóa ngoại, ràng buộc CHECK, trigger và dữ liệu mẫu 124 sản phẩm.

## Công nghệ

C#, ASP.NET Core MVC (.NET 8), Microsoft.Data.SqlClient, SQL Server / T-SQL, HTML, CSS, JavaScript.

## Cài đặt và chạy

1. Cài .NET SDK 8.0, SQL Server (Express hoặc Developer), Visual Studio 2022 và SQL Server Management Studio.
2. Mở `CSDL_DienGiaDung.sql` bằng SSMS và chạy (Execute) để tạo cơ sở dữ liệu `DienGiaDung`. Nếu bỏ qua, ứng dụng tự tạo ở lần chạy đầu tiên.
3. Kiểm tra chuỗi kết nối `DienGiaDung` trong `appsettings.json`, đổi `Server` cho đúng tên máy chủ SQL.
4. Mở `DienTuGiaDung.sln` bằng Visual Studio và bấm F5, hoặc chạy:

   ```
   dotnet run --launch-profile http
   ```

   rồi mở http://localhost:5132
5. Tài khoản thử nghiệm được cung cấp riêng (không đưa lên kho mã nguồn).

## Cấu trúc thư mục

```
Controllers/       các controller
Models/            Repository, ViewModel, lớp truy cập dữ liệu, giỏ hàng
ViewComponents/    menu danh mục, số lượng trong giỏ
Views/             Razor View
wwwroot/           css, js, hình ảnh
Program.cs         cấu hình dịch vụ và middleware
CSDL_DienGiaDung.sql  tạo bảng, trigger và dữ liệu mẫu
thesis/doc/        quyển báo cáo đồ án (.docx)
thesis/pdf/        báo cáo, slide thuyết trình và poster dạng PDF
thesis/abs/        slide thuyết trình và poster (.pptx)
```
