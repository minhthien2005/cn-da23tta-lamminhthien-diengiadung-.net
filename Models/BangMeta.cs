using System.Globalization;

namespace DienTuGiaDung.Models;

// Mô tả một bảng của CDM để Admin dùng chung 1 giao diện danh sách + form cho nhiều bảng.
public class TruongMeta
{
    public string Ten { get; init; } = "";
    public string Nhan { get; init; } = "";
    public string Kieu { get; init; } = "text";      // text | number | date | textarea | select | password | email | tel
    public bool BatBuoc { get; init; } = true;
    public string[]? LuaChon { get; init; }          // danh sách cố định cho select
    public string? NguonBang { get; init; }          // select lấy từ bảng khác (khóa ngoại)
    public bool TuSinh { get; init; }                // khóa Serial: hệ thống tự tăng
    public string? Goi { get; init; }                // dòng gợi ý hiển thị dưới ô nhập
    public string? CoDinh { get; init; }             // giá trị cố định: hiện chỉ đọc, luôn lưu đúng giá trị này
}

public class BangMeta
{
    public string Slug { get; init; } = "";
    public string Ten { get; init; } = "";
    public string TenDon { get; init; } = "";
    public string Khoa { get; init; } = "";          // khóa chính; khóa ghép viết "MaA,MaB"
    public string[] Cot { get; init; } = Array.Empty<string>();
    public TruongMeta[] Truong { get; init; } = Array.Empty<TruongMeta>();
    public string BangSql { get; init; } = "";      // tên bảng trong SQL Server
    // Các dòng của bảng, đọc từ CSDL (mỗi request đọc 1 lần). Chỉ để đọc: thêm/sửa/xóa dùng BangData.Them/CapNhat/Xoa.
    public List<Dictionary<string, string>> Hang =>
        Db.Nho("bang:" + Slug, () => Db.Doc($"SELECT * FROM {BangSql} ORDER BY {Khoa}"));
    public TruongMeta? Lay(string ten) => Truong.FirstOrDefault(t => t.Ten == ten);
    public string[] CotKhoa => Khoa.Split(',');
    public bool LaKhoa(string ten) => CotKhoa.Contains(ten);
    // Giá trị khóa của một dòng (khóa ghép nối bằng dấu |) — dùng cho đường dẫn Sửa/Xóa.
    public string KhoaCua(Dictionary<string, string> r) => string.Join("|", CotKhoa.Select(k => r.GetValueOrDefault(k, "")));
}

public static class BangData
{
    private static TruongMeta T(string ten, string nhan, string kieu = "text", bool bb = true,
        string[]? lc = null, string? nguon = null, bool tuSinh = false, string? goi = null, string? coDinh = null) =>
        new() { Ten = ten, Nhan = nhan, Kieu = kieu, BatBuoc = bb, LuaChon = lc, NguonBang = nguon, TuSinh = tuSinh, Goi = goi, CoDinh = coDinh };

    private static BangMeta B(string slug, string bangSql, string ten, string tenDon, string khoa, string[] cot, TruongMeta[] truong) =>
        new() { Slug = slug, BangSql = bangSql, Ten = ten, TenDon = tenDon, Khoa = khoa, Cot = cot, Truong = truong };

