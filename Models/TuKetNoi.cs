using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Data.SqlClient;

namespace DienTuGiaDung.Models;

// Tự tìm SQL Server trên máy và tự tạo CSDL nếu chưa có.
// - Thử lần lượt: Server ghi trong appsettings.json, rồi ".", "localhost", ".\SQLEXPRESS",
//   "(localdb)\MSSQLLocalDB", "<tên máy>", "<tên máy>\SQLEXPRESS".
// - Server nào kết nối được thì dùng server đó.
// - Nếu trên server đó chưa có CSDL DienGiaDung thì tự chạy file CSDL_DienGiaDung.sql để tạo.
public static class TuKetNoi
{
    public static string ChuanBi(string chuoiCauHinh, string thuMucDuAn)
    {
        SqlConnectionStringBuilder goc;
        try { goc = new SqlConnectionStringBuilder(chuoiCauHinh); }
        catch (ArgumentException)
        {
            Console.WriteLine("[CSDL] Chuỗi kết nối trong appsettings.json bị sai cú pháp → dùng chuỗi mặc định.");
            goc = new SqlConnectionStringBuilder("Server=localhost;Database=DienGiaDung;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=True");
        }
        var tenCsdl = string.IsNullOrWhiteSpace(goc.InitialCatalog) ? "DienGiaDung" : goc.InitialCatalog;
        var may = Environment.MachineName;

        var dsServer = new List<string> { goc.DataSource, ".", "localhost", @".\SQLEXPRESS",
                                          @"(localdb)\MSSQLLocalDB", may, may + @"\SQLEXPRESS" };
        dsServer = dsServer.Where(s => !string.IsNullOrWhiteSpace(s))
                           .Distinct(StringComparer.OrdinalIgnoreCase).ToList();

        var loi = new StringBuilder();
        foreach (var server in dsServer)
        {
            var b = new SqlConnectionStringBuilder(goc.ConnectionString)
            {
                DataSource = server, InitialCatalog = "master", ConnectTimeout = 5
            };
            try
            {
                using var cn = new SqlConnection(b.ConnectionString);
                cn.Open();
                Console.WriteLine($"[CSDL] Đã kết nối SQL Server: {server}");

                using (var kt = new SqlCommand("SELECT DB_ID(@ten)", cn))
                {
                    kt.Parameters.AddWithValue("@ten", tenCsdl);
                    if (kt.ExecuteScalar() is DBNull or null)
                    {
                        Console.WriteLine($"[CSDL] Chưa có CSDL {tenCsdl} → tự tạo từ file CSDL_DienGiaDung.sql ...");
                        ChayFileSql(cn, TimFileSql(thuMucDuAn));
                        Console.WriteLine("[CSDL] Đã tạo xong CSDL.");
                    }
                }
                b.InitialCatalog = tenCsdl;
                b.ConnectTimeout = goc.ConnectTimeout;
                NangCapCauTruc(b.ConnectionString);
                return b.ConnectionString;
            }
            catch (Exception ex) when (ex is SqlException or PlatformNotSupportedException or InvalidOperationException or ArgumentException)
            {
                loi.AppendLine($"  - {server}: {ex.Message.Split('\n')[0]}");
            }
        }
        Console.WriteLine("[CSDL] KHÔNG kết nối được SQL Server nào. Đã thử:\n" + loi +
                          "  → Mở SSMS, xem ô 'Server name' lúc đăng nhập, ghi đúng tên đó vào appsettings.json (Server=...).");
        return goc.ConnectionString;   // giữ nguyên để trang web báo lỗi rõ ràng
    }

