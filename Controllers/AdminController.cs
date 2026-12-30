using System.Security.Claims;
using DienTuGiaDung.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DienTuGiaDung.Controllers;

// Controller chỉ nhận yêu cầu, kiểm tra dữ liệu (ModelState) rồi gọi tầng Model (Repository); không viết SQL ở đây.
[Authorize(Roles = "Admin,NhanVien")]
public class AdminController : Controller
{
    private readonly SanPhamRepository _sanPham;
    private readonly DonHangRepository _donHang;
    private readonly BaoCaoRepository _baoCao;
    private readonly BangRepository _bang;

    public AdminController(SanPhamRepository sanPham, DonHangRepository donHang, BaoCaoRepository baoCao, BangRepository bang)
    {
        _sanPham = sanPham; _donHang = donHang; _baoCao = baoCao; _bang = bang;
    }

    // Tổng quan có số liệu doanh thu nên chỉ Admin xem; nhân viên vào thẳng trang đơn hàng.
    public IActionResult Index() => User.IsInRole("Admin") ? View(_baoCao.TongQuan(DateTime.Today.Year)) : RedirectToAction(nameof(DonHang));

    [Authorize(Roles = "Admin")]
    public IActionResult BaoCao(int? nam, string kieu = "thang", int? thang = null) => View(_baoCao.BaoCao(nam is >= 2000 and <= 2100 ? nam.Value : DateTime.Today.Year, kieu, thang));

    // ===== Sản phẩm =====
    public IActionResult SanPham(string? tuKhoa, int trang = 1) => View(_sanPham.DanhSachAdmin(tuKhoa, trang));

