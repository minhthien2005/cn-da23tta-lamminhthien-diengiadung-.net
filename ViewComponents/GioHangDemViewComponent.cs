using DienTuGiaDung.Models;
using Microsoft.AspNetCore.Mvc;

namespace DienTuGiaDung.ViewComponents;

// Số sản phẩm trong giỏ hàng (đọc từ Session) hiện trên biểu tượng giỏ hàng ở header của _Layout.
public class GioHangDemViewComponent : ViewComponent
{
    private readonly GioHangSession _gio;
    public GioHangDemViewComponent(GioHangSession gio) => _gio = gio;

    public IViewComponentResult Invoke() => View(_gio.TongSoLuong());
}
