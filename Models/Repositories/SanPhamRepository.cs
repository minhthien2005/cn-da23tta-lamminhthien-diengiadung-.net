using Microsoft.Data.SqlClient;

namespace DienTuGiaDung.Models;

// Tầng Model: đọc/ghi sản phẩm (SanPham, GiaTriThongSo, ChinhSachBaoHanh). Controller chỉ gọi các hàm ở đây.
public class SanPhamRepository
{
    private readonly IWebHostEnvironment _env;
    public SanPhamRepository(IWebHostEnvironment env) => _env = env;

    public List<SanPhamVM> TatCa() => KhoDuLieu.SanPham;
    public SanPhamVM? Lay(string? ma) => KhoDuLieu.SanPham.FirstOrDefault(x => x.MaSP == ma);

    // ===== Cửa hàng =====
    public TrangChuVM TrangChu()
    {
        var banChay = KhoDuLieu.BanChay(4);
        var daCo = banChay.Select(x => x.MaSP).ToHashSet();
        var ds = KhoDuLieu.SanPham;
        return new TrangChuVM
        {
            BanChay = banChay,
            NoiBat = ds.FirstOrDefault(x => x.MaSP == "SP020" && x.SoLuongTon > 0)
                     ?? ds.Where(x => x.SoLuongTon > 0).OrderByDescending(x => x.GiaBan).FirstOrDefault(),
            GoiY = ds.Where(x => !daCo.Contains(x.MaSP) && x.TrangThai != "Ngừng bán")
                     .OrderByDescending(x => x.SoLuongTon > 0).ThenBy(x => x.MaSP).Take(8).ToList(),
            Banner = AnhWeb.Banner(),
            DanhMuc = KhoDuLieu.DanhMucDayDu(),
            ThuongHieu = KhoDuLieu.ThuongHieu
        };
    }

    public DanhSachSanPhamVM LocCuaHang(BoLocSanPham loc)
    {
        var ds = KhoDuLieu.SanPham.Where(x => x.TrangThai != "Ngừng bán");   // sản phẩm ngừng bán không hiện ở cửa hàng
        if (!string.IsNullOrWhiteSpace(loc.TuKhoa))
            ds = ds.Where(x => x.TenSP.Contains(loc.TuKhoa, StringComparison.OrdinalIgnoreCase)
                            || x.NhomSanPham.Contains(loc.TuKhoa, StringComparison.OrdinalIgnoreCase));
        if (!string.IsNullOrEmpty(loc.DanhMuc))    ds = ds.Where(x => x.DanhMuc == loc.DanhMuc);
        if (!string.IsNullOrEmpty(loc.ThuongHieu)) ds = ds.Where(x => x.ThuongHieu == loc.ThuongHieu);
        if (!string.IsNullOrEmpty(loc.Nuoc))       ds = ds.Where(x => x.NuocSanXuat == loc.Nuoc);
        ds = loc.KhoangGia switch
        {
            "duoi2"  => ds.Where(x => x.GiaBan < 2_000_000),
            "2-5"    => ds.Where(x => x.GiaBan >= 2_000_000 && x.GiaBan < 5_000_000),
            "5-10"   => ds.Where(x => x.GiaBan >= 5_000_000 && x.GiaBan < 10_000_000),
            "tren10" => ds.Where(x => x.GiaBan >= 10_000_000),
            _ => ds
        };
        ds = loc.SapXep switch
        {
            "gia-tang" => ds.OrderBy(x => x.GiaBan),
            "gia-giam" => ds.OrderByDescending(x => x.GiaBan),
            _ => ds.OrderBy(x => x.MaSP)
        };
        var trang = PhanTrang.Cat(ds, loc.Trang, 8, out var pt);
        return new DanhSachSanPhamVM
        {
            SanPham = trang, PhanTrang = pt, Loc = loc,
            DanhMuc = KhoDuLieu.DanhMuc.Keys.ToArray(), ThuongHieu = KhoDuLieu.ThuongHieu, NuocSanXuat = KhoDuLieu.NuocSanXuat
        };
    }