    public IActionResult SanPhamForm(string? id)
    {
        var vm = _sanPham.TaoForm(id);   // id = null: thêm mới
        return vm == null ? NotFound() : View(vm);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult SanPhamLuu([Bind(Prefix = "SanPham")] SanPhamInput sp, string? maGoc, IFormFile? anh)
    {
        if (maGoc != null) { sp.MaSP = maGoc; ModelState.Remove("SanPham.MaSP"); }
        // Thông số kỹ thuật gửi lên dạng ts_<MaTS>.
        var thongSo = Request.Form.Keys.Where(k => k.StartsWith("ts_")).ToDictionary(k => k[3..], k => Request.Form[k].ToString());

        if (ModelState.IsValid)
        {
            var loi = _sanPham.Luu(sp, maGoc, thongSo, anh);
            if (loi == null)
            {
                TempData["Toast"] = "Đã lưu sản phẩm " + sp.TenSP;
                return RedirectToAction(nameof(SanPham));
            }
            ModelState.AddModelError("", loi);
        }
        // Dữ liệu chưa hợp lệ: hiện lại form kèm thông báo lỗi, giữ nguyên những gì đã nhập.
        var vm = new SanPhamFormVM { MaGoc = maGoc, SanPham = sp, GiaTriThongSo = thongSo };
        sp.HinhAnh = _sanPham.Lay(maGoc)?.HinhAnh;
        _sanPham.NapLuaChon(vm);
        return View(nameof(SanPhamForm), vm);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult SanPhamXoa(string id)
    {
        TempData["Toast"] = _sanPham.Xoa(id);
        return RedirectToAction(nameof(SanPham));
    }

    // ===== Đơn hàng =====
    public IActionResult DonHang(string? trangThai, int trang = 1) => View(_donHang.DanhSachAdmin(trangThai, trang));

    public IActionResult DonHangChiTiet(string id)
    {
        var vm = _donHang.ChiTietAdmin(id);
        return vm == null ? NotFound() : View(vm);
    }

    // Phiếu đơn hàng dạng in (mở ở tab mới, bấm In để in hoặc lưu PDF).
    public IActionResult InPhieu(string id)
    {
        var vm = _donHang.ChiTietAdmin(id);
        return vm == null ? NotFound() : View("PhieuDonHang", vm);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult CapNhatDonHang(string id, string trangThai)
    {
        if (_donHang.Lay(id) == null) return NotFound();
        TempData["Toast"] = _donHang.CapNhatTrangThai(id, trangThai, User.FindFirstValue(ClaimTypes.NameIdentifier));
        return RedirectToAction(nameof(DonHangChiTiet), new { id });
    }

    public IActionResult BaoHanh() => View(_bang.PhieuBaoHanh());

    private string MaToi => User.FindFirstValue(ClaimTypes.NameIdentifier) ?? "";

    // ===== Các bảng còn lại: dùng chung một giao diện danh sách + form =====
    private BangMeta? Lay(string id)
    {
        if (ChiAdmin(id) && !User.IsInRole("Admin")) return null;   // nhân viên, khách hàng, địa chỉ: chỉ Admin xem
        return _bang.Lay(id);
    }

    private static bool ChiAdmin(string id) => id is "nhan-vien" or "khach-hang" or "dia-chi-giao-hang";

    // Bảng chỉ xem trong trang quản trị (kể cả Admin):
    // - khách hàng, địa chỉ: khách tự đăng ký và tự sửa ở Hồ sơ;
    // - thanh toán: tạo lúc đặt hàng, tự chuyển "Đã thanh toán" khi đơn giao thành công (COD).
    public static bool ChiXem(string id, ClaimsPrincipal u) => id is "khach-hang" or "dia-chi-giao-hang" or "thanh-toan";

    private IActionResult KhongDuQuyen(string id)
    {
        TempData["Toast"] = id == "thanh-toan"
            ? "Thanh toán được tạo khi khách đặt hàng và tự chuyển \"Đã thanh toán\" khi đơn giao thành công, không sửa tay."
            : "Thông tin khách hàng chỉ được xem, không thêm / sửa / xóa ở trang quản trị (khách tự cập nhật trong Hồ sơ).";
        return RedirectToAction(nameof(Bang), new { id });
    }

    public IActionResult Bang(string id, string? tuKhoa, int trang = 1)
    {
        var m = Lay(id); if (m == null) return ChiAdmin(id) ? Forbid() : NotFound();
        return View(_bang.DanhSach(m, tuKhoa, trang));
    }

    public IActionResult BangForm(string id, string? ma, string? maDH)
    {
        var m = Lay(id); if (m == null) return ChiAdmin(id) ? Forbid() : NotFound();
        if (ChiXem(id, User)) return KhongDuQuyen(id);
        var vm = _bang.Form(m, ma);
        if (vm == null) return NotFound();
        if (vm.LaSua && BangData.LyDoKhoa(id, vm.GiaTri) is string khoa)
        {
            TempData["Toast"] = "Không sửa được: " + khoa + ".";
            return RedirectToAction(nameof(Bang), new { id });
        }
        // Tạo phiếu giao hàng từ trang chi tiết đơn: điền sẵn mã đơn, nhân viên chỉ cần ghi đơn vị vận chuyển.
        if (id == "giao-hang" && ma == null && !string.IsNullOrEmpty(maDH)) vm.GiaTri["MaDH"] = maDH;
        return View(vm);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult BangLuu(string id, string? maGoc)
    {
        var m = Lay(id); if (m == null) return NotFound();
        if (ChiXem(id, User)) return KhongDuQuyen(id);
        var form = m.Truong.ToDictionary(t => t.Ten, t => Request.Form[t.Ten].ToString());
        if (id == "nhan-vien" && maGoc == MaToi && form.GetValueOrDefault("VaiTro") != "Admin")
        {
            TempData["Toast"] = "Không thể tự bỏ quyền Admin của chính tài khoản đang đăng nhập.";
            return RedirectToAction(nameof(Bang), new { id });
        }
        var loi = _bang.Luu(m, maGoc, form);
        if (loi != null)
        {
            ModelState.AddModelError("", loi);
            var vm = _bang.Form(m, maGoc) ?? _bang.Form(m, null)!;
            vm.GiaTri = form.Where(kv => m.Lay(kv.Key)?.Kieu != "password").ToDictionary(kv => kv.Key, kv => kv.Value);   // giữ lại dữ liệu đã nhập
            return View(nameof(BangForm), vm);
        }
        TempData["Toast"] = "Đã lưu " + m.TenDon;
        // Lưu phiếu giao hàng xong thì quay về chi tiết đơn hàng đó để cập nhật trạng thái tiếp.
        if (id == "giao-hang" && !string.IsNullOrEmpty(form.GetValueOrDefault("MaDH")))
            return RedirectToAction(nameof(DonHangChiTiet), new { id = form["MaDH"] });
        return RedirectToAction(nameof(Bang), new { id });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult BangXoa(string id, string ma)
    {
        var m = Lay(id); if (m == null) return NotFound();
        if (ChiXem(id, User)) return KhongDuQuyen(id);
        if (id == "nhan-vien" && ma == MaToi)
        {
            TempData["Toast"] = "Không thể xóa chính tài khoản đang đăng nhập.";
            return RedirectToAction(nameof(Bang), new { id });
        }
        TempData["Toast"] = _bang.Xoa(m, ma);
        return id == "phieu-bao-hanh" ? RedirectToAction(nameof(BaoHanh)) : RedirectToAction(nameof(Bang), new { id });
    }
}
