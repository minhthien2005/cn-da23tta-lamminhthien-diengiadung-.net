namespace DienTuGiaDung.Models;

// Tầng Model: số liệu trang Tổng quan và Báo cáo doanh thu (mọi phép tính nằm ở đây, View chỉ hiển thị).
public class BaoCaoRepository
{
    public TongQuanVM TongQuan(int nam) => new()
    {
        Nam = nam,
        DoanhThuQuy = KhoDuLieu.DoanhThuQuy(nam),
        DonChoXuLy = KhoDuLieu.DonHang.Count(x => x.TrangThai == "Chờ xử lý"),
        DangSuaChua = KhoDuLieu.BaoHanh.Count(x => x.TrangThaiSuaChua == "Đang sửa chữa"),
        SapHetHang = KhoDuLieu.SanPham.Where(x => x.SoLuongTon <= 5 && x.TrangThai != "Ngừng bán").OrderBy(x => x.SoLuongTon).ToList(),
        DonGanDay = KhoDuLieu.DonHang.OrderByDescending(x => x.NgayDat).Take(5).ToList()
    };

    // Doanh thu = tổng tiền các đơn đã giao (khách đã thanh toán COD), ghi nhận theo ngày thanh toán.
    // kieu: tuan (các tuần của một tháng) | thang (12 tháng của năm) | quy (4 quý của năm).
    public BaoCaoVM BaoCao(int nam, string? kieu, int? thang)
    {
        kieu = kieu is "tuan" or "quy" ? kieu : "thang";
        var trongNam = KhoDuLieu.DonHang.Where(d => d.TrangThai == "Đã giao" && d.NgayGhiNhan.Year == nam).ToList();
        // Theo tuần: mặc định tháng hiện tại (năm nay) hoặc tháng cuối cùng có doanh thu.
        int t = thang is >= 1 and <= 12 ? thang.Value
              : nam == DateTime.Today.Year ? DateTime.Today.Month
              : trongNam.Select(d => d.NgayGhiNhan.Month).DefaultIfEmpty(1).Max();

        // Mỗi kỳ: nhãn ngắn, nhãn đầy đủ, điều kiện thuộc kỳ.
        var ky = new List<(string nhan, string dai, Func<DateTime, bool> thuoc)>();
        if (kieu == "tuan")
        {
            int soNgay = DateTime.DaysInMonth(nam, t);
            for (int bd = 1, i = 1; bd <= soNgay; bd += 7, i++)
            {
                int dau = bd, cuoi = Math.Min(bd + 6, soNgay);
                ky.Add(($"Tuần {i}", $"Tuần {i} ({dau:00}/{t:00} – {cuoi:00}/{t:00}/{nam})", n => n.Month == t && n.Day >= dau && n.Day <= cuoi));
            }
        }
        else if (kieu == "quy")
            for (int q = 0; q < 4; q++) { int qq = q; ky.Add(($"Quý {q + 1}", $"Quý {q + 1}/{nam}", n => (n.Month - 1) / 3 == qq)); }
        else
            for (int m = 1; m <= 12; m++) { int mm = m; ky.Add(($"T{m}", $"Tháng {m}/{nam}", n => n.Month == mm)); }

        var phamVi = kieu == "tuan" ? trongNam.Where(d => d.NgayGhiNhan.Month == t).ToList() : trongNam;
        var sp = KhoDuLieu.SanPham.ToDictionary(x => x.MaSP);
        List<DongBanVM> GomSanPham(IEnumerable<DonHangVM> ds) => ds.SelectMany(d => d.Items).GroupBy(i => i.MaSP)
            .Select(g =>
            {
                var s = sp.GetValueOrDefault(g.Key);
                return new DongBanVM(g.Key, s?.TenSP ?? g.First().TenSP, s?.ThuongHieu ?? "", s?.Icon ?? "package", g.Sum(x => x.SoLuong), g.Sum(x => x.ThanhTien));
            }).OrderByDescending(x => x.DoanhThu).ToList();

        var cacKy = ky.Select(k =>
        {
            var ds = phamVi.Where(d => k.thuoc(d.NgayGhiNhan)).OrderBy(d => d.NgayGhiNhan).ToList();
            return new KyBaoCaoVM { DonHang = ds, SanPham = GomSanPham(ds) };
        }).ToList();
        var top = GomSanPham(phamVi);
        return new BaoCaoVM
        {
            Nam = nam, Thang = t, Kieu = kieu,
            PhamVi = kieu == "tuan" ? $"tháng {t}/{nam}" : $"năm {nam}",
            CacNam = KhoDuLieu.DoanhThuThang.Keys.Append(nam).Append(DateTime.Today.Year).Distinct().OrderByDescending(x => x).ToArray(),
            Nhan = ky.Select(k => k.nhan).ToArray(),
            NhanDai = ky.Select(k => k.dai).ToArray(),
            GiaTri = cacKy.Select(k => k.DonHang.Sum(d => d.TongTien)).ToArray(),
            Tong = phamVi.Sum(d => d.TongTien),
            SoDonDaGiao = phamVi.Count,
            Ky = cacKy,
            TheoThuongHieu = top.GroupBy(x => x.ThuongHieu).Select(g => (g.Key, g.Sum(x => x.DoanhThu))).OrderByDescending(x => x.Item2).ToList(),
            BanChay = top.Take(5).ToList()
        };
    }
}
