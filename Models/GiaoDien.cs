using Microsoft.AspNetCore.Html;

namespace DienTuGiaDung.Models;

// Icon dạng SVG (bộ Lucide, file trong wwwroot/icons). Hiển thị bằng CSS mask nên icon nhận màu chữ (currentColor).
public static class Ico
{
    public static IHtmlContent I(string? ten, string lop = "")
    {
        var t = string.IsNullOrWhiteSpace(ten) || !ten.All(c => char.IsAsciiLetterLower(c) || char.IsAsciiDigit(c) || c == '-') ? "package" : ten;
        return new HtmlString($"<i class=\"ic {lop}\" style=\"--ic:url('/icons/{t}.svg')\" aria-hidden=\"true\"></i>");
    }
}

// Ảnh sản phẩm và ảnh banner.
// - Ảnh sản phẩm: dùng cột HinhAnh (upload ở Admin); nếu trống, tự tìm file wwwroot/images/sanpham/<MaSP>.jpg|.png|.webp
//   => chỉ cần chép ảnh thật đặt tên theo mã sản phẩm (VD: SP001.jpg) là trang web tự hiện ảnh.
// - Banner trang chủ: wwwroot/images/banner/banner-trang-chu.jpg (khuyên dùng 1920x700, chữ nằm ở nửa trái).
public static class AnhWeb
{
    public static string WebRoot { get; set; } = "";
    private static readonly string[] DuoiAnh = { ".jpg", ".jpeg", ".png", ".webp" };

    private static bool Co(string duongDanTuongDoi) =>
        WebRoot != "" && File.Exists(Path.Combine(WebRoot, duongDanTuongDoi.TrimStart('/').Replace('/', Path.DirectorySeparatorChar)));

    public static string? SanPham(SanPhamVM sp)
    {
        if (!string.IsNullOrEmpty(sp.HinhAnh) && Co("images/sanpham/" + sp.HinhAnh)) return "/images/sanpham/" + sp.HinhAnh;
        foreach (var d in DuoiAnh)
            if (Co("images/sanpham/" + sp.MaSP + d)) return "/images/sanpham/" + sp.MaSP + d;
        return null;
    }

    public static string? Banner(string ten = "banner-trang-chu")
    {
        foreach (var d in DuoiAnh)
            if (Co("images/banner/" + ten + d)) return "/images/banner/" + ten + d;
        return null;
    }

    // Màu nền ô ảnh theo danh mục khi sản phẩm chưa có ảnh thật.
    public static string Tone(string danhMuc) => danhMuc switch
    {
        "Nhà bếp" => "tone-bep",
        "Điện lạnh" => "tone-lanh",
        "Giặt ủi & vệ sinh" => "tone-giat",
        "Làm mát & lọc khí" => "tone-mat",
        "Nghe nhìn" => "tone-nghe",
        _ => "tone-khac"
    };
}
