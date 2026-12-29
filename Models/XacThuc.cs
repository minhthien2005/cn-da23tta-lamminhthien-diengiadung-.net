namespace DienTuGiaDung.Models;

public record TaiKhoanVM(string Ma, string HoTen, string Email, string VaiTro);

// Đăng nhập / đăng ký trên bảng NhanVien và KhachHang của CSDL.
// Mật khẩu mới lưu dạng băm PBKDF2 (xem MatKhau trong CSDL.cs); mật khẩu cũ dạng thô được băm lại khi đăng nhập.
public static class XacThuc
{
    public static TaiKhoanVM? DangNhap(string email, string matKhau)
    {
        var nv = Db.Doc("SELECT MaNV, HoTen, Email, MatKhau, VaiTro FROM NhanVien WHERE Email = @p0", email).FirstOrDefault();
        if (nv != null && MatKhau.Dung(matKhau, nv["MatKhau"]))
        {
            if (!MatKhau.DaBam(nv["MatKhau"])) Db.Chay("UPDATE NhanVien SET MatKhau = @p0 WHERE MaNV = @p1", MatKhau.Bam(matKhau), nv["MaNV"]);
            return new(nv["MaNV"], nv["HoTen"], nv["Email"], nv["VaiTro"]);
        }

        var kh = Db.Doc("SELECT MaKH, HoTen, Email, MatKhau FROM KhachHang WHERE Email = @p0", email).FirstOrDefault();
        if (kh == null || !MatKhau.Dung(matKhau, kh["MatKhau"])) return null;
        if (!MatKhau.DaBam(kh["MatKhau"])) Db.Chay("UPDATE KhachHang SET MatKhau = @p0 WHERE MaKH = @p1", MatKhau.Bam(matKhau), kh["MaKH"]);
        return new(kh["MaKH"], kh["HoTen"], kh["Email"], "KhachHang");
    }

    public static string? DangKy(string hoTen, string email, string sdt, string matKhau)
    {
        var tonTai = (int)Db.GiaTri("SELECT (SELECT COUNT(*) FROM KhachHang WHERE Email = @p0) + (SELECT COUNT(*) FROM NhanVien WHERE Email = @p0)", email)!;
        if (tonTai > 0) return "Email này đã được đăng ký.";
        if (sdt != "" && (sdt.Length != 10 || !sdt.All(char.IsDigit))) return "Số điện thoại phải gồm đúng 10 chữ số.";

        // Mã khách hàng kế tiếp: KH01, KH02, ... (lấy số lớn nhất hiện có + 1)
        var so = Convert.ToInt32(Db.GiaTri("SELECT ISNULL(MAX(TRY_CAST(SUBSTRING(MaKH, 3, 10) AS INT)), 0) + 1 FROM KhachHang WHERE MaKH LIKE 'KH%'"));
        var ma = "KH" + so.ToString("00");
        Db.Chay("INSERT INTO KhachHang (MaKH, HoTen, Email, SDT, MatKhau) VALUES (@p0, @p1, @p2, @p3, @p4)",
            ma, hoTen, email, sdt == "" ? null : sdt, MatKhau.Bam(matKhau));
        return null;
    }

    public static TaiKhoanVM? Lay(string ma)
    {
        if (ma.StartsWith("KH"))
        {
            var k = Db.Doc("SELECT HoTen, Email FROM KhachHang WHERE MaKH = @p0", ma).FirstOrDefault();
            return k == null ? null : new(ma, k["HoTen"], k["Email"], "KhachHang");
        }
        var n = Db.Doc("SELECT HoTen, Email, VaiTro FROM NhanVien WHERE MaNV = @p0", ma).FirstOrDefault();
        return n == null ? null : new(ma, n["HoTen"], n["Email"], n["VaiTro"]);
    }

    public static string? CapNhatHoSo(string ma, string hoTen, string? sdt)
    {
        if (ma.StartsWith("KH"))
        {
            if (!string.IsNullOrEmpty(sdt) && (sdt.Length != 10 || !sdt.All(char.IsDigit))) return "Số điện thoại phải gồm đúng 10 chữ số.";
            var n = sdt == null
                ? Db.Chay("UPDATE KhachHang SET HoTen = @p0 WHERE MaKH = @p1", hoTen, ma)
                : Db.Chay("UPDATE KhachHang SET HoTen = @p0, SDT = @p1 WHERE MaKH = @p2", hoTen, sdt == "" ? null : sdt, ma);
            return n == 0 ? "Không tìm thấy tài khoản." : null;
        }
        if (hoTen == "") return "Vui lòng nhập họ tên.";
        return Db.Chay("UPDATE NhanVien SET HoTen = @p0 WHERE MaNV = @p1", hoTen, ma) == 0 ? "Không tìm thấy tài khoản." : null;
    }

    public static string? DoiMatKhau(string ma, string cu, string moi)
    {
        bool khach = ma.StartsWith("KH");
        var bang = khach ? "KhachHang" : "NhanVien";
        var cot = khach ? "MaKH" : "MaNV";
        var luu = Db.GiaTri($"SELECT MatKhau FROM {bang} WHERE {cot} = @p0", ma) as string;
        if (!MatKhau.Dung(cu, luu)) return "Mật khẩu hiện tại chưa đúng.";
        Db.Chay($"UPDATE {bang} SET MatKhau = @p0 WHERE {cot} = @p1", MatKhau.Bam(moi), ma);
        return null;
    }
}
