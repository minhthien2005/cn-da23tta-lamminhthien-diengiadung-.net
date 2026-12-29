using System.Globalization;

namespace DienTuGiaDung.Models;

// ====== ViewModel bám theo CDM (dữ liệu đọc từ CSDL, xem KhoDuLieu bên dưới) ======
public class SanPhamVM
{
    public string MaSP { get; set; } = "";
    public string TenSP { get; set; } = "";
    public string MoTa { get; set; } = "";
    public string HinhAnh { get; set; } = "";         // ERD: SanPham.HinhAnh (tên file trong wwwroot/images/sanpham)
    public string Icon { get; set; } = "package";      // tên icon (wwwroot/icons/*.svg), chỉ để hiển thị khi chưa có ảnh (không lưu CSDL)
    public decimal GiaBan { get; set; }
    public int SoLuongTon { get; set; }
    public string TrangThai { get; set; } = "Đang bán";
    public string ThuongHieu { get; set; } = "";
    public string NuocSanXuat { get; set; } = "";
    public string NhomSanPham { get; set; } = "";
    public string DanhMuc { get; set; } = "";
    public string? AnhUrl { get; set; }                // đường dẫn ảnh đã kiểm tra tồn tại (null = chưa có ảnh, hiện icon)
    public int BaoHanhThang { get; set; }              // số tháng bảo hành toàn bộ máy (ChinhSachBaoHanh, thành phần TP01)
    // Thông số kỹ thuật: bảng ThongSo + NhomThongSo + GiaTriThongSo (xem KhoDuLieu.ThongSoCua).
    // Thời hạn bảo hành: bảng ChinhSachBaoHanh theo từng thành phần (xem KhoDuLieu.ChinhSachCua).
}

public class ChiTietDonHangVM
{
    public string MaSP { get; set; } = "";
    public string TenSP { get; set; } = "";
    public string Icon { get; set; } = "package";
    public int SoLuong { get; set; }
    public decimal DonGia { get; set; }
    public decimal ThanhTien => SoLuong * DonGia;
}

public class DonHangVM
{
    public string MaDH { get; set; } = "";
    public string MaKH { get; set; } = "";
    public string KhachHang { get; set; } = "";
    public string MaNV { get; set; } = "";             // nhân viên xử lý (rỗng = chưa xử lý)
    public DateTime NgayDat { get; set; }
    public string TrangThai { get; set; } = "Chờ xử lý";   // Chờ xử lý / Đang giao / Đã giao / Đã hủy
    public string MaDC { get; set; } = "";             // ERD: DonHang tham chiếu DiaChiGiaoHang
    public decimal TongTien { get; set; }              // ERD: DonHang.TongTien, lưu lúc đặt hàng
    public List<ChiTietDonHangVM> Items { get; set; } = new();

    // Người nhận, SĐT, địa chỉ lấy từ DiaChiGiaoHang qua MaDC (đơn hàng không chép lại địa chỉ).
    private Dictionary<string, string>? DC => BangData.Rows("dia-chi-giao-hang").FirstOrDefault(r => r["MaDC"] == MaDC);
    public string NguoiNhan => DC?.GetValueOrDefault("TenNguoiNhan") ?? "";
    public string SdtNhan => DC?.GetValueOrDefault("SDTNhan") ?? "";
    public string DiaChiGiao => DC?.GetValueOrDefault("DiaChi") ?? "";

    // Phương thức và trạng thái thanh toán lấy từ bảng ThanhToanDonHang (bản ghi mới nhất của đơn).
    private Dictionary<string, string>? TT => BangData.Rows("thanh-toan").LastOrDefault(r => r["MaDH"] == MaDH);
    public string PhuongThuc => TT?.GetValueOrDefault("PhuongThuc") ?? "COD";
    public string TrangThaiThanhToan => TT?.GetValueOrDefault("TrangThai") ?? "Chưa thanh toán";

    // Thông tin vận chuyển lấy từ bảng GiaoHang (null = chưa tạo phiếu giao hàng).
    private Dictionary<string, string>? GH => BangData.Rows("giao-hang").FirstOrDefault(r => r["MaDH"] == MaDH);
    public string? VanChuyen => GH == null ? null : GH.GetValueOrDefault("DonViVanChuyen") + " · " + GH.GetValueOrDefault("TrangThai");

