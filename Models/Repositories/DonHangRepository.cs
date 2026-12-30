using Microsoft.Data.SqlClient;

namespace DienTuGiaDung.Models;

// Kết quả đặt hàng: thành công thì có MaDH, lỗi thì có Loi (VeGioHang = quay về giỏ hàng thay vì trang thanh toán).
public record KetQuaDatHang(string? MaDH, string? Loi, bool VeGioHang = false);

// Tầng Model: đơn hàng (DonHang, ChiTietDonHang, ThanhToanDonHang, GiaoHang) và phiếu bảo hành tạo khi giao xong.
public class DonHangRepository
{
    // Trạng thái đơn chỉ được chuyển theo đúng vòng đời: Chờ xử lý → Đang giao → Đã giao; hủy khi chưa giao xong.
    public static readonly Dictionary<string, string[]> ChuyenTrangThai = new()
    {
        ["Chờ xử lý"] = new[] { "Đang giao", "Đã hủy" },
        ["Đang giao"] = new[] { "Đã giao", "Đã hủy" },
        ["Đã giao"] = Array.Empty<string>(),
        ["Đã hủy"] = Array.Empty<string>(),
    };


    private class HetHangException : Exception { }

    public DonHangVM? Lay(string id) => KhoDuLieu.DonHang.FirstOrDefault(x => x.MaDH == id);

    // ===== Quản trị =====
    public DanhSachAdminVM<DonHangVM> DanhSachAdmin(string? trangThai, int trang)
    {
        var ds = KhoDuLieu.DonHang.OrderByDescending(x => x.NgayDat).AsEnumerable();
        if (!string.IsNullOrEmpty(trangThai)) ds = ds.Where(x => x.TrangThai == trangThai);
        var t = PhanTrang.Cat(ds, trang, 10, out var pt);
        return new DanhSachAdminVM<DonHangVM> { Items = t, PhanTrang = pt, TrangThai = trangThai };
    }

    public DonHangChiTietVM? ChiTietAdmin(string id)
    {
        var dh = Lay(id);
        if (dh == null) return null;
        var kh = BangData.Rows("khach-hang").FirstOrDefault(r => r["MaKH"] == dh.MaKH);
        var nv = BangData.Rows("nhan-vien").FirstOrDefault(r => r["MaNV"] == dh.MaNV);
        return new DonHangChiTietVM
        {
            DonHang = dh,
            KhachHang = kh?.GetValueOrDefault("HoTen") ?? dh.KhachHang,
            LienHeKhach = kh == null ? "" : kh.GetValueOrDefault("SDT") + " · " + kh.GetValueOrDefault("Email"),
            NhanVienXuLy = nv?.GetValueOrDefault("HoTen"),
            VanChuyen = dh.VanChuyen,
            TrangThaiTiep = ChuyenTrangThai.GetValueOrDefault(dh.TrangThai, Array.Empty<string>())
        };
    }

    // Cập nhật trạng thái đơn (nhân viên/admin). Trả về câu thông báo.
    public string CapNhatTrangThai(string id, string trangThai, string? maNVHienTai)
    {
        var dh = Lay(id);
        if (dh == null) return "Không tìm thấy đơn " + id + ".";
        if (!ChuyenTrangThai.GetValueOrDefault(dh.TrangThai, Array.Empty<string>()).Contains(trangThai))
            return $"Không thể chuyển đơn {id} từ \"{dh.TrangThai}\" sang \"{trangThai}\".";
        // Giao hàng do đơn vị vận chuyển bên thứ ba thực hiện: phải tạo phiếu giao hàng (chọn đơn vị) trước khi giao.
        if (trangThai is "Đang giao" or "Đã giao" && dh.VanChuyen == null)
            return $"Đơn {id} chưa có phiếu giao hàng. Bấm \"Tạo phiếu giao hàng\" và chọn đơn vị vận chuyển trước.";

        var maNV = dh.MaNV == "" ? maNVHienTai : dh.MaNV;
        var moi = Db.GiaoDich(g =>
        {
            g.Chay("UPDATE DonHang SET TrangThai = @p1, MaNV = @p2 WHERE MaDH = @p0", id, trangThai, maNV);
            if (trangThai == "Đã hủy") { HoanTonKho(g, dh); HuyPhieuGiao(g, id); }
            if (trangThai == "Đang giao")
                g.Chay("UPDATE GiaoHang SET TrangThai = N'Đang giao' WHERE MaDH = @p0 AND TrangThai = N'Chờ lấy hàng'", id);
            if (trangThai != "Đã giao") return 0;
            // Giao thành công: xác nhận thanh toán, cập nhật phiếu giao hàng, tạo phiếu bảo hành.
            g.Chay("UPDATE ThanhToanDonHang SET TrangThai = N'Đã thanh toán', NgayThanhToan = CAST(GETDATE() AS DATE) WHERE MaDH = @p0 AND TrangThai <> N'Đã thanh toán'", id);
            g.Chay("UPDATE GiaoHang SET TrangThai = N'Đã giao', NgayGiao = CAST(GETDATE() AS DATE) WHERE MaDH = @p0", id);
            return TaoPhieuBaoHanh(g, dh);
        });
        return moi > 0 ? $"Đã cập nhật đơn {id}: {trangThai} · đã tạo {moi} phiếu bảo hành" : "Đã cập nhật đơn " + id + ": " + trangThai;
    }

