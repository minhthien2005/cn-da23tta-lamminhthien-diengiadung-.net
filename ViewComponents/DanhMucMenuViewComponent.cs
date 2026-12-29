using DienTuGiaDung.Models;
using Microsoft.AspNetCore.Mvc;

namespace DienTuGiaDung.ViewComponents;

// Menu danh mục dùng ở header và footer của _Layout: dữ liệu lấy từ Model, View chỉ hiển thị.
public class DanhMucMenuViewComponent : ViewComponent
{
    // kieu = "menu" (menu thả xuống trên header) | "footer" (danh sách liên kết ở chân trang)
    public IViewComponentResult Invoke(string kieu = "menu") =>
        View(kieu == "footer" ? "Footer" : "Default", KhoDuLieu.DanhMucDayDu());
}