    public static readonly Dictionary<string, BangMeta> Bang = new List<BangMeta>
    {
        B("danh-muc", "DanhMuc", "Danh mục", "danh mục", "MaDM", new[] { "MaDM", "TenDM", "MoTa" },
            new[] { T("MaDM", "Mã danh mục"), T("TenDM", "Tên danh mục"), T("MoTa", "Mô tả", "textarea", false) }),

        B("nhom-san-pham", "NhomSanPham", "Nhóm sản phẩm", "nhóm sản phẩm", "MaNhom", new[] { "MaNhom", "TenNhom", "MaDM", "MoTa" },
            new[] { T("MaNhom", "Mã nhóm"), T("TenNhom", "Tên nhóm"), T("MaDM", "Danh mục", "select", true, null, "danh-muc"), T("MoTa", "Mô tả", "textarea", false) }),

        B("thuong-hieu", "ThuongHieu", "Thương hiệu", "thương hiệu", "MaTH", new[] { "MaTH", "TenTH", "MoTa" },
            new[] { T("MaTH", "Mã thương hiệu"), T("TenTH", "Tên thương hiệu"), T("MoTa", "Mô tả", "textarea", false) }),

        B("nuoc-san-xuat", "NuocSanXuat", "Nước sản xuất", "nước sản xuất", "MaNSX", new[] { "MaNSX", "TenNSX" },
            new[] { T("MaNSX", "Mã nước sản xuất"), T("TenNSX", "Tên nước sản xuất") }),

        // ===== Thông số kỹ thuật theo nhóm (ERD: ThongSo, NhomThongSo, GiaTriThongSo) =====
        B("thong-so", "ThongSo", "Thông số kỹ thuật", "thông số", "MaTS", new[] { "MaTS", "TenTS", "DonVi", "KieuDuLieu" },
            new[] { T("MaTS", "Mã thông số"), T("TenTS", "Tên thông số"), T("DonVi", "Đơn vị", "text", false, goi: "Ví dụ: lít, W, kg. Để trống nếu giá trị đã ghi kèm đơn vị."),
                    T("KieuDuLieu", "Kiểu dữ liệu", "select", false, new[] { "Chuỗi", "Số" }) }),

        B("nhom-thong-so", "NhomThongSo", "Thông số theo nhóm", "thông số của nhóm", "MaNhom,MaTS", new[] { "MaNhom", "MaTS", "BatBuoc", "ThuTu" },
            new[] { T("MaNhom", "Nhóm sản phẩm", "select", true, null, "nhom-san-pham"), T("MaTS", "Thông số", "select", true, null, "thong-so"),
                    T("BatBuoc", "Bắt buộc nhập", "select", true, new[] { "Có", "Không" }), T("ThuTu", "Thứ tự hiển thị", "number", false) }),

        B("gia-tri-thong-so", "GiaTriThongSo", "Giá trị thông số", "giá trị thông số", "MaSP,MaTS", new[] { "MaSP", "MaTS", "GiaTri" },
            new[] { T("MaSP", "Sản phẩm", "select", true, null, "san-pham"), T("MaTS", "Thông số", "select", true, null, "thong-so"), T("GiaTri", "Giá trị") }),

        B("khach-hang", "KhachHang", "Khách hàng", "khách hàng", "MaKH", new[] { "MaKH", "HoTen", "Email", "SDT" },
            new[] { T("MaKH", "Mã khách hàng"), T("HoTen", "Họ tên"), T("Email", "Email", "email"), T("SDT", "Số điện thoại", "tel"), T("MatKhau", "Mật khẩu", "password") }),

        B("dia-chi-giao-hang", "DiaChiGiaoHang", "Địa chỉ giao hàng", "địa chỉ giao hàng", "MaDC", new[] { "MaDC", "TenNguoiNhan", "SDTNhan", "DiaChi", "MaKH" },
            new[] { T("MaDC", "Mã địa chỉ", "text", false, null, null, true), T("TenNguoiNhan", "Tên người nhận"), T("SDTNhan", "SĐT người nhận", "tel"), T("DiaChi", "Địa chỉ"), T("MaKH", "Khách hàng", "select", true, null, "khach-hang") }),

        B("nhan-vien", "NhanVien", "Nhân viên", "nhân viên", "MaNV", new[] { "MaNV", "HoTen", "Email", "VaiTro" },
            new[] { T("MaNV", "Mã nhân viên"), T("HoTen", "Họ tên"), T("Email", "Email", "email"), T("MatKhau", "Mật khẩu", "password"), T("VaiTro", "Vai trò", "select", true, new[] { "Admin", "NhanVien" }) }),

        B("thanh-toan", "ThanhToanDonHang", "Thanh toán đơn hàng", "thanh toán", "MaTT", new[] { "MaTT", "MaDH", "SoTien", "NgayThanhToan", "PhuongThuc", "TrangThai" },
            new[] { T("MaTT", "Mã thanh toán", "text", false, null, null, true), T("MaDH", "Đơn hàng", "select", true, null, "don-hang"), T("SoTien", "Số tiền (₫)", "number"), T("NgayThanhToan", "Ngày thanh toán", "date", false),
                    T("PhuongThuc", "Phương thức", coDinh: "COD", goi: "Cửa hàng chỉ nhận thanh toán khi nhận hàng (COD)."), T("TrangThai", "Trạng thái", "select", true, new[] { "Chưa thanh toán", "Đã thanh toán" }) }),

        B("giao-hang", "GiaoHang", "Giao hàng", "phiếu giao hàng", "MaGH", new[] { "MaGH", "MaDH", "DonViVanChuyen", "NgayGiao", "TrangThai" },
            new[] { T("MaGH", "Mã giao hàng", "text", false, null, null, true), T("MaDH", "Đơn hàng", "select", true, null, "don-hang"),
                    T("DonViVanChuyen", "Đơn vị vận chuyển", coDinh: "Shipper", goi: "Cửa hàng không tự giao, hàng được giao qua shipper."),
                    T("NgayGiao", "Ngày giao", "date", false, coDinh: "", goi: "Hệ thống tự ghi khi đơn giao thành công."),
                    T("TrangThai", "Trạng thái", coDinh: "Chờ lấy hàng", goi: "Tự cập nhật theo trạng thái đơn hàng: Đang giao → Đã giao (đơn bị hủy: bỏ phiếu hoặc Giao thất bại).") }),

        // ===== Bảo hành theo thành phần (ERD: ThanhPhan, ChinhSachBaoHanh, PhieuBaoHanh, ChiTietBaoHanh, SuaChua) =====
        B("thanh-phan", "ThanhPhan", "Thành phần bảo hành", "thành phần", "MaTP", new[] { "MaTP", "TenTP" },
            new[] { T("MaTP", "Mã thành phần"), T("TenTP", "Tên thành phần") }),

        // Mỗi sản phẩm có thời hạn bảo hành riêng cho từng thành phần.
        B("chinh-sach-bao-hanh", "ChinhSachBaoHanh", "Chính sách bảo hành", "chính sách bảo hành", "MaSP,MaTP", new[] { "MaSP", "MaTP", "SoThang", "DieuKien" },
            new[] { T("MaSP", "Sản phẩm", "select", true, null, "san-pham"), T("MaTP", "Thành phần", "select", true, null, "thanh-phan"),
                    T("SoThang", "Số tháng bảo hành", "number"), T("DieuKien", "Điều kiện", "textarea", false) }),

        // PhieuBaoHanh: MaPBH, MaSP, MaDH, NgayBD. Ngày hết hạn nằm ở từng dòng ChiTietBaoHanh.
        B("phieu-bao-hanh", "PhieuBaoHanh", "Phiếu bảo hành", "phiếu bảo hành", "MaPBH", new[] { "MaPBH", "MaSP", "MaDH", "NgayBD" },
            new[] { T("MaPBH", "Mã phiếu"), T("MaSP", "Sản phẩm", "select", true, null, "san-pham"), T("MaDH", "Đơn hàng", "select", true, null, "don-hang"),
                    T("NgayBD", "Ngày bắt đầu", "date", goi: "Khi thêm phiếu, hệ thống tự tạo chi tiết bảo hành cho từng thành phần theo chính sách của sản phẩm.") }),

        B("chi-tiet-bao-hanh", "ChiTietBaoHanh", "Chi tiết bảo hành", "chi tiết bảo hành", "MaCTBH", new[] { "MaCTBH", "MaPBH", "MaTP", "NgayKT" },
            new[] { T("MaCTBH", "Mã chi tiết"), T("MaPBH", "Phiếu bảo hành", "select", true, null, "phieu-bao-hanh"), T("MaTP", "Thành phần", "select", true, null, "thanh-phan"),
                    T("NgayKT", "Ngày kết thúc", "date", false, goi: "Để trống: hệ thống tự tính = ngày bắt đầu của phiếu + số tháng trong chính sách bảo hành.") }),

        B("sua-chua", "SuaChua", "Sửa chữa", "phiếu sửa chữa", "MaSuaChua", new[] { "MaSuaChua", "MaCTBH", "NgayNhan", "MoTaLoi", "ChiPhi", "TrangThai", "MaNV" },
            new[] { T("MaSuaChua", "Mã sửa chữa"), T("MaCTBH", "Chi tiết bảo hành (thành phần)", "select", true, null, "chi-tiet-bao-hanh"), T("NgayNhan", "Ngày nhận", "date"), T("MoTaLoi", "Mô tả lỗi", "textarea"),
                    T("ChiPhi", "Chi phí sửa chữa (₫)", "number", false, goi: "Nhận máy trong thời hạn bảo hành của thành phần thì miễn phí (hệ thống tự đặt 0). Chỉ nhập khi đã hết hạn."), T("TrangThai", "Trạng thái", "select", true, new[] { "Đã tiếp nhận", "Đang sửa chữa", "Đã sửa xong", "Đã trả khách" }), T("MaNV", "Nhân viên tiếp nhận", "select", true, null, "nhan-vien") }),
    }.ToDictionary(b => b.Slug);