    // Đưa CSDL về đúng mô hình: bảng GiaoHang không có cột HinhThucGiao (bản cũ từng thêm cột này thì gỡ ra).
    // (Muốn có đủ dữ liệu mẫu mới, ví dụ 3 nhóm Máy lọc nước / Máy rửa chén / Smart tivi, chạy lại CSDL_DienGiaDung.sql.)
    private static void NangCapCauTruc(string chuoiKetNoi)
    {
        using var cn = new SqlConnection(chuoiKetNoi);
        cn.Open();
        using var cmd = new SqlCommand(@"
            IF COL_LENGTH('dbo.GiaoHang', 'HinhThucGiao') IS NOT NULL
            BEGIN
                IF OBJECT_ID('CK_GiaoHang_HinhThucGiao') IS NOT NULL ALTER TABLE GiaoHang DROP CONSTRAINT CK_GiaoHang_HinhThucGiao;
                IF OBJECT_ID('DF_GiaoHang_HinhThucGiao') IS NOT NULL ALTER TABLE GiaoHang DROP CONSTRAINT DF_GiaoHang_HinhThucGiao;
                ALTER TABLE GiaoHang DROP COLUMN HinhThucGiao;
                SELECT 1;
            END
            ELSE SELECT 0;", cn);
        if (Convert.ToInt32(cmd.ExecuteScalar()) == 1)
            Console.WriteLine("[CSDL] Đã gỡ cột GiaoHang.HinhThucGiao (không có trong mô hình).");
        // Cửa hàng chỉ thanh toán COD: đổi dữ liệu cũ "Chuyển khoản" sang COD và chỉ cho phép COD.
        using var cod = new SqlCommand(@"
            UPDATE ThanhToanDonHang SET PhuongThuc = N'COD' WHERE PhuongThuc <> N'COD';
            IF OBJECT_ID('CK_ThanhToan_PhuongThuc') IS NOT NULL
               AND NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_ThanhToan_PhuongThuc' AND definition NOT LIKE N'%Chuyển khoản%')
            BEGIN
                ALTER TABLE ThanhToanDonHang DROP CONSTRAINT CK_ThanhToan_PhuongThuc;
                ALTER TABLE ThanhToanDonHang ADD CONSTRAINT CK_ThanhToan_PhuongThuc CHECK (PhuongThuc = N'COD');
            END", cn);
        if (cod.ExecuteNonQuery() > 0)
            Console.WriteLine("[CSDL] Đã chuyển phương thức thanh toán cũ sang COD.");
        using var kt = new SqlCommand("SELECT COUNT(*) FROM NhomSanPham WHERE TenNhom IN (N'Máy lọc nước', N'Máy rửa chén', N'Smart tivi')", cn);
        if (Convert.ToInt32(kt.ExecuteScalar()) < 3)
            Console.WriteLine("[CSDL] CSDL đang dùng chưa có đủ 3 nhóm Máy lọc nước / Máy rửa chén / Smart tivi → chạy lại CSDL_DienGiaDung.sql trong SSMS để nạp dữ liệu mẫu mới.");
    }

    private static string TimFileSql(string thuMuc)
    {
        foreach (var p in new[] { Path.Combine(thuMuc, "CSDL_DienGiaDung.sql"),
                                  Path.Combine(thuMuc, "..", "CSDL_DienGiaDung.sql") })
            if (File.Exists(p)) return p;
        throw new FileNotFoundException("Không tìm thấy file CSDL_DienGiaDung.sql cạnh dự án.");
    }

    // Chạy file .sql có nhiều khối ngăn cách bởi dòng "GO" (như SSMS).
    private static void ChayFileSql(SqlConnection cn, string duongDan)
    {
        var noiDung = File.ReadAllText(duongDan, Encoding.UTF8);
        foreach (var khoi in Regex.Split(noiDung, @"^\s*GO\s*;?\s*$", RegexOptions.Multiline | RegexOptions.IgnoreCase))
        {
            if (string.IsNullOrWhiteSpace(khoi)) continue;
            using var cmd = new SqlCommand(khoi, cn) { CommandTimeout = 120 };
            cmd.ExecuteNonQuery();
        }
        cn.ChangeDatabase("master");
    }
}