    public ChiTietSanPhamVM? ChiTiet(string id)
    {
        var sp = Lay(id);
        if (sp == null) return null;
        return new ChiTietSanPhamVM
        {
            SanPham = sp,
            ThongSo = KhoDuLieu.ThongSoCua(sp).Select(t => new ThongSoVM(t.Ten, t.GiaTri, t.DonVi)).ToList(),
            BaoHanh = KhoDuLieu.ChinhSachCua(sp.MaSP).Select(c => new ChinhSachBaoHanhVM(c.MaTP, c.TenTP, c.SoThang, c.DieuKien)).ToList(),
            LienQuan = KhoDuLieu.SanPham.Where(x => x.DanhMuc == sp.DanhMuc && x.MaSP != sp.MaSP && x.TrangThai != "Ngừng bán").Take(4).ToList()
        };
    }

    // ===== Quản trị =====
    public DanhSachAdminVM<SanPhamVM> DanhSachAdmin(string? tuKhoa, int trang)
    {
        var ds = KhoDuLieu.SanPham.AsEnumerable();
        if (!string.IsNullOrWhiteSpace(tuKhoa))
            ds = ds.Where(x => x.TenSP.Contains(tuKhoa, StringComparison.OrdinalIgnoreCase) || x.MaSP.Contains(tuKhoa, StringComparison.OrdinalIgnoreCase));
        var t = PhanTrang.Cat(ds, trang, 10, out var pt);
        return new DanhSachAdminVM<SanPhamVM> { Items = t, PhanTrang = pt, TuKhoa = tuKhoa };
    }

    // Form thêm/sửa: id = null là thêm mới.
    public SanPhamFormVM? TaoForm(string? id)
    {
        var vm = new SanPhamFormVM();
        if (id != null)
        {
            var sp = Lay(id);
            if (sp == null) return null;
            vm.MaGoc = sp.MaSP;
            vm.SanPham = new SanPhamInput
            {
                MaSP = sp.MaSP, TenSP = sp.TenSP, DanhMuc = sp.DanhMuc, NhomSanPham = sp.NhomSanPham, ThuongHieu = sp.ThuongHieu,
                NuocSanXuat = sp.NuocSanXuat, GiaBan = sp.GiaBan, SoLuongTon = sp.SoLuongTon, MoTa = sp.MoTa, HinhAnh = sp.HinhAnh,
                TrangThai = sp.TrangThai == "Ngừng bán" ? "Ngừng bán" : "Đang bán",
                BaoHanhToanMay = sp.BaoHanhThang > 0 ? sp.BaoHanhThang : 12
            };
            vm.GiaTriThongSo = BangData.Rows("gia-tri-thong-so").Where(x => x["MaSP"] == sp.MaSP).ToDictionary(x => x["MaTS"], x => x["GiaTri"]);
        }
        NapLuaChon(vm);
        return vm;
    }

    // Nạp danh sách chọn (danh mục, nhóm, thương hiệu, nước sản xuất, bộ thông số theo nhóm) cho form.
    public void NapLuaChon(SanPhamFormVM vm)
    {
        var tenDM = BangData.Rows("danh-muc").ToDictionary(x => x["MaDM"], x => x["TenDM"]);
        var thongSo = BangData.Rows("thong-so").ToDictionary(x => x["MaTS"]);
        var nhom = BangData.Rows("nhom-san-pham");
        vm.DanhMuc = KhoDuLieu.DanhMuc.Keys.ToArray();
        vm.ThuongHieu = KhoDuLieu.ThuongHieu;
        vm.NuocSanXuat = KhoDuLieu.NuocSanXuat;
        vm.Nhom = nhom.Select(n => new NhomLuaChonVM(n["MaNhom"], n["TenNhom"], tenDM.GetValueOrDefault(n["MaDM"], ""))).ToList();
        vm.BoThongSo = nhom.Select(n => new BoThongSoVM(n["MaNhom"], n["TenNhom"],
            BangData.Rows("nhom-thong-so").Where(x => x["MaNhom"] == n["MaNhom"])
                .OrderBy(x => int.TryParse(x.GetValueOrDefault("ThuTu"), out var k) ? k : 99)
                .Select(x =>
                {
                    var ts = thongSo.GetValueOrDefault(x["MaTS"]);
                    return new OThongSoVM(x["MaTS"], ts?.GetValueOrDefault("TenTS") ?? x["MaTS"], ts?.GetValueOrDefault("DonVi", "") ?? "",
                        x.GetValueOrDefault("BatBuoc") == "Có", ts?.GetValueOrDefault("KieuDuLieu") == "Số");
                }).ToList())).ToList();
        if (string.IsNullOrEmpty(vm.SanPham.NhomSanPham)) vm.SanPham.NhomSanPham = vm.Nhom.FirstOrDefault()?.TenNhom ?? "";
    }