    // Độ dài tối đa của các cột chuỗi (đọc một lần từ CSDL) để form không cho nhập quá giới hạn của cột.
    private static Dictionary<string, int>? _doDai;
    public static int? DoDai(BangMeta m, string cot)
    {
        _doDai ??= Db.Doc("SELECT TABLE_NAME + '.' + COLUMN_NAME AS K, CHARACTER_MAXIMUM_LENGTH AS N FROM INFORMATION_SCHEMA.COLUMNS WHERE CHARACTER_MAXIMUM_LENGTH > 0")
                     .ToDictionary(r => r["K"], r => int.Parse(r["N"]), StringComparer.OrdinalIgnoreCase);
        return _doDai.TryGetValue(m.BangSql + "." + cot, out var n) ? n : null;
    }

    public static List<(string v, string l)> LuaChon(TruongMeta t)
    {
        if (t.LuaChon != null) return t.LuaChon.Select(x => (x, x)).ToList();
        switch (t.NguonBang)
        {
            case null: return new();
            case "don-hang": return KhoDuLieu.DonHang.OrderByDescending(d => d.NgayDat).Select(d => (d.MaDH, d.MaDH + " - " + d.KhachHang)).ToList();
            case "san-pham": return KhoDuLieu.SanPham.Select(s => (s.MaSP, s.MaSP + " - " + s.TenSP)).ToList();
            case "phieu-bao-hanh":
                return KhoDuLieu.BaoHanh.Select(p => (p.MaPBH, p.MaPBH + " - " + p.TenSP + " (" + p.KhachHang + ")")).ToList();
            case "chi-tiet-bao-hanh":
                return KhoDuLieu.BaoHanh.SelectMany(p => p.ChiTiet.Select(c => (c.MaCTBH, c.MaCTBH + " - " + p.MaPBH + " · " + c.TenTP + " · " + p.TenSP + " (hạn " + c.NgayKT.ToString("dd/MM/yyyy") + ")"))).ToList();
            default:
                var b = Bang[t.NguonBang];
                return b.Hang.Select(r => (r.GetValueOrDefault(b.Khoa, ""), r.GetValueOrDefault(b.Khoa, "") + " - " + r.GetValueOrDefault(b.Cot[1], ""))).ToList();
        }
    }

