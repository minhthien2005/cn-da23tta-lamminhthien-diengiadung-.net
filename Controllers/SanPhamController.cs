using DienTuGiaDung.Models;
using Microsoft.AspNetCore.Mvc;

namespace DienTuGiaDung.Controllers;

public class SanPhamController : Controller
{
    private readonly SanPhamRepository _sanPham;
    public SanPhamController(SanPhamRepository sanPham) => _sanPham = sanPham;

    // Danh sách + bộ lọc (từ khóa, danh mục, thương hiệu, nước sản xuất, khoảng giá, sắp xếp, trang).
    public IActionResult Index([FromQuery] BoLocSanPham loc) => View(_sanPham.LocCuaHang(loc));

    public IActionResult ChiTiet(string id)
    {
        var vm = _sanPham.ChiTiet(id);
        return vm == null ? NotFound() : View(vm);
    }
}
