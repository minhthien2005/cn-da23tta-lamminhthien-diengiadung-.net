using System.Security.Claims;
using DienTuGiaDung.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DienTuGiaDung.Controllers;

[Authorize]   // phải đăng nhập mới đặt hàng (đơn hàng thuộc về một KhachHang)
public class DonHangController : Controller
{
    private readonly DonHangRepository _donHang;
    private readonly GioHangSession _gio;
    public DonHangController(DonHangRepository donHang, GioHangSession gio) { _donHang = donHang; _gio = gio; }

    private string MaNguoiDung => User.FindFirstValue(ClaimTypes.NameIdentifier) ?? "";

    public IActionResult ThanhToan() => View(_donHang.TaoThanhToan(MaNguoiDung, _gio.TaoVM()));

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult DatHang([Bind(Prefix = "Form")] DatHangVM form)
    {
        // Tên và SĐT người nhận lấy từ tài khoản đăng nhập (xem DonHangRepository.DatHang), không kiểm tra giá trị gửi lên.
        foreach (var k in new[] { "TenNguoiNhan", "SdtNhan", "Form.TenNguoiNhan", "Form.SdtNhan" }) ModelState.Remove(k);
        if (!ModelState.IsValid) return View(nameof(ThanhToan), _donHang.TaoThanhToan(MaNguoiDung, _gio.TaoVM(), form));

        // Giỏ hàng lấy từ Session phía máy chủ, không tin dữ liệu giỏ hàng gửi từ trình duyệt.
        var kq = _donHang.DatHang(MaNguoiDung, form, _gio.Lay());
        if (kq.MaDH != null)
        {
            _gio.XoaHet();
            return RedirectToAction(nameof(ThanhCong), new { maDH = kq.MaDH });
        }
        TempData["Toast"] = kq.Loi;
        return kq.VeGioHang ? RedirectToAction("Index", "GioHang") : RedirectToAction(nameof(ThanhToan));
    }

    // Đọc lại đơn từ CSDL (chỉ đơn của chính khách này).
    public IActionResult ThanhCong(string maDH)
    {
        var dh = _donHang.Lay(maDH);
        if (dh == null || dh.MaKH != MaNguoiDung) return NotFound();
        return View(new DatHangThanhCongVM
        {
            MaDH = dh.MaDH, PhuongThuc = dh.PhuongThuc, HoTen = User.Identity?.Name ?? ""
        });
    }
}