    // Đơn bị hủy: phiếu giao hàng chưa bàn giao cho shipper thì bỏ, đang giao thì ghi nhận giao thất bại.
    private static void HuyPhieuGiao(Db.GiaoDichDb g, string maDH)
    {
        g.Chay("DELETE FROM GiaoHang WHERE MaDH = @p0 AND TrangThai = N'Chờ lấy hàng'", maDH);
        g.Chay("UPDATE GiaoHang SET TrangThai = N'Giao thất bại' WHERE MaDH = @p0 AND TrangThai = N'Đang giao'", maDH);
    }

    private static void HoanTonKho(Db.GiaoDichDb g, DonHangVM dh)
    {
        foreach (var i in dh.Items)
            g.Chay(@"UPDATE SanPham SET SoLuongTon = SoLuongTon + @p1,
                       TrangThai = CASE WHEN TrangThai = N'Hết hàng' THEN N'Đang bán' ELSE TrangThai END
                     WHERE MaSP = @p0", i.MaSP, i.SoLuong);
    }

    // Đơn hàng giao xong: mỗi đơn vị sản phẩm (theo số lượng) có một phiếu bảo hành,
    // mỗi phiếu có các dòng chi tiết theo thành phần trong ChinhSachBaoHanh.
    private static int TaoPhieuBaoHanh(Db.GiaoDichDb g, DonHangVM dh)
    {
        var ngay = DateTime.Today.ToString("yyyy-MM-dd");
        int tao = 0;
        foreach (var it in dh.Items)
        {
            int daCo = (int)g.GiaTri("SELECT COUNT(*) FROM PhieuBaoHanh WHERE MaDH = @p0 AND MaSP = @p1", dh.MaDH, it.MaSP)!;
            for (int k = daCo; k < it.SoLuong; k++)
            {
                var so = Convert.ToInt32(g.GiaTri("SELECT ISNULL(MAX(TRY_CAST(SUBSTRING(MaPBH, 4, 20) AS INT)), 0) + 1 FROM PhieuBaoHanh WHERE MaPBH LIKE 'PBH%'"));
                var ma = "PBH" + so.ToString("D4");
                g.Chay("INSERT INTO PhieuBaoHanh (MaPBH, MaSP, MaDH, NgayBD) VALUES (@p0, @p1, @p2, CAST(GETDATE() AS DATE))", ma, it.MaSP, dh.MaDH);
                BangData.TaoChiTietBaoHanh(g, ma, it.MaSP, ngay);
                tao++;
            }
        }
        return tao;
    }

    // ===== Khách hàng =====
    public DonHangCuaToiVM CuaKhach(string maKH, int trang)
    {
        var ds = KhoDuLieu.DonHang.Where(d => d.MaKH == maKH).OrderByDescending(d => d.NgayDat);
        var t = PhanTrang.Cat(ds, trang, 5, out var pt);
        return new DonHangCuaToiVM { DonHang = t, PhanTrang = pt };
    }

    // Phiếu đơn hàng cho khách: chỉ trả về khi đơn thuộc đúng khách đang đăng nhập.
    public DonHangChiTietVM? PhieuCuaKhach(string maKH, string maDH)
    {
        var dh = Lay(maDH);
        return dh == null || dh.MaKH != maKH ? null : ChiTietAdmin(maDH);
    }

    // Khách tự hủy đơn khi còn "Chờ xử lý". Trả về null nếu thành công.
    public string? HuyCuaKhach(string maKH, string maDH)
    {
        var dh = KhoDuLieu.DonHang.FirstOrDefault(d => d.MaDH == maDH && d.MaKH == maKH);
        if (dh == null || dh.TrangThai != "Chờ xử lý") return "Đơn này không thể hủy nữa.";
        Db.GiaoDich(g =>
        {
            g.Chay("UPDATE DonHang SET TrangThai = N'Đã hủy' WHERE MaDH = @p0", maDH);
            HoanTonKho(g, dh);
            HuyPhieuGiao(g, maDH);
        });
        return null;
    }

    // Trang đặt hàng: thông tin khách, sổ địa chỉ (DiaChiGiaoHang) và giỏ hàng (từ Session).
    public ThanhToanVM TaoThanhToan(string maKH, GioHangVM gioHang, DatHangVM? form = null)
    {
        var kh = BangData.Rows("khach-hang").FirstOrDefault(r => r["MaKH"] == maKH);
        var vm = new ThanhToanVM
        {
            KhachHang = kh == null ? null : new KhachHangVM { MaKH = maKH, HoTen = kh["HoTen"], Email = kh["Email"], SDT = kh.GetValueOrDefault("SDT", "") },
            DiaChi = BangData.Rows("dia-chi-giao-hang").Where(r => r["MaKH"] == maKH)
                .Select(r => new DiaChiVM { MaDC = r["MaDC"], TenNguoiNhan = r["TenNguoiNhan"], SDTNhan = r["SDTNhan"], DiaChi = r["DiaChi"] }).ToList(),
            GioHang = gioHang,
        };
        // Người nhận = chính khách đang đăng nhập (họ tên, SĐT của tài khoản); địa chỉ điền sẵn địa chỉ đã lưu gần nhất.
        var gan = vm.DiaChi.OrderByDescending(d => int.TryParse(d.MaDC, out var so) ? so : 0).FirstOrDefault();
        vm.Form = form ?? new DatHangVM { DiaChi = gan?.DiaChi ?? "" };
        vm.Form.TenNguoiNhan = vm.KhachHang?.HoTen ?? "";
        vm.Form.SdtNhan = vm.KhachHang?.SDT ?? "";
        return vm;
    }

    // Ghi đơn hàng trong MỘT giao dịch: trừ tồn kho, lưu địa chỉ, DonHang, ChiTietDonHang, ThanhToanDonHang.
    // Giỏ hàng lấy từ Session phía máy chủ (GioHangSession), không nhận từ trình duyệt.
    public KetQuaDatHang DatHang(string maKH, DatHangVM f, IEnumerable<DongGioHang> gioHang)
    {
        var kh = BangData.Rows("khach-hang").FirstOrDefault(r => r["MaKH"] == maKH);
        if (kh == null)
            return new(null, "Chỉ tài khoản khách hàng mới đặt hàng được.", true);

        // Người nhận là chính khách đang đăng nhập: lấy họ tên, SĐT từ tài khoản, không nhận từ trình duyệt.
        var ten = kh.GetValueOrDefault("HoTen", "").Trim(); var sdt = kh.GetValueOrDefault("SDT", "").Trim(); var diaChi = f.DiaChi.Trim();
        if (ten == "" || sdt.Length != 10)
            return new(null, "Vui lòng cập nhật họ tên và số điện thoại trong Hồ sơ trước khi đặt hàng.");

        // Gộp các dòng trùng sản phẩm, bỏ dòng số lượng không hợp lệ.
        var gio = gioHang.Where(d => d.SoLuong > 0 && !string.IsNullOrEmpty(d.MaSP))
            .GroupBy(d => d.MaSP).Select(g => (ma: g.Key, sl: g.Sum(x => x.SoLuong))).ToList();
        if (gio.Count == 0) return new(null, "Giỏ hàng trống.", true);

        try
        {
            var maDH = Db.GiaoDich(g =>
            {
                var items = new List<(string ma, int sl, decimal gia)>();
                foreach (var (maSP, slMuon) in gio)
                {
                    // Lấy giá và tồn kho từ CSDL (khóa dòng để hai người đặt cùng lúc không bán quá tồn kho).
                    var ton = g.GiaTri("SELECT SoLuongTon FROM SanPham WITH (UPDLOCK, ROWLOCK) WHERE MaSP = @p0 AND TrangThai <> N'Ngừng bán'", maSP);
                    if (ton is not int t || t <= 0) continue;
                    var sl = Math.Min(slMuon, t);
                    var gia = (decimal)g.GiaTri("SELECT GiaBan FROM SanPham WHERE MaSP = @p0", maSP)!;
                    g.Chay(@"UPDATE SanPham SET SoLuongTon = SoLuongTon - @p1,
                               TrangThai = CASE WHEN SoLuongTon - @p1 = 0 AND TrangThai = N'Đang bán' THEN N'Hết hàng' ELSE TrangThai END
                             WHERE MaSP = @p0", maSP, sl);
                    items.Add((maSP, sl, gia));
                }
                if (items.Count == 0) throw new HetHangException();

                // DonHang tham chiếu DiaChiGiaoHang (MaDC): địa chỉ trùng với địa chỉ đã lưu của khách thì dùng lại, ngược lại lưu địa chỉ mới.
                var dc = g.GiaTri(@"SELECT TOP 1 MaDC FROM DiaChiGiaoHang
                            WHERE MaKH = @p0 AND TenNguoiNhan = @p1 AND SDTNhan = @p2 AND DiaChi = @p3 ORDER BY MaDC DESC",
                            maKH, ten, sdt, diaChi);
                dc ??= g.GiaTri(@"INSERT INTO DiaChiGiaoHang (MaKH, TenNguoiNhan, SDTNhan, DiaChi) VALUES (@p0, @p1, @p2, @p3);
                                  SELECT CAST(SCOPE_IDENTITY() AS INT);", maKH, ten, sdt, diaChi);

                // Mã đơn: DH + yyMMddHHmmss; nếu trùng (2 đơn cùng giây) thì đổi 2 số cuối.
                var maMoi = "DH" + DateTime.Now.ToString("yyMMddHHmmss");
                for (int k = 0; (int)g.GiaTri("SELECT COUNT(*) FROM DonHang WHERE MaDH = @p0", maMoi)! > 0; k++)
                    maMoi = maMoi[..^2] + (k % 100).ToString("00");

                var tong = items.Sum(i => i.sl * i.gia);
                g.Chay("INSERT INTO DonHang (MaDH, MaKH, MaDC, MaNV, NgayDat, TongTien, TrangThai) VALUES (@p0, @p1, @p2, NULL, GETDATE(), @p3, N'Chờ xử lý')",
                    maMoi, maKH, dc, tong);
                foreach (var i in items)
                    g.Chay("INSERT INTO ChiTietDonHang (MaDH, MaSP, SoLuong, DonGia) VALUES (@p0, @p1, @p2, @p3)", maMoi, i.ma, i.sl, i.gia);
                // NgayThanhToan để trống cho tới khi thu được tiền.
                g.Chay("INSERT INTO ThanhToanDonHang (MaDH, SoTien, NgayThanhToan, PhuongThuc, TrangThai) VALUES (@p0, @p1, NULL, @p2, N'Chưa thanh toán')",
                    maMoi, tong, f.PhuongThuc);
                // Phiếu giao hàng (GiaoHang) do nhân viên tạo ở Admin khi bàn giao cho đơn vị vận chuyển bên thứ ba.
                return maMoi;
            });
            return new(maDH, null);
        }
        catch (HetHangException) { return new(null, "Giỏ hàng trống hoặc sản phẩm đã hết hàng.", true); }
        catch (SqlException ex) { return new(null, "Không đặt được hàng: " + Db.LoiDeHieu(ex)); }
    }
}
