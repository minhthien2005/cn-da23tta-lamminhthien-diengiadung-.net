namespace DienTuGiaDung.Models;

// Một mục trong đường dẫn (breadcrumb). Url = null nghĩa là trang hiện tại.
public record Crumb(string Text, string? Url = null);

public record PhanTrangVM(int Trang, int TongTrang, int Tong);

public static class PhanTrang
{
    public static List<T> Cat<T>(IEnumerable<T> ds, int trang, int size, out PhanTrangVM pt)
    {
        var list = ds.ToList();
        var tong = Math.Max(1, (int)Math.Ceiling(list.Count / (double)size));
        trang = Math.Clamp(trang, 1, tong);
        pt = new PhanTrangVM(trang, tong, list.Count);
        return list.Skip((trang - 1) * size).Take(size).ToList();
    }
}

// Thông tin cửa hàng dùng ở footer, trang Giới thiệu — sửa ở đây là đổi toàn site.
public static class ThongTinShop
{
    public const string Ten = "Điện Gia Dụng Mạnh";
    public const string DiaChi = "Khóm 5, Phường Trà Vinh, Tỉnh Vĩnh Long";
    public const string Hotline = "0379 015 461";
    public const string HotlineSo = "0379015461";   // dạng liền để dùng cho liên kết gọi điện
    public const string Email = "lamminhthien2005@gmail.com";
    public const string GioLamViec = "8:00 – 21:00, mọi ngày trong tuần";
}