    // Ngày ghi nhận doanh thu = ngày khách thanh toán (ThanhToanDonHang.NgayThanhToan); dự phòng: ngày giao (GiaoHang.NgayGiao), rồi ngày đặt.
    public DateTime NgayGhiNhan
    {
        get
        {
            // COD: khách trả tiền lúc nhận hàng, nên ngày thanh toán chính là ngày giao thành công.
            if (TT != null && TT.GetValueOrDefault("TrangThai") == "Đã thanh toán"
                && DateTime.TryParse(TT.GetValueOrDefault("NgayThanhToan"), CultureInfo.InvariantCulture, DateTimeStyles.None, out var tt)) return tt;
            var gh = BangData.Rows("giao-hang").FirstOrDefault(r => r["MaDH"] == MaDH && r.GetValueOrDefault("TrangThai") == "Đã giao");
            return gh != null && DateTime.TryParse(gh.GetValueOrDefault("NgayGiao"), CultureInfo.InvariantCulture, DateTimeStyles.None, out var n) ? n : NgayDat;
        }
    }
}

// Chi tiết bảo hành (ERD: ChiTietBaoHanh) — mỗi thành phần của sản phẩm có ngày hết hạn riêng.
public class ChiTietBaoHanhVM
{
    public string MaCTBH { get; set; } = "";
    public string MaTP { get; set; } = "";
    public string TenTP { get; set; } = "";
    public DateTime NgayKT { get; set; }
    public bool ConHan => NgayKT.Date >= DateTime.Today;
}

// Phiếu bảo hành (ERD: PhieuBaoHanh gồm MaPBH, MaSP, MaDH, NgayBD) + các dòng ChiTietBaoHanh.
// Thông tin sửa chữa lấy từ bảng SuaChua (gắn với ChiTietBaoHanh).
public class BaoHanhVM
{
    public string MaPBH { get; set; } = "";
    public string MaSP { get; set; } = "";
    public string MaDH { get; set; } = "";
    public string TenSP { get; set; } = "";
    public string KhachHang { get; set; } = "";
    public DateTime NgayBD { get; set; }
    public List<ChiTietBaoHanhVM> ChiTiet { get; set; } = new();
    public string? MoTaLoi { get; set; }                       // từ SuaChua gần nhất
    public string TrangThaiSuaChua { get; set; } = "Không có yêu cầu";
    public decimal? ChiPhiSuaChua { get; set; }                // từ SuaChua gần nhất
    public string? ThanhPhanSua { get; set; }                  // thành phần của lần sửa gần nhất
    public int SoLanSua { get; set; }
    public DateTime NgayKT => ChiTiet.Count > 0 ? ChiTiet.Max(c => c.NgayKT) : NgayBD;   // hạn xa nhất
    public bool ConHan => ChiTiet.Any(c => c.ConHan);
}

public static class Dinhdang
{
    private static readonly CultureInfo Vi = new("vi-VN");
    public static string VND(this decimal d) => d.ToString("N0", Vi) + " ₫";
    public static string Tr(this decimal d) => (d / 1_000_000m).ToString("N0", Vi);

    public static string HienThi(this TruongMeta t, string? v)
    {
        if (string.IsNullOrEmpty(v)) return "—";
        if (t.Kieu == "number" && decimal.TryParse(v, NumberStyles.Any, CultureInfo.InvariantCulture, out var d))
            return t.Ten == "ChiPhi" && d == 0 ? "Miễn phí" : t.Ten is "SoTien" or "ChiPhi" ? d.VND() : d.ToString("N0", Vi);
        if (t.Kieu == "date" && DateTime.TryParse(v, CultureInfo.InvariantCulture, DateTimeStyles.None, out var dt))
            return dt.ToString("dd/MM/yyyy");
        return v;
    }

    public static string LopChip(string? tt) => tt switch
    {
        "Đã giao" or "Đã thanh toán" or "Đã sửa xong" or "Đã trả khách" or "Đang bán" or "Admin" or "Còn hạn" => "ok",
        "Đã hủy" or "Giao thất bại" or "Hết hàng" or "Ngừng bán" or "Hết hạn" => "bad",
        "Chưa thanh toán" or "NhanVien" => "mute",
        _ => "warn"
    };
}

