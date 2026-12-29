using System.Security.Claims;
using System.Text.Json;

namespace DienTuGiaDung.Models;

// Một dòng giỏ hàng lưu trong Session: chỉ giữ mã và số lượng; tên, giá, tồn kho luôn đọc lại từ CSDL
// nên giá trong giỏ không bao giờ lệch với giá bán hiện tại.
public record DongGioHang(string MaSP, int SoLuong);

// Sản phẩm khách bấm mua khi chưa đăng nhập: lưu tạm trong Session, đăng nhập xong tự thêm vào giỏ.
public record ChoMuaHang(string MaSP, int SoLuong, bool MuaNgay);

public record KetQuaGioHang(bool ThanhCong, string ThongBao);

// Tầng Model: giỏ hàng lưu trong Session phía máy chủ (ASP.NET Core Session, cookie .DGDM.Session).
// - Mỗi trình duyệt có một Session riêng (định danh bằng cookie), nên nhiều người dùng cùng lúc không ảnh hưởng nhau.
// - Giỏ hàng gắn với tài khoản đang đăng nhập (khóa GioHang.Chu): đổi tài khoản trên cùng trình duyệt thì giỏ cũ không còn hiện.
// - Đăng xuất xóa toàn bộ Session (xem TaiKhoanController.DangXuat).
public class GioHangSession
{
    private const string KhoaGio = "GioHang", KhoaChu = "GioHang.Chu", KhoaChoMua = "GioHang.ChoMua";

    private readonly IHttpContextAccessor _http;
    public GioHangSession(IHttpContextAccessor http) => _http = http;

    private HttpContext Ctx => _http.HttpContext ?? throw new InvalidOperationException("Không có HttpContext.");
    private ISession S => Ctx.Session;
    private string MaNguoiDung => Ctx.User.FindFirstValue(ClaimTypes.NameIdentifier) ?? "";
    private bool LaKhachHang => Ctx.User.IsInRole("KhachHang");

    // ===== Đọc / ghi Session =====
    public List<DongGioHang> Lay()
    {
        if (MaNguoiDung == "" || S.GetString(KhoaChu) != MaNguoiDung) return new();
        var json = S.GetString(KhoaGio);
        if (string.IsNullOrEmpty(json)) return new();
        try { return JsonSerializer.Deserialize<List<DongGioHang>>(json) ?? new(); }
        catch (JsonException) { return new(); }
    }

    private void Luu(List<DongGioHang> gio)
    {
        S.SetString(KhoaGio, JsonSerializer.Serialize(gio));
        S.SetString(KhoaChu, MaNguoiDung);
    }

    public int TongSoLuong() => Lay().Sum(d => d.SoLuong);

    // ===== Thao tác giỏ hàng =====
    public KetQuaGioHang Them(string? maSP, int soLuong)
    {
        if (!LaKhachHang) return new(false, "Tài khoản nhân viên / quản trị không dùng để mua hàng.");
        var sp = KhoDuLieu.SanPham.FirstOrDefault(x => x.MaSP == maSP);
        if (sp == null || sp.TrangThai == "Ngừng bán") return new(false, "Sản phẩm này hiện không còn kinh doanh.");
        if (sp.SoLuongTon <= 0) return new(false, $"“{sp.TenSP}” đã hết hàng.");

        var gio = Lay();
        var cu = gio.FirstOrDefault(d => d.MaSP == sp.MaSP);
        var daCo = cu?.SoLuong ?? 0;
        var moi = Math.Min(daCo + Math.Max(1, soLuong), sp.SoLuongTon);   // không vượt quá tồn kho
        if (moi == daCo) return new(false, $"Giỏ hàng đã có {daCo} “{sp.TenSP}”, bằng số lượng còn trong kho.");

        if (cu != null) gio[gio.IndexOf(cu)] = cu with { SoLuong = moi };
        else gio.Add(new DongGioHang(sp.MaSP, moi));
        Luu(gio);
        return moi < daCo + Math.Max(1, soLuong)
            ? new(true, $"Kho chỉ còn {sp.SoLuongTon} “{sp.TenSP}”, giỏ hàng đã được đặt đúng số lượng đó.")
            : new(true, $"Đã thêm “{sp.TenSP}” vào giỏ hàng.");
    }

    public KetQuaGioHang CapNhat(string? maSP, int soLuong)
    {
        var gio = Lay();
        var cu = gio.FirstOrDefault(d => d.MaSP == maSP);
        if (cu == null) return new(false, "Sản phẩm không có trong giỏ hàng.");
        if (soLuong <= 0) { gio.Remove(cu); Luu(gio); return new(true, "Đã xóa sản phẩm khỏi giỏ hàng."); }

        var ton = KhoDuLieu.SanPham.FirstOrDefault(x => x.MaSP == maSP)?.SoLuongTon ?? 0;
        var moi = Math.Min(soLuong, Math.Max(ton, 1));
        gio[gio.IndexOf(cu)] = cu with { SoLuong = moi };
        Luu(gio);
        return moi < soLuong ? new(true, $"Kho chỉ còn {ton} sản phẩm.") : new(true, "Đã cập nhật giỏ hàng.");
    }

    public void Xoa(string? maSP)
    {
        var gio = Lay();
        gio.RemoveAll(d => d.MaSP == maSP);
        Luu(gio);
    }

    public void XoaHet() => S.Remove(KhoaGio);

    // ===== Mua khi chưa đăng nhập =====
    public void GhiChoMua(string? maSP, int soLuong, bool muaNgay)
    {
        if (string.IsNullOrEmpty(maSP)) return;
        S.SetString(KhoaChoMua, JsonSerializer.Serialize(new ChoMuaHang(maSP, Math.Max(1, soLuong), muaNgay)));
    }

    public bool CoChoMua => !string.IsNullOrEmpty(S.GetString(KhoaChoMua));

    // Lấy ra và xóa luôn (chỉ xử lý một lần).
    public ChoMuaHang? LayChoMua()
    {
        var json = S.GetString(KhoaChoMua);
        S.Remove(KhoaChoMua);
        if (string.IsNullOrEmpty(json)) return null;
        try { return JsonSerializer.Deserialize<ChoMuaHang>(json); }
        catch (JsonException) { return null; }
    }

    // ===== Dữ liệu cho trang Giỏ hàng / Đặt hàng =====
    public GioHangVM TaoVM()
    {
        var sp = KhoDuLieu.SanPham.ToDictionary(x => x.MaSP);
        var vm = new GioHangVM();
        foreach (var d in Lay())
        {
            if (!sp.TryGetValue(d.MaSP, out var s)) continue;   // sản phẩm đã bị xóa khỏi CSDL
            string? canhBao = s.TrangThai == "Ngừng bán" ? "Sản phẩm đã ngừng bán, sẽ không được đặt."
                            : s.SoLuongTon <= 0 ? "Sản phẩm đã hết hàng, sẽ không được đặt."
                            : d.SoLuong > s.SoLuongTon ? $"Kho chỉ còn {s.SoLuongTon}, đơn hàng sẽ lấy đúng số lượng này."
                            : null;
            vm.Dong.Add(new DongGioHangVM { SanPham = s, SoLuong = d.SoLuong, CanhBao = canhBao });
        }
        return vm;
    }
}