    // Hiển thị khóa ngoại dạng "mã - tên" cho dễ đọc.
    public static string HienKhoaNgoai(TruongMeta t, string? v)
    {
        if (string.IsNullOrEmpty(v)) return "—";
        var o = LuaChon(t).FirstOrDefault(x => x.v == v);
        return o.l ?? v;
    }

    // Ngày kết thúc của một thành phần = ngày bắt đầu của phiếu + số tháng trong ChinhSachBaoHanh (mặc định 12).
    public static string TinhNgayKT(string? maSP, string? maTP, string? ngayBD)
    {
        if (!DateTime.TryParse(ngayBD, CultureInfo.InvariantCulture, DateTimeStyles.None, out var bd)) return "";
        var cs = Rows("chinh-sach-bao-hanh").FirstOrDefault(x => x["MaSP"] == maSP && x["MaTP"] == maTP);
        var thang = cs != null && int.TryParse(cs.GetValueOrDefault("SoThang"), out var n) ? n : 12;
        return bd.AddMonths(thang).ToString("yyyy-MM-dd");
    }

    // Tạo các dòng ChiTietBaoHanh cho một phiếu theo chính sách bảo hành của sản phẩm (trong cùng giao dịch). Trả về số dòng tạo mới.
    public static int TaoChiTietBaoHanh(Db.GiaoDichDb g, string maPBH, string maSP, string ngayBD)
    {
        int tao = 0;
        foreach (var cs in Rows("chinh-sach-bao-hanh").Where(x => x["MaSP"] == maSP))
        {
            var daCo = (int)g.GiaTri("SELECT COUNT(*) FROM ChiTietBaoHanh WHERE MaPBH = @p0 AND MaTP = @p1", maPBH, cs["MaTP"])!;
            if (daCo > 0) continue;
            var so = Convert.ToInt32(g.GiaTri("SELECT ISNULL(MAX(TRY_CAST(SUBSTRING(MaCTBH, 3, 20) AS INT)), 0) + 1 FROM ChiTietBaoHanh WHERE MaCTBH LIKE 'CT%'"));
            g.Chay("INSERT INTO ChiTietBaoHanh (MaCTBH, MaPBH, MaTP, NgayKT) VALUES (@p0, @p1, @p2, @p3)",
                "CT" + so.ToString("D4"), maPBH, cs["MaTP"], NgaySql(TinhNgayKT(maSP, cs["MaTP"], ngayBD)));
            tao++;
        }
        return tao;
    }