    // Lưu sản phẩm. Trả về null nếu thành công, ngược lại là câu báo lỗi cho người dùng.
    public string? Luu(SanPhamInput sp, string? maGoc, IDictionary<string, string> thongSoNhap, IFormFile? anh)
    {
        if (maGoc != null) sp.MaSP = maGoc;
        var cu = Lay(maGoc);
        if (maGoc == null && Lay(sp.MaSP) != null) return "Mã sản phẩm đã tồn tại.";

        // Thông số kỹ thuật: chỉ lấy các thông số khai báo cho nhóm của sản phẩm (NhomThongSo).
        var maNhom = KhoDuLieu.MaNhomCua(sp.NhomSanPham);
        var giaTri = new List<(string MaTS, string GiaTri)>();
        foreach (var t in BangData.Rows("nhom-thong-so").Where(x => x["MaNhom"] == maNhom))
        {
            var v = thongSoNhap.TryGetValue(t["MaTS"], out var x) ? x.Trim() : "";
            if (v == "" && t.GetValueOrDefault("BatBuoc") == "Có")
                return "Vui lòng nhập thông số bắt buộc: " + (BangData.Rows("thong-so").FirstOrDefault(r => r["MaTS"] == t["MaTS"])?.GetValueOrDefault("TenTS") ?? t["MaTS"]);
            if (v != "") giaTri.Add((t["MaTS"], v));
        }

        // Form gửi tên nhóm / thương hiệu / nước; CSDL lưu mã (khóa ngoại) nên đổi tên -> mã.
        var maTH = BangData.Rows("thuong-hieu").FirstOrDefault(x => x["TenTH"] == sp.ThuongHieu)?.GetValueOrDefault("MaTH");
        var maNSX = BangData.Rows("nuoc-san-xuat").FirstOrDefault(x => x["TenNSX"] == sp.NuocSanXuat)?.GetValueOrDefault("MaNSX");
        if (maNhom == "" || maTH == null || maNSX == null) return "Vui lòng chọn nhóm, thương hiệu và nước sản xuất.";

        // Hình ảnh: lưu file vào wwwroot/images/sanpham, cột HinhAnh giữ tên file.
        var anhCu = cu?.HinhAnh ?? "";
        var hinhAnh = anhCu;
        if (anh != null && anh.Length > 0)
        {
            var ext = Path.GetExtension(anh.FileName).ToLowerInvariant();
            if (ext is not (".jpg" or ".jpeg" or ".png" or ".webp") || anh.Length > 2 * 1024 * 1024)
                return "Ảnh phải là JPG, PNG hoặc WEBP và nhỏ hơn 2 MB.";
            var thuMuc = Path.Combine(_env.WebRootPath, "images", "sanpham");
            Directory.CreateDirectory(thuMuc);
            hinhAnh = sp.MaSP.ToLowerInvariant() + ext;
            using var f = File.Create(Path.Combine(thuMuc, hinhAnh));
            anh.CopyTo(f);
        }

        var trangThai = sp.TrangThai == "Ngừng bán" ? "Ngừng bán" : sp.SoLuongTon > 0 ? "Đang bán" : "Hết hàng";
        var moTa = string.IsNullOrWhiteSpace(sp.MoTa) ? null : sp.MoTa.Trim();
        try
        {
            // Lưu SanPham + GiaTriThongSo + ChinhSachBaoHanh (TP01) trong một giao dịch.
            Db.GiaoDich(g =>
            {
                var thamSo = new object?[] { sp.MaSP, maNhom, maTH, maNSX, sp.TenSP.Trim(), moTa, hinhAnh == "" ? null : hinhAnh, sp.GiaBan, sp.SoLuongTon, trangThai };
                if (cu == null)
                    g.Chay("INSERT INTO SanPham (MaSP, MaNhom, MaTH, MaNSX, TenSP, MoTa, HinhAnh, GiaBan, SoLuongTon, TrangThai) VALUES (@p0, @p1, @p2, @p3, @p4, @p5, @p6, @p7, @p8, @p9)", thamSo);
                else
                    g.Chay("UPDATE SanPham SET MaNhom = @p1, MaTH = @p2, MaNSX = @p3, TenSP = @p4, MoTa = @p5, HinhAnh = @p6, GiaBan = @p7, SoLuongTon = @p8, TrangThai = @p9 WHERE MaSP = @p0", thamSo);

                g.Chay("DELETE FROM GiaTriThongSo WHERE MaSP = @p0", sp.MaSP);
                foreach (var v in giaTri)
                    g.Chay("INSERT INTO GiaTriThongSo (MaSP, MaTS, GiaTri) VALUES (@p0, @p1, @p2)", sp.MaSP, v.MaTS, v.GiaTri);

                // Bảo hành toàn bộ máy (thành phần TP01); thành phần khác sửa ở mục "Chính sách bảo hành".
                if (g.Chay("UPDATE ChinhSachBaoHanh SET SoThang = @p2 WHERE MaSP = @p0 AND MaTP = @p1", sp.MaSP, "TP01", sp.BaoHanhToanMay) == 0)
                    g.Chay("INSERT INTO ChinhSachBaoHanh (MaSP, MaTP, SoThang, DieuKien) VALUES (@p0, @p1, @p2, @p3)",
                        sp.MaSP, "TP01", sp.BaoHanhToanMay, "Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn");
            });
        }
        catch (SqlException ex)
        {
            if (hinhAnh != anhCu) XoaFileAnh(hinhAnh);   // lưu thất bại: bỏ file ảnh vừa tải lên
            return "Không lưu được sản phẩm: " + Db.LoiDeHieu(ex);
        }
        if (hinhAnh != anhCu) XoaFileAnh(anhCu);           // đã thay ảnh mới: xóa file ảnh cũ
        return null;
    }