// ====== Kho dữ liệu: mọi danh sách đều đọc từ CSDL SQL Server (xem Models/CSDL.cs) ======
public static class KhoDuLieu
{
    private static readonly Dictionary<string, string> IconDM = new()
    {
        ["Nhà bếp"] = "cooking-pot", ["Điện lạnh"] = "refrigerator", ["Giặt ủi & vệ sinh"] = "washing-machine", ["Làm mát & lọc khí"] = "fan",
        ["Nghe nhìn"] = "tv"
    };
    // Icon hiển thị theo nhóm sản phẩm khi sản phẩm chưa có ảnh (chỉ là giao diện, không lưu CSDL).
    private static readonly Dictionary<string, string> IconNhom = new()
    {
        ["Nồi cơm điện"] = "cooking-pot", ["Bếp từ"] = "flame", ["Nồi chiên không dầu"] = "chef-hat", ["Máy xay sinh tố"] = "blender",
        ["Tủ lạnh"] = "refrigerator", ["Tủ đông"] = "thermometer-snowflake", ["Máy giặt"] = "washing-machine", ["Bàn ủi"] = "shirt",
        ["Máy hút bụi"] = "brush-cleaning", ["Quạt"] = "fan", ["Máy lọc không khí"] = "wind", ["Máy lạnh"] = "air-vent", ["Điều hòa"] = "air-vent",
        ["Máy lọc nước"] = "droplets", ["Máy rửa chén"] = "utensils", ["Smart tivi"] = "tv"
    };

    // Các danh sách bên dưới đọc từ bảng tương ứng nên thêm/sửa ở Admin sẽ thấy ngay ở trang bán hàng.
    public static Dictionary<string, string> DanhMuc =>
        BangData.Rows("danh-muc").Select(r => r["TenDM"]).Distinct().ToDictionary(n => n, n => IconDM.GetValueOrDefault(n, "package"));
    public static string[] ThuongHieu => BangData.Ten("thuong-hieu", "TenTH");
    public static string[] NuocSanXuat => BangData.Ten("nuoc-san-xuat", "TenNSX");
    public static string[] NhomSanPham => BangData.Ten("nhom-san-pham", "TenNhom");

    // SanPham + tên nhóm, danh mục, thương hiệu, nước sản xuất (JOIN theo khóa ngoại).
    public static List<SanPhamVM> SanPham => Db.Nho("vm:sanpham", () => Db.Doc(@"
        SELECT sp.MaSP, sp.TenSP, sp.MoTa, sp.HinhAnh, sp.GiaBan, sp.SoLuongTon, sp.TrangThai,
               n.TenNhom, dm.TenDM, th.TenTH, nsx.TenNSX,
               ISNULL((SELECT cs.SoThang FROM ChinhSachBaoHanh cs WHERE cs.MaSP = sp.MaSP AND cs.MaTP = 'TP01'), 0) AS BaoHanhThang
        FROM SanPham sp
        JOIN NhomSanPham n  ON n.MaNhom  = sp.MaNhom
        JOIN DanhMuc dm     ON dm.MaDM   = n.MaDM
        JOIN ThuongHieu th  ON th.MaTH   = sp.MaTH
        JOIN NuocSanXuat nsx ON nsx.MaNSX = sp.MaNSX
        ORDER BY sp.MaSP").Select(r => new SanPhamVM
    {
        MaSP = r["MaSP"], TenSP = r["TenSP"], MoTa = r["MoTa"], HinhAnh = r["HinhAnh"],
        GiaBan = decimal.Parse(r["GiaBan"], CultureInfo.InvariantCulture), SoLuongTon = int.Parse(r["SoLuongTon"]),
        TrangThai = r["TrangThai"], NhomSanPham = r["TenNhom"], DanhMuc = r["TenDM"], ThuongHieu = r["TenTH"], NuocSanXuat = r["TenNSX"],
        Icon = IconNhom.GetValueOrDefault(r["TenNhom"], IconDM.GetValueOrDefault(r["TenDM"], "package")),
        BaoHanhThang = int.Parse(r["BaoHanhThang"])
    }).Select(x => { x.AnhUrl = AnhWeb.SanPham(x); return x; }).ToList());

