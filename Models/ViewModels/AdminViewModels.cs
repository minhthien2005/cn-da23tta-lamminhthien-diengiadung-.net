using System.ComponentModel.DataAnnotations;

namespace DienTuGiaDung.Models;

// ===== ViewModel cho khu vực quản trị =====

public class TongQuanVM
{
    public int Nam { get; set; }
    public decimal[] DoanhThuQuy { get; set; } = new decimal[4];
    public decimal TongNam => DoanhThuQuy.Sum();
    public int DonChoXuLy { get; set; }
    public int DangSuaChua { get; set; }
    public List<SanPhamVM> SapHetHang { get; set; } = new();
    public List<DonHangVM> DonGanDay { get; set; } = new();
}

// Một dòng "sản phẩm đã bán" trong báo cáo.
public record DongBanVM(string MaSP, string TenSP, string ThuongHieu, string Icon, int SoLuong, decimal DoanhThu);

public class KyBaoCaoVM
{
    public List<DonHangVM> DonHang { get; set; } = new();
    public List<DongBanVM> SanPham { get; set; } = new();
}

public class BaoCaoVM
{
    public int Nam { get; set; }
    public int Thang { get; set; }                            // tháng đang xem khi báo cáo theo tuần
    public string Kieu { get; set; } = "thang";              // tuan | thang | quy
    public string PhamVi { get; set; } = "";                 // "năm 2026" hoặc "tháng 12/2026"
    public int[] CacNam { get; set; } = Array.Empty<int>();   // các năm có doanh thu (để chọn)
    public string[] Nhan { get; set; } = Array.Empty<string>();      // nhãn ngắn dưới cột
    public string[] NhanDai { get; set; } = Array.Empty<string>();   // nhãn đầy đủ khi bấm vào cột
    public decimal[] GiaTri { get; set; } = Array.Empty<decimal>();
    public decimal Tong { get; set; }
    public int SoDonDaGiao { get; set; }
    public List<KyBaoCaoVM> Ky { get; set; } = new();
    public List<(string Ten, decimal DoanhThu)> TheoThuongHieu { get; set; } = new();
    public List<DongBanVM> BanChay { get; set; } = new();
}

public class DanhSachAdminVM<T>
{
    public List<T> Items { get; set; } = new();
    public PhanTrangVM PhanTrang { get; set; } = new(1, 1, 0);
    public string? TuKhoa { get; set; }
    public string? TrangThai { get; set; }
}

// Dữ liệu nhập của form sản phẩm (kiểm tra bằng DataAnnotations + ModelState).
public class SanPhamInput
{
    [Required(ErrorMessage = "Vui lòng nhập mã sản phẩm.")]
    [RegularExpression(@"^[A-Za-z0-9]{1,10}$", ErrorMessage = "Mã sản phẩm chỉ gồm chữ và số, tối đa 10 ký tự.")]
    [Display(Name = "Mã sản phẩm")]
    public string MaSP { get; set; } = "";

    [Required(ErrorMessage = "Vui lòng nhập tên sản phẩm.")]
    [StringLength(200, ErrorMessage = "Tên sản phẩm tối đa 200 ký tự.")]
    [Display(Name = "Tên sản phẩm")]
    public string TenSP { get; set; } = "";

    public string? DanhMuc { get; set; }

    [Required(ErrorMessage = "Vui lòng chọn nhóm sản phẩm.")]
    [Display(Name = "Nhóm sản phẩm")]
    public string NhomSanPham { get; set; } = "";

    [Required(ErrorMessage = "Vui lòng chọn thương hiệu.")]
    [Display(Name = "Thương hiệu")]
    public string ThuongHieu { get; set; } = "";

    [Required(ErrorMessage = "Vui lòng chọn nước sản xuất.")]
    [Display(Name = "Nước sản xuất")]
    public string NuocSanXuat { get; set; } = "";

