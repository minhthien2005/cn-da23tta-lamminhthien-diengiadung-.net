using DienTuGiaDung.Models;
using Microsoft.AspNetCore.Mvc;

namespace DienTuGiaDung.Controllers;

public class HomeController : Controller
{
    private readonly SanPhamRepository _sanPham;
    public HomeController(SanPhamRepository sanPham) => _sanPham = sanPham;

    public IActionResult Index() => View(_sanPham.TrangChu());

    public IActionResult GioiThieu() => View(KhoDuLieu.DanhMucDayDu());

    [HttpGet]
    public IActionResult ChinhSach(string id)
    {
        if (!ChinhSachCuaHang.DanhSach.TryGetValue(id ?? "", out var c)) return NotFound();
        return View(new ChinhSachVM
        {
            Id = id!, Ten = c.Ten, Doan = c.Doan,
            DanhSach = ChinhSachCuaHang.DanhSach.Select(kv => (kv.Key, kv.Value.Ten)).ToList()
        });
    }

    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Loi(int? ma) => View(ma ?? Response.StatusCode);
}
