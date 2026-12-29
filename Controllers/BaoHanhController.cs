using DienTuGiaDung.Models;
using Microsoft.AspNetCore.Mvc;

namespace DienTuGiaDung.Controllers;

public class BaoHanhController : Controller
{
    private readonly BangRepository _bang;
    public BaoHanhController(BangRepository bang) => _bang = bang;

    // Tra cứu theo mã phiếu bảo hành (MaPBH).
    public IActionResult TraCuu(string? ma) => View(new TraCuuBaoHanhVM { Ma = ma, KetQua = _bang.TraCuuBaoHanh(ma) });
}