    // Bản ghi đã chốt thì không cho sửa / xóa nữa: trả về lý do nếu bị khóa.
    public static string? LyDoKhoa(string slug, Dictionary<string, string> r) => slug switch
    {
        "giao-hang" when r.GetValueOrDefault("TrangThai") != "Chờ lấy hàng" => "phiếu giao hàng đã bàn giao cho shipper, trạng thái tự cập nhật theo đơn hàng",
        "sua-chua" when r.GetValueOrDefault("TrangThai") == "Đã trả khách" => "phiếu sửa chữa đã trả máy cho khách",
        _ => null
    };

    // Kiểm tra ràng buộc khóa ngoại trước khi xóa: trả về lý do nếu bản ghi đang được bảng khác tham chiếu.
    public static string? DangDuocDung(string slug, Dictionary<string, string> r)
    {
        bool Co(string bang, string cot, string v) => Rows(bang).Any(x => x.GetValueOrDefault(cot) == v);
        return slug switch
        {
            "danh-muc" when Co("nhom-san-pham", "MaDM", r["MaDM"]) => "danh mục còn nhóm sản phẩm",
            "nhom-san-pham" when KhoDuLieu.SanPham.Any(x => x.NhomSanPham == r["TenNhom"]) => "nhóm còn sản phẩm",
            "thuong-hieu" when KhoDuLieu.SanPham.Any(x => x.ThuongHieu == r["TenTH"]) => "thương hiệu còn sản phẩm",
            "nuoc-san-xuat" when KhoDuLieu.SanPham.Any(x => x.NuocSanXuat == r["TenNSX"]) => "nước sản xuất còn sản phẩm",
            "thong-so" when Co("nhom-thong-so", "MaTS", r["MaTS"]) || Co("gia-tri-thong-so", "MaTS", r["MaTS"]) => "thông số đang được nhóm hoặc sản phẩm sử dụng",
            "khach-hang" when KhoDuLieu.DonHang.Any(x => x.MaKH == r["MaKH"]) => "khách hàng đã có đơn hàng",
            "dia-chi-giao-hang" when KhoDuLieu.DonHang.Any(x => x.MaDC == r["MaDC"]) => "địa chỉ đã được dùng trong đơn hàng",
            "nhan-vien" when KhoDuLieu.DonHang.Any(x => x.MaNV == r["MaNV"]) || Co("sua-chua", "MaNV", r["MaNV"]) => "nhân viên đã xử lý đơn hàng hoặc phiếu sửa chữa",
            "chinh-sach-bao-hanh" when r["MaTP"] == "TP01" => "bảo hành toàn bộ máy là bắt buộc (đổi số tháng ở form sản phẩm)",
            "thanh-phan" when r["MaTP"] == "TP01" => "thành phần Toàn bộ máy là bắt buộc",
            "thanh-phan" when Co("chinh-sach-bao-hanh", "MaTP", r["MaTP"]) || Co("chi-tiet-bao-hanh", "MaTP", r["MaTP"]) => "thành phần đang có trong chính sách hoặc phiếu bảo hành",
            "phieu-bao-hanh" when Rows("chi-tiet-bao-hanh").Where(x => x["MaPBH"] == r["MaPBH"]).Any(x => Co("sua-chua", "MaCTBH", x["MaCTBH"])) => "phiếu đã có yêu cầu sửa chữa",
            "chi-tiet-bao-hanh" when Co("sua-chua", "MaCTBH", r["MaCTBH"]) => "chi tiết bảo hành đã có yêu cầu sửa chữa",
            _ => null
        };
    }

