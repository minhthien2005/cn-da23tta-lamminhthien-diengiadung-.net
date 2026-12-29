using System.Globalization;
using System.Security.Cryptography;
using Microsoft.Data.SqlClient;

namespace DienTuGiaDung.Models;

// Lớp truy cập CSDL SQL Server (ADO.NET – Microsoft.Data.SqlClient).
// Chuỗi kết nối lấy từ appsettings.json, mục ConnectionStrings:DienGiaDung.
// Trong một request, mỗi bảng chỉ đọc 1 lần (lưu tạm vào HttpContext.Items); ghi xong thì xóa bộ nhớ tạm.
public static class Db
{
    public static string ChuoiKetNoi { get; set; } = "";
    public static IHttpContextAccessor? Http { get; set; }

    // ===== Bộ nhớ tạm theo request =====
    private const string KhoaCache = "__db_cache";
    private static Dictionary<string, object>? Cache()
    {
        var ctx = Http?.HttpContext;
        if (ctx == null) return null;
        if (ctx.Items[KhoaCache] is not Dictionary<string, object> c) { c = new(); ctx.Items[KhoaCache] = c; }
        return c;
    }
    public static T Nho<T>(string khoa, Func<T> tai) where T : class
    {
        var c = Cache();
        if (c == null) return tai();
        if (c.TryGetValue(khoa, out var v)) return (T)v;
        var kq = tai(); c[khoa] = kq; return kq;
    }
    public static void XoaCache() => Cache()?.Clear();

    // ===== Đọc / ghi =====
    public static SqlConnection MoKetNoi()
    {
        var cn = new SqlConnection(ChuoiKetNoi);
        cn.Open();
        return cn;
    }

    private static SqlCommand Lenh(SqlConnection cn, SqlTransaction? tx, string sql, object?[] thamSo)
    {
        var cmd = new SqlCommand(sql, cn, tx);
        for (int i = 0; i < thamSo.Length; i++) cmd.Parameters.AddWithValue("@p" + i, thamSo[i] ?? DBNull.Value);
        return cmd;
    }

    // Trả về từng dòng dạng (tên cột -> chuỗi). Ngày: yyyy-MM-dd, bit: Có/Không, NULL: "".
    public static List<Dictionary<string, string>> Doc(string sql, params object?[] thamSo)
    {
        using var cn = MoKetNoi();
        using var cmd = Lenh(cn, null, sql, thamSo);
        using var rd = cmd.ExecuteReader();
        var ds = new List<Dictionary<string, string>>();
        while (rd.Read())
        {
            var r = new Dictionary<string, string>();
            for (int i = 0; i < rd.FieldCount; i++) r[rd.GetName(i)] = SangChuoi(rd.IsDBNull(i) ? null : rd.GetValue(i));
            ds.Add(r);
        }
        return ds;
    }

    public static object? GiaTri(string sql, params object?[] thamSo)
    {
        using var cn = MoKetNoi();
        using var cmd = Lenh(cn, null, sql, thamSo);
        var v = cmd.ExecuteScalar();
        return v is DBNull ? null : v;
    }

    public static int Chay(string sql, params object?[] thamSo)
    {
        using var cn = MoKetNoi();
        using var cmd = Lenh(cn, null, sql, thamSo);
        var n = cmd.ExecuteNonQuery();
        XoaCache();
        return n;
    }

    // Chạy nhiều lệnh trong một giao dịch: lỗi ở bất kỳ lệnh nào thì hủy toàn bộ.
    public static T GiaoDich<T>(Func<GiaoDichDb, T> viec)
    {
        using var cn = MoKetNoi();
        using var tx = cn.BeginTransaction();
        try
        {
            var kq = viec(new GiaoDichDb(cn, tx));
            tx.Commit();
            return kq;
        }
        catch { try { tx.Rollback(); } catch { /* giao dịch đã bị trigger hủy */ } throw; }
        finally { XoaCache(); }
    }
    public static void GiaoDich(Action<GiaoDichDb> viec) => GiaoDich<int>(g => { viec(g); return 0; });

    public class GiaoDichDb
    {
        private readonly SqlConnection _cn; private readonly SqlTransaction _tx;
        public GiaoDichDb(SqlConnection cn, SqlTransaction tx) { _cn = cn; _tx = tx; }
        public int Chay(string sql, params object?[] thamSo) { using var c = Lenh(_cn, _tx, sql, thamSo); return c.ExecuteNonQuery(); }
        public object? GiaTri(string sql, params object?[] thamSo) { using var c = Lenh(_cn, _tx, sql, thamSo); var v = c.ExecuteScalar(); return v is DBNull ? null : v; }
    }

    public static string SangChuoi(object? v) => v switch
    {
        null => "",
        DateTime d => d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
        bool b => b ? "Có" : "Không",
        decimal m => m.ToString("0.##", CultureInfo.InvariantCulture),
        IFormattable f => f.ToString(null, CultureInfo.InvariantCulture),
        _ => v.ToString() ?? ""
    };

    // Lỗi SQL dễ hiểu cho người dùng (khóa ngoại, trùng khóa, ràng buộc CHECK, lỗi do trigger).
    public static string LoiDeHieu(SqlException ex) => ex.Number switch
    {
        547 when ex.Message.Contains("REFERENCE") => "dữ liệu đang được bảng khác sử dụng",
        547 when ex.Message.Contains("FOREIGN KEY") => "giá trị đã chọn không hợp lệ (mã tham chiếu không tồn tại hoặc không khớp)",
        547 => "giá trị không hợp lệ (vi phạm ràng buộc CHECK)",
        2628 or 8152 => "nội dung nhập quá dài" + (System.Text.RegularExpressions.Regex.Match(ex.Message, @"column '(\w+)'") is { Success: true } m ? " ở cột " + m.Groups[1].Value : ""),
        2627 or 2601 => "mã hoặc giá trị duy nhất đã tồn tại",
        50000 => ex.Message,
        _ => "lỗi CSDL: " + ex.Message
    };
}

// Băm mật khẩu PBKDF2 (SHA-256, 100.000 vòng). Mật khẩu cũ lưu dạng thô vẫn đăng nhập được
// và sẽ được băm lại ngay lần đăng nhập đầu tiên.
public static class MatKhau
{
    private const string TienTo = "PBKDF2$";
    public static string Bam(string mk)
    {
        var salt = RandomNumberGenerator.GetBytes(16);
        var hash = Rfc2898DeriveBytes.Pbkdf2(mk, salt, 100_000, HashAlgorithmName.SHA256, 32);
        return TienTo + Convert.ToBase64String(salt) + "$" + Convert.ToBase64String(hash);
    }
    public static bool DaBam(string? luu) => luu != null && luu.StartsWith(TienTo);
    public static bool Dung(string mk, string? luu)
    {
        if (string.IsNullOrEmpty(luu)) return false;
        if (!DaBam(luu)) return luu == mk;
        var p = luu.Split('$');
        if (p.Length != 3) return false;
        var salt = Convert.FromBase64String(p[1]);
        var hash = Convert.FromBase64String(p[2]);
        var thu = Rfc2898DeriveBytes.Pbkdf2(mk, salt, 100_000, HashAlgorithmName.SHA256, hash.Length);
        return CryptographicOperations.FixedTimeEquals(thu, hash);
    }
}
