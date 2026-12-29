using DienTuGiaDung.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DienTuGiaDung.Controllers;

// Giỏ hàng lưu trong Session phía máy chủ (GioHangSession). Phải đăng nhập mới xem / sửa giỏ hàng.
// Nút "Thêm vào giỏ" là form POST: không có JavaScript vẫn chạy (tải lại trang); có JavaScript thì gửi nền
// (header X-Requested-With: fetch) và nhận JSON để cập nhật số trên biểu tượng giỏ hàng.
[Authorize]
public class GioHangController : Controller
{
    private readonly GioHangSession _gio;
    public GioHangController(GioHangSession gio) => _gio = gio;

    private bool LaGuiNen => Request.Headers["X-Requested-With"] == "fetch";

    public IActionResult Index() => View(_gio.TaoVM());

    // Chưa đăng nhập: nhớ sản phẩm vào Session rồi chuyển tới trang Đăng nhập; đăng nhập xong tự thêm (xem SauDangNhap).
    [AllowAnonymous, HttpPost, ValidateAntiForgeryToken]
    public IActionResult Them(string maSP, int soLuong = 1, bool muaNgay = false, string? returnUrl = null)
    {
        var veTrang = !string.IsNullOrEmpty(returnUrl) && Url.IsLocalUrl(returnUrl) ? returnUrl : Url.Action("Index", "SanPham")!;
        if (User.Identity?.IsAuthenticated != true)
        {
            _gio.GhiChoMua(maSP, soLuong, muaNgay);
            var dangNhap = Url.Action("DangNhap", "TaiKhoan", new { lyDo = "muahang", returnUrl = veTrang })!;
            return LaGuiNen ? Json(new { dangNhap }) : Redirect(dangNhap);
        }

        var kq = _gio.Them(maSP, soLuong);
        if (LaGuiNen) return Json(new { ok = kq.ThanhCong, thongBao = kq.ThongBao, soLuong = _gio.TongSoLuong() });
        TempData["Toast"] = kq.ThongBao;
        return kq.ThanhCong && muaNgay ? RedirectToAction("ThanhToan", "DonHang") : LocalRedirect(veTrang);
    }

    // soLuong = số trong ô nhập; thayDoi = -1 / +1 khi bấm nút giảm / tăng.
    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult CapNhat(string maSP, int soLuong, int thayDoi = 0)
    {
        var kq = _gio.CapNhat(maSP, Math.Max(1, soLuong + thayDoi));
        if (!kq.ThanhCong || kq.ThongBao.StartsWith("Kho")) TempData["Toast"] = kq.ThongBao;
        return RedirectToAction(nameof(Index));
    }

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult Xoa(string maSP)
    {
        _gio.Xoa(maSP);
        TempData["Toast"] = "Đã xóa sản phẩm khỏi giỏ hàng.";
        return RedirectToAction(nameof(Index));
    }

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult XoaHet()
    {
        _gio.XoaHet();
        TempData["Toast"] = "Đã xóa toàn bộ giỏ hàng.";
        return RedirectToAction(nameof(Index));
    }

    // Gọi ngay sau khi đăng nhập / đăng ký nếu khách đã bấm mua lúc chưa đăng nhập.
    public IActionResult SauDangNhap(string? returnUrl)
    {
        var ve = !string.IsNullOrEmpty(returnUrl) && Url.IsLocalUrl(returnUrl) ? returnUrl : Url.Action("Index", "Home")!;
        var cho = _gio.LayChoMua();
        if (cho == null) return LocalRedirect(ve);
        var kq = _gio.Them(cho.MaSP, cho.SoLuong);
        TempData["Toast"] = kq.ThongBao;
        return kq.ThanhCong && cho.MuaNgay ? RedirectToAction("ThanhToan", "DonHang") : LocalRedirect(ve);
    }
}