    // DonHang + tên khách hàng + các dòng ChiTietDonHang.
    public static List<DonHangVM> DonHang => Db.Nho("vm:donhang", () =>
    {
        var sp = SanPham.ToDictionary(x => x.MaSP);
        var ct = Db.Doc("SELECT MaDH, MaSP, SoLuong, DonGia FROM ChiTietDonHang")
            .GroupBy(r => r["MaDH"]).ToDictionary(g => g.Key, g => g.Select(r => new ChiTietDonHangVM
            {
                MaSP = r["MaSP"], TenSP = sp.TryGetValue(r["MaSP"], out var s) ? s.TenSP : r["MaSP"], Icon = s?.Icon ?? "package",
                SoLuong = int.Parse(r["SoLuong"]), DonGia = decimal.Parse(r["DonGia"], CultureInfo.InvariantCulture)
            }).ToList());
        return Db.Doc(@"
            SELECT dh.MaDH, dh.MaKH, kh.HoTen, dh.MaNV, dh.MaDC, CONVERT(VARCHAR(19), dh.NgayDat, 126) AS NgayDat, dh.TongTien, dh.TrangThai
            FROM DonHang dh JOIN KhachHang kh ON kh.MaKH = dh.MaKH").Select(r => new DonHangVM
        {
            MaDH = r["MaDH"], MaKH = r["MaKH"], KhachHang = r["HoTen"], MaNV = r["MaNV"], MaDC = r["MaDC"],
            NgayDat = DateTime.Parse(r["NgayDat"], CultureInfo.InvariantCulture), TongTien = decimal.Parse(r["TongTien"], CultureInfo.InvariantCulture),
            TrangThai = r["TrangThai"], Items = ct.GetValueOrDefault(r["MaDH"]) ?? new()
        }).ToList();
    });

    // Phiếu bảo hành lấy từ bảng phieu-bao-hanh, các dòng chi tiết từ chi-tiet-bao-hanh,
    // tình trạng và chi phí sửa chữa từ sua-chua (SuaChua gắn với ChiTietBaoHanh).
    public static List<BaoHanhVM> BaoHanh => BangData.Rows("phieu-bao-hanh").Select(r =>
    {
        var sp = SanPham.FirstOrDefault(x => x.MaSP == r.GetValueOrDefault("MaSP"));
        var dh = DonHang.FirstOrDefault(x => x.MaDH == r.GetValueOrDefault("MaDH"));
        DateTime.TryParse(r.GetValueOrDefault("NgayBD"), CultureInfo.InvariantCulture, DateTimeStyles.None, out var bd);
        var ct = BangData.Rows("chi-tiet-bao-hanh").Where(x => x.GetValueOrDefault("MaPBH") == r["MaPBH"]).Select(x =>
        {
            DateTime.TryParse(x.GetValueOrDefault("NgayKT"), CultureInfo.InvariantCulture, DateTimeStyles.None, out var kt);
            var maTP = x.GetValueOrDefault("MaTP", "");
            return new ChiTietBaoHanhVM { MaCTBH = x["MaCTBH"], MaTP = maTP, TenTP = TenThanhPhan(maTP), NgayKT = kt };
        }).ToList();
        var maCT = ct.Select(k => k.MaCTBH).ToHashSet();
        var ds = BangData.Rows("sua-chua").Where(x => maCT.Contains(x.GetValueOrDefault("MaCTBH", "")))
                         .OrderByDescending(x => x.GetValueOrDefault("NgayNhan", "")).ToList();
        var sc = ds.FirstOrDefault();
        decimal? cp = null;
        if (sc != null && decimal.TryParse(sc.GetValueOrDefault("ChiPhi"), NumberStyles.Any, CultureInfo.InvariantCulture, out var c)) cp = c;
        return new BaoHanhVM
        {
            MaPBH = r["MaPBH"], MaSP = r.GetValueOrDefault("MaSP", ""), MaDH = r.GetValueOrDefault("MaDH", ""),
            TenSP = sp?.TenSP ?? "—", KhachHang = dh?.KhachHang ?? "—", NgayBD = bd, ChiTiet = ct,
            MoTaLoi = sc?.GetValueOrDefault("MoTaLoi"), TrangThaiSuaChua = sc?.GetValueOrDefault("TrangThai") ?? "Không có yêu cầu",
            ChiPhiSuaChua = cp, SoLanSua = ds.Count,
            ThanhPhanSua = sc == null ? null : ct.FirstOrDefault(x => x.MaCTBH == sc.GetValueOrDefault("MaCTBH"))?.TenTP
        };
    }).ToList();