    // ===== Ghi dữ liệu cho các bảng dùng giao diện chung (Admin > Bảng) =====
    // Chuyển chuỗi nhập từ form sang đúng kiểu cột SQL (số, ngày, bit); chuỗi rỗng ở cột không bắt buộc -> NULL.
    public static object? GiaTriSql(TruongMeta t, string v)
    {
        if (v == "") return null;
        if (t.Ten == "BatBuoc") return v == "Có";
        if (t.Kieu == "number") return decimal.TryParse(v, NumberStyles.Any, CultureInfo.InvariantCulture, out var d) ? d : v;
        if (t.Kieu == "date") return NgaySql(v);
        return v;
    }

    public static object? NgaySql(string? v) =>
        DateTime.TryParse(v, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d) ? d : null;

    public static void Them(BangMeta m, Dictionary<string, string> moi, Db.GiaoDichDb? g = null)
    {
        var ts = m.Truong.Where(t => !t.TuSinh).ToList();          // cột Serial (IDENTITY) để SQL Server tự sinh
        var sql = $"INSERT INTO {m.BangSql} ({string.Join(", ", ts.Select(t => t.Ten))}) VALUES ({string.Join(", ", ts.Select((t, i) => "@p" + i))})";
        var thamSo = ts.Select(t => GiaTriSql(t, moi.GetValueOrDefault(t.Ten, ""))).ToArray();
        if (g != null) g.Chay(sql, thamSo); else Db.Chay(sql, thamSo);
    }

    public static void CapNhat(BangMeta m, string maGoc, Dictionary<string, string> moi, Db.GiaoDichDb? g = null)
    {
        var ts = m.Truong.Where(t => !t.TuSinh).ToList();
        var khoa = maGoc.Split('|');
        var set = string.Join(", ", ts.Select((t, i) => $"{t.Ten} = @p{i}"));
        var where = string.Join(" AND ", m.CotKhoa.Select((k, i) => $"{k} = @p{ts.Count + i}"));
        var thamSo = ts.Select(t => GiaTriSql(t, moi.GetValueOrDefault(t.Ten, ""))).Concat(khoa).ToArray();
        if (g != null) g.Chay($"UPDATE {m.BangSql} SET {set} WHERE {where}", thamSo); else Db.Chay($"UPDATE {m.BangSql} SET {set} WHERE {where}", thamSo);
    }

    public static void Xoa(BangMeta m, string ma)
    {
        var khoa = m.CotKhoa.Length == 1 ? new[] { ma } : ma.Split('|');
        var where = string.Join(" AND ", m.CotKhoa.Select((k, i) => $"{k} = @p{i}"));
        Db.Chay($"DELETE FROM {m.BangSql} WHERE {where}", khoa);
    }

    public static List<Dictionary<string, string>> Rows(string slug) => Bang[slug].Hang;
    public static string[] Ten(string slug, string cot) => Bang[slug].Hang.Select(r => r.GetValueOrDefault(cot, "")).Where(x => x != "").ToArray();
}
