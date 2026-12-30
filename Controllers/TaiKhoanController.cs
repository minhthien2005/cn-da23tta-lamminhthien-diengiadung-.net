using System.Security.Claims;
using DienTuGiaDung.Models;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DienTuGiaDung.Controllers;

public class TaiKhoanController : Controller
{
    private readonly TaiKhoanRepository _taiKhoan;
    private readonly DonHangRepository _donHang;
    private readonly GioHangSession _gio;
    public TaiKhoanController(TaiKhoanRepository taiKhoan, DonHangRepository donHang, GioHangSession gio)
    {
        _taiKhoan = taiKhoan; _donHang = donHang; _gio = gio;
    }

    private string MaNguoiDung => User.FindFirstValue(ClaimTypes.NameIdentifier) ?? "";

    // ===== Đăng nhập / đăng ký / đăng xuất =====
    [HttpGet]
    public IActionResult DangNhap(string? returnUrl)
    {
        if (User.Identity?.IsAuthenticated == true) return RedirectToAction("Index", "Home");
        return View(new DangNhapVM { ReturnUrl = returnUrl });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> DangNhap(DangNhapVM model)
    {
        if (!ModelState.IsValid) return View(model);
        var tk = _taiKhoan.DangNhap(model.Email, model.MatKhau);
        if (tk == null)
        {
            ModelState.AddModelError("", "Email hoặc mật khẩu chưa đúng. Kiểm tra lại và thử lần nữa.");
            return View(model);
        }
        await DangNhapAsync(tk);
        // Khách đã bấm "Thêm vào giỏ / Mua ngay" lúc chưa đăng nhập: thêm sản phẩm đó ở request kế tiếp (lúc cookie đăng nhập đã có hiệu lực).
        if (_gio.CoChoMua) return RedirectToAction("SauDangNhap", "GioHang", new { returnUrl = model.ReturnUrl });
        if (!string.IsNullOrEmpty(model.ReturnUrl) && Url.IsLocalUrl(model.ReturnUrl)) return LocalRedirect(model.ReturnUrl);
        return tk.VaiTro == "KhachHang" ? RedirectToAction("Index", "Home") : tk.VaiTro == "Admin" ? RedirectToAction("Index", "Admin") : RedirectToAction("DonHang", "Admin");
    }

    [HttpGet]
    public IActionResult DangKy(string? returnUrl)
    {
        if (User.Identity?.IsAuthenticated == true) return RedirectToAction("Index", "Home");
        return View(new DangKyVM { ReturnUrl = returnUrl });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> DangKy(DangKyVM model)
    {
        if (!ModelState.IsValid) return View(model);
        var loi = _taiKhoan.DangKy(model);
        if (loi != null) { ModelState.AddModelError("", loi); return View(model); }
        var tk = _taiKhoan.DangNhap(model.Email, model.MatKhau)!;
        await DangNhapAsync(tk);
        TempData["Toast"] = "Đăng ký thành công. Chào mừng " + tk.HoTen + "!";
        if (_gio.CoChoMua) return RedirectToAction("SauDangNhap", "GioHang", new { returnUrl = model.ReturnUrl });
        if (!string.IsNullOrEmpty(model.ReturnUrl) && Url.IsLocalUrl(model.ReturnUrl)) return LocalRedirect(model.ReturnUrl);
        return RedirectToAction("Index", "Home");
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> DangXuat()
    {
        await HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
        HttpContext.Session.Clear();   // xóa giỏ hàng và dữ liệu tạm của phiên làm việc
        TempData["Toast"] = "Bạn đã đăng xuất.";
        return RedirectToAction("Index", "Home");
    }

    public IActionResult TuChoi() => View();

    private Task DangNhapAsync(TaiKhoanVM tk)
    {
        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, tk.Ma), new(ClaimTypes.Name, tk.HoTen),
            new(ClaimTypes.Email, tk.Email), new(ClaimTypes.Role, tk.VaiTro)
        };
        var id = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
        return HttpContext.SignInAsync(CookieAuthenticationDefaults.AuthenticationScheme, new ClaimsPrincipal(id),
            new AuthenticationProperties { IsPersistent = true });
    }

    // ===== Khu vực khách hàng =====
    // Đơn hàng và sổ địa chỉ chỉ dành cho tài khoản khách hàng (nhân viên / quản trị không có).
    [Authorize(Roles = "KhachHang")]
    public IActionResult DonHangCuaToi(int trang = 1) => View(_donHang.CuaKhach(MaNguoiDung, trang));

    // Khách chỉ in được phiếu của đơn do chính mình đặt.
    [Authorize(Roles = "KhachHang")]
    public IActionResult InPhieu(string id)
    {
        var vm = _donHang.PhieuCuaKhach(MaNguoiDung, id);
        return vm == null ? NotFound() : View("PhieuDonHang", vm);
    }

    [Authorize(Roles = "KhachHang"), HttpPost, ValidateAntiForgeryToken]
    public IActionResult HuyDon(string maDH)
    {
        TempData["Toast"] = _donHang.HuyCuaKhach(MaNguoiDung, maDH) ?? "Đã hủy đơn " + maDH;
        return RedirectToAction(nameof(DonHangCuaToi));
    }

    [Authorize(Roles = "KhachHang")]
    public IActionResult DiaChi() => View(_taiKhoan.SoDiaChi(MaNguoiDung));

    [Authorize(Roles = "KhachHang"), HttpPost, ValidateAntiForgeryToken]
    public IActionResult DiaChiThem([Bind(Prefix = "Form")] ThemDiaChiVM form)
    {
        if (!ModelState.IsValid) return View(nameof(DiaChi), _taiKhoan.SoDiaChi(MaNguoiDung, form));
        _taiKhoan.ThemDiaChi(MaNguoiDung, form);
        TempData["Toast"] = "Đã lưu địa chỉ giao hàng";
        return RedirectToAction(nameof(DiaChi));
    }

    [Authorize(Roles = "KhachHang"), HttpPost, ValidateAntiForgeryToken]
    public IActionResult DiaChiXoa(string ma)
    {
        TempData["Toast"] = _taiKhoan.XoaDiaChi(MaNguoiDung, ma) ?? "Đã xóa địa chỉ";
        return RedirectToAction(nameof(DiaChi));
    }

    // ===== Hồ sơ, đổi mật khẩu, quên mật khẩu =====
    [Authorize]
    public IActionResult HoSo()
    {
        var vm = _taiKhoan.HoSo(MaNguoiDung);
        return vm == null ? NotFound() : View(vm);
    }

    [Authorize, HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> HoSoLuu([Bind(Prefix = "Form")] HoSoFormVM form)
    {
        if (MaNguoiDung.StartsWith("KH") && string.IsNullOrWhiteSpace(form.Sdt))
            ModelState.AddModelError("Form.Sdt", "Vui lòng nhập số điện thoại.");
        if (!ModelState.IsValid)
        {
            var vm = _taiKhoan.HoSo(MaNguoiDung)!;
            vm.Form = form;
            return View(nameof(HoSo), vm);
        }
        var loi = _taiKhoan.CapNhatHoSo(MaNguoiDung, form);
        if (loi != null) { TempData["Toast"] = loi; return RedirectToAction(nameof(HoSo)); }
        var tk = _taiKhoan.Lay(MaNguoiDung);
        if (tk != null) await DangNhapAsync(tk);   // làm mới tên hiển thị trên header
        TempData["Toast"] = "Đã cập nhật thông tin";
        return RedirectToAction(nameof(HoSo));
    }

    [Authorize, HttpPost, ValidateAntiForgeryToken]
    public IActionResult DoiMatKhau(DoiMatKhauVM model)
    {
        TempData["Toast"] = !ModelState.IsValid
            ? string.Join(" ", ModelState.Values.SelectMany(v => v.Errors).Select(e => e.ErrorMessage))
            : _taiKhoan.DoiMatKhau(MaNguoiDung, model) ?? "Đã đổi mật khẩu";
        return RedirectToAction(nameof(HoSo));
    }

    [HttpGet] public IActionResult QuenMatKhau() => View(new QuenMatKhauVM());

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult QuenMatKhau(QuenMatKhauVM model)
    {
        if (!ModelState.IsValid) return View(model);
        model.DaGui = true;   // bản demo: chưa gửi email thật
        return View(model);
    }
}