    public static string TenThanhPhan(string maTP) =>
        BangData.Rows("thanh-phan").FirstOrDefault(x => x["MaTP"] == maTP)?.GetValueOrDefault("TenTP") ?? maTP;

    // Thông số kỹ thuật của sản phẩm theo thứ tự khai báo trong nhóm (NhomThongSo.ThuTu).
    public static List<(string Ten, string GiaTri, string DonVi)> ThongSoCua(SanPhamVM sp)
    {
        var maNhom = MaNhomCua(sp.NhomSanPham);
        var thuTu = BangData.Rows("nhom-thong-so").Where(x => x["MaNhom"] == maNhom)
            .ToDictionary(x => x["MaTS"], x => int.TryParse(x.GetValueOrDefault("ThuTu"), out var n) ? n : 99);
        return BangData.Rows("gia-tri-thong-so").Where(x => x["MaSP"] == sp.MaSP && x.GetValueOrDefault("GiaTri", "") != "")
            .Select(x => (ts: BangData.Rows("thong-so").FirstOrDefault(t => t["MaTS"] == x["MaTS"]), x))
            .Where(p => p.ts != null)
            .OrderBy(p => thuTu.GetValueOrDefault(p.x["MaTS"], 99))
            .Select(p => (p.ts!["TenTS"], p.x["GiaTri"], p.ts.GetValueOrDefault("DonVi", "")))
            .ToList();
    }

    // Chính sách bảo hành của sản phẩm: (thành phần, số tháng, điều kiện).
    public static List<(string MaTP, string TenTP, int SoThang, string DieuKien)> ChinhSachCua(string maSP) =>
        BangData.Rows("chinh-sach-bao-hanh").Where(x => x["MaSP"] == maSP)
            .Select(x => (x["MaTP"], TenThanhPhan(x["MaTP"]), int.TryParse(x.GetValueOrDefault("SoThang"), out var n) ? n : 0, x.GetValueOrDefault("DieuKien", "")))
            .OrderBy(x => x.Item1).ToList();

    public static string MaNhomCua(string tenNhom) =>
        BangData.Rows("nhom-san-pham").FirstOrDefault(x => x["TenNhom"] == tenNhom)?.GetValueOrDefault("MaNhom") ?? "";

    // Sản phẩm bán chạy (theo số lượng trong các đơn đã giao) — dùng cho trang chủ.
    public static List<SanPhamVM> BanChay(int n) => SanPham.Where(x => x.TrangThai != "Ngừng bán")
        .OrderByDescending(x => DonHang.Where(d => d.TrangThai == "Đã giao").SelectMany(d => d.Items).Where(i => i.MaSP == x.MaSP).Sum(i => i.SoLuong))
        .Take(n).ToList();

    // Doanh thu theo tháng (₫) = tổng tiền các đơn "Đã giao" trong tháng đó.
    public static Dictionary<int, decimal[]> DoanhThuThang => DonHang.Where(d => d.TrangThai == "Đã giao")
        .GroupBy(d => d.NgayGhiNhan.Year)
        .ToDictionary(g => g.Key, g =>
        {
            var m = new decimal[12];
            foreach (var d in g) m[d.NgayGhiNhan.Month - 1] += d.TongTien;
            return m;
        });

    public static decimal[] DoanhThuQuy(int nam)
    {
        var m = DoanhThuThang.GetValueOrDefault(nam, new decimal[12]);
        return Enumerable.Range(0, 4).Select(q => m.Skip(q * 3).Take(3).Sum()).ToArray();
    }

    public static int DemTheoDanhMuc(string dm) => SanPham.Count(x => x.DanhMuc == dm);

    // Danh mục kèm icon và số sản phẩm — dùng cho menu, trang chủ, trang giới thiệu.
    public static List<DanhMucVM> DanhMucDayDu() =>
        DanhMuc.Select(kv => new DanhMucVM(kv.Key, kv.Value, DemTheoDanhMuc(kv.Key))).ToList();
}
