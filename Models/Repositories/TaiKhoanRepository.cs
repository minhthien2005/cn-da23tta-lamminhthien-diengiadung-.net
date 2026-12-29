namespace DienTuGiaDung.Models;

// Tầng Model: tài khoản, hồ sơ và sổ địa chỉ giao hàng của khách.
public class TaiKhoanRepository
{
    public TaiKhoanVM? DangNhap(string email, string matKhau) => XacThuc.DangNhap(email.Trim(), matKhau);
    public string? DangKy(DangKyVM f) => XacThuc.DangKy(f.HoTen.Trim(), f.Email.Trim(), f.Sdt.Trim(), f.MatKhau);
    public TaiKhoanVM? Lay(string ma) => XacThuc.Lay(ma);
    public string? CapNhatHoSo(string ma, HoSoFormVM f) => XacThuc.CapNhatHoSo(ma, f.HoTen.Trim(), f.Sdt?.Trim());
    public string? DoiMatKhau(string ma, DoiMatKhauVM f) => XacThuc.DoiMatKhau(ma, f.MatKhauCu, f.MatKhauMoi);

    public HoSoVM? HoSo(string ma)
    {
        bool khach = ma.StartsWith("KH");
        var r = BangData.Rows(khach ? "khach-hang" : "nhan-vien").FirstOrDefault(x => x[khach ? "MaKH" : "MaNV"] == ma);
        if (r == null) return null;
        return new HoSoVM
        {
            LaKhachHang = khach, Email = r["Email"],
            Form = new HoSoFormVM { HoTen = r["HoTen"], Sdt = khach ? r.GetValueOrDefault("SDT") : null }
        };
    }

    public SoDiaChiVM SoDiaChi(string maKH, ThemDiaChiVM? form = null) => new()
    {
        DanhSach = BangData.Rows("dia-chi-giao-hang").Where(r => r["MaKH"] == maKH)
            .Select(r => new DiaChiVM { MaDC = r["MaDC"], TenNguoiNhan = r["TenNguoiNhan"], SDTNhan = r["SDTNhan"], DiaChi = r["DiaChi"] }).ToList(),
        Form = form ?? new ThemDiaChiVM()
    };

    public void ThemDiaChi(string maKH, ThemDiaChiVM f) =>
        Db.Chay("INSERT INTO DiaChiGiaoHang (MaKH, TenNguoiNhan, SDTNhan, DiaChi) VALUES (@p0, @p1, @p2, @p3)",
            maKH, f.TenNguoiNhan.Trim(), f.SdtNhan.Trim(), f.DiaChi.Trim());

    // Địa chỉ đã dùng cho đơn hàng thì giữ lại (đơn hàng tham chiếu MaDC). Trả về null nếu xóa được.
    public string? XoaDiaChi(string maKH, string maDC)
    {
        if (!BangData.Rows("dia-chi-giao-hang").Any(r => r["MaDC"] == maDC && r["MaKH"] == maKH)) return "Không tìm thấy địa chỉ này trong sổ địa chỉ của bạn.";
        var don = KhoDuLieu.DonHang.FirstOrDefault(d => d.MaDC == maDC);
        if (don != null) return "Địa chỉ này đã dùng cho đơn hàng " + don.MaDH + " nên không xóa được.";
        Db.Chay("DELETE FROM DiaChiGiaoHang WHERE MaDC = @p0 AND MaKH = @p1", int.Parse(maDC), maKH);
        return null;
    }
}