    // Xóa file ảnh trong wwwroot/images/sanpham (chỉ tên file, không cho đường dẫn ra ngoài thư mục).
    private void XoaFileAnh(string? ten)
    {
        if (string.IsNullOrEmpty(ten) || ten != Path.GetFileName(ten)) return;
        var duongDan = Path.Combine(_env.WebRootPath, "images", "sanpham", ten);
        try { if (File.Exists(duongDan)) File.Delete(duongDan); } catch (IOException) { }
    }

    // Xóa sản phẩm; nếu đã có trong đơn hàng / phiếu bảo hành thì chỉ chuyển sang Ngừng bán. Trả về câu thông báo.
    public string Xoa(string id)
    {
        if (Lay(id) == null) return "Không tìm thấy sản phẩm " + id + ".";
        bool daDung = KhoDuLieu.DonHang.Any(d => d.Items.Any(i => i.MaSP == id)) || BangData.Rows("phieu-bao-hanh").Any(x => x["MaSP"] == id);
        if (daDung)
        {
            Db.Chay("UPDATE SanPham SET TrangThai = N'Ngừng bán' WHERE MaSP = @p0", id);
            return "Sản phẩm " + id + " đã có trong đơn hàng nên không xóa được — đã chuyển sang Ngừng bán.";
        }
        // GiaTriThongSo và ChinhSachBaoHanh của sản phẩm tự xóa theo (FOREIGN KEY ... ON DELETE CASCADE).
        var anh = Lay(id)?.HinhAnh;
        Db.Chay("DELETE FROM SanPham WHERE MaSP = @p0", id);
        XoaFileAnh(anh);
        return "Đã xóa sản phẩm " + id;
    }
}
