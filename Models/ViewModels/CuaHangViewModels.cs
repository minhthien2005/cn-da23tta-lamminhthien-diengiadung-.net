using System.ComponentModel.DataAnnotations;

namespace DienTuGiaDung.Models;

// ===== ViewModel cho các trang bán hàng (Controller tạo sẵn, View chỉ hiển thị) =====

public record DanhMucVM(string Ten, string Icon, int SoSanPham);

public class TrangChuVM
{
    public List<SanPhamVM> BanChay { get; set; } = new();
    public List<SanPhamVM> GoiY { get; set; } = new();
    public SanPhamVM? NoiBat { get; set; }
    public string? Banner { get; set; }
    public List<DanhMucVM> DanhMuc { get; set; } = new();
    public string[] ThuongHieu { get; set; } = Array.Empty<string>();
}

// Điều kiện lọc của trang Sản phẩm (nhận từ query string).
public class BoLocSanPham
{
    public string? TuKhoa { get; set; }
    public string? DanhMuc { get; set; }
    public string? ThuongHieu { get; set; }
    public string? Nuoc { get; set; }
    public string? KhoangGia { get; set; }
    public string? SapXep { get; set; }
    public int Trang { get; set; } = 1;
}

public class DanhSachSanPhamVM
{
    public List<SanPhamVM> SanPham { get; set; } = new();
    public PhanTrangVM PhanTrang { get; set; } = new(1, 1, 0);
    public BoLocSanPham Loc { get; set; } = new();
    public string[] DanhMuc { get; set; } = Array.Empty<string>();
    public string[] ThuongHieu { get; set; } = Array.Empty<string>();
    public string[] NuocSanXuat { get; set; } = Array.Empty<string>();
}

public record ThongSoVM(string Ten, string GiaTri, string DonVi);
public record ChinhSachBaoHanhVM(string MaTP, string TenTP, int SoThang, string DieuKien);

public class ChiTietSanPhamVM
{
    public SanPhamVM SanPham { get; set; } = new();
    public List<ThongSoVM> ThongSo { get; set; } = new();
    public List<ChinhSachBaoHanhVM> BaoHanh { get; set; } = new();
    public List<SanPhamVM> LienQuan { get; set; } = new();
}

public class ChinhSachVM
{
    public string Id { get; set; } = "";
    public string Ten { get; set; } = "";
    public string[] Doan { get; set; } = Array.Empty<string>();
    public List<(string Id, string Ten)> DanhSach { get; set; } = new();
}

public class TraCuuBaoHanhVM
{
    public string? Ma { get; set; }
    public BaoHanhVM? KetQua { get; set; }
}

// ===== Đặt hàng =====
public class DatHangVM
{
    [Required(ErrorMessage = "Vui lòng nhập tên người nhận.")]
    [StringLength(100, ErrorMessage = "Tên người nhận tối đa 100 ký tự.")]
    [Display(Name = "Người nhận")]
    public string TenNguoiNhan { get; set; } = "";

    [Required(ErrorMessage = "Vui lòng nhập số điện thoại người nhận.")]
    [RegularExpression(@"^\d{10}$", ErrorMessage = "Số điện thoại phải gồm đúng 10 chữ số.")]
    [Display(Name = "SĐT người nhận")]
    public string SdtNhan { get; set; } = "";

    [Required(ErrorMessage = "Vui lòng nhập địa chỉ nhận hàng.")]
    [StringLength(255, ErrorMessage = "Địa chỉ tối đa 255 ký tự.")]
    [Display(Name = "Địa chỉ nhận hàng")]
    public string DiaChi { get; set; } = "";

    // Chỉ nhận thanh toán khi nhận hàng (lưu ở ThanhToanDonHang.PhuongThuc).
    [Required]
    [RegularExpression("^COD$", ErrorMessage = "Phương thức thanh toán không hợp lệ.")]
    public string PhuongThuc { get; set; } = "COD";

    // Giỏ hàng không gửi từ trình duyệt nữa: DonHangController lấy từ Session (GioHangSession).
}

// ===== Giỏ hàng (lưu trong Session, xem Models/GioHang.cs) =====
public class DongGioHangVM
{
    public SanPhamVM SanPham { get; set; } = new();
    public int SoLuong { get; set; }
    public string? CanhBao { get; set; }       // ngừng bán / hết hàng / vượt tồn kho
    public decimal ThanhTien => SanPham.GiaBan * SoLuong;
}

public class GioHangVM
{
    public List<DongGioHangVM> Dong { get; set; } = new();
    public int TongSoLuong => Dong.Sum(d => d.SoLuong);
    public decimal TongTien => Dong.Sum(d => d.ThanhTien);
    public bool Trong => Dong.Count == 0;
}

public class KhachHangVM
{
    public string MaKH { get; set; } = "";
    public string HoTen { get; set; } = "";
    public string Email { get; set; } = "";
    public string SDT { get; set; } = "";
}

public class DiaChiVM
{
    public string MaDC { get; set; } = "";
    public string TenNguoiNhan { get; set; } = "";
    public string SDTNhan { get; set; } = "";
    public string DiaChi { get; set; } = "";
}

public class ThanhToanVM
{
    public KhachHangVM? KhachHang { get; set; }      // null = tài khoản nhân viên/admin (không đặt hàng)
    public List<DiaChiVM> DiaChi { get; set; } = new();
    public DatHangVM Form { get; set; } = new();
    public GioHangVM GioHang { get; set; } = new();
}

public class DatHangThanhCongVM
{
    public string MaDH { get; set; } = "";
    public string PhuongThuc { get; set; } = "";
    public string HoTen { get; set; } = "";
}