    [Range(0, 1_000_000_000, ErrorMessage = "Giá bán phải từ 0 đến 1 tỷ đồng.")]
    [Display(Name = "Giá bán")]
    public decimal GiaBan { get; set; }

    [Range(0, 100_000, ErrorMessage = "Số lượng tồn phải từ 0 đến 100.000.")]
    [Display(Name = "Số lượng tồn")]
    public int SoLuongTon { get; set; }

    [Range(1, 120, ErrorMessage = "Thời gian bảo hành phải từ 1 đến 120 tháng.")]
    [Display(Name = "Bảo hành toàn bộ máy")]
    public int BaoHanhToanMay { get; set; } = 12;

    [RegularExpression("^(Đang bán|Ngừng bán)$", ErrorMessage = "Trạng thái không hợp lệ.")]
    public string TrangThai { get; set; } = "Đang bán";

    [StringLength(255, ErrorMessage = "Mô tả tối đa 255 ký tự.")]
    public string? MoTa { get; set; }

    public string? HinhAnh { get; set; }   // tên file ảnh hiện tại (chỉ hiển thị)
}

public record NhomLuaChonVM(string MaNhom, string TenNhom, string TenDM);
public record OThongSoVM(string MaTS, string Ten, string DonVi, bool BatBuoc, bool LaSo);
public record BoThongSoVM(string MaNhom, string TenNhom, List<OThongSoVM> ThongSo);

public class SanPhamFormVM
{
    public string? MaGoc { get; set; }              // null = thêm mới
    public bool LaSua => MaGoc != null;
    public SanPhamInput SanPham { get; set; } = new();
    public Dictionary<string, string> GiaTriThongSo { get; set; } = new();
    public string[] DanhMuc { get; set; } = Array.Empty<string>();
    public List<NhomLuaChonVM> Nhom { get; set; } = new();
    public string[] ThuongHieu { get; set; } = Array.Empty<string>();
    public string[] NuocSanXuat { get; set; } = Array.Empty<string>();
    public List<BoThongSoVM> BoThongSo { get; set; } = new();
}

public class DonHangChiTietVM
{
    public DonHangVM DonHang { get; set; } = new();
    public string KhachHang { get; set; } = "";
    public string LienHeKhach { get; set; } = "";
    public string? NhanVienXuLy { get; set; }
    public string? VanChuyen { get; set; }
    public string[] TrangThaiTiep { get; set; } = Array.Empty<string>();   // trạng thái được phép chuyển tới
}

// Danh sách của một bảng dùng giao diện chung. Nhãn khóa ngoại ("mã - tên") được tính sẵn ở Controller.
public class BangVM
{
    public BangMeta Meta { get; set; } = new();
    public List<Dictionary<string, string>> Hang { get; set; } = new();
    public PhanTrangVM PhanTrang { get; set; } = new(1, 1, 0);
    public string? TuKhoa { get; set; }
    public Dictionary<string, Dictionary<string, string>> NhanKhoaNgoai { get; set; } = new();

    public string HienKhoaNgoai(TruongMeta t, string? v) =>
        string.IsNullOrEmpty(v) ? "—" : NhanKhoaNgoai.TryGetValue(t.Ten, out var d) && d.TryGetValue(v, out var l) ? l : v;
}

public class BangFormVM
{
    public BangMeta Meta { get; set; } = new();
    public string? MaGoc { get; set; }                       // null = thêm mới
    public bool LaSua => MaGoc != null;
    public Dictionary<string, string> GiaTri { get; set; } = new();   // giá trị hiện có / vừa nhập
    public Dictionary<string, List<(string v, string l)>> LuaChon { get; set; } = new();

    public List<(string v, string l)> LuaChonCua(TruongMeta t) => LuaChon.GetValueOrDefault(t.Ten) ?? new();
    public string HienKhoaNgoai(TruongMeta t, string? v) =>
        string.IsNullOrEmpty(v) ? "—" : LuaChonCua(t).FirstOrDefault(x => x.v == v).l ?? v;
}
