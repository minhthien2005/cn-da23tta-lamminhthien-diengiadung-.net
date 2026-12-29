using System.Globalization;
using Microsoft.Data.SqlClient;

namespace DienTuGiaDung.Models;

// Tầng Model cho các bảng dùng chung giao diện danh sách + form ở Admin (danh mục, thương hiệu, bảo hành...).
public class BangRepository
{
    public BangMeta? Lay(string id) => BangData.Bang.GetValueOrDefault(id);

    public List<BaoHanhVM> PhieuBaoHanh() => KhoDuLieu.BaoHanh;

    public BaoHanhVM? TraCuuBaoHanh(string? ma) => string.IsNullOrWhiteSpace(ma) ? null
        : KhoDuLieu.BaoHanh.FirstOrDefault(x => x.MaPBH.Equals(ma.Trim(), StringComparison.OrdinalIgnoreCase));

    public BangVM DanhSach(BangMeta m, string? tuKhoa, int trang)
    {
        var ds = m.Hang.AsEnumerable();
        if (!string.IsNullOrWhiteSpace(tuKhoa))
            ds = ds.Where(r => r.Where(kv => kv.Key != "MatKhau").Any(kv => kv.Value.Contains(tuKhoa, StringComparison.OrdinalIgnoreCase)));
        var hang = PhanTrang.Cat(ds, trang, 10, out var pt);
        return new BangVM
        {
            Meta = m, Hang = hang, PhanTrang = pt, TuKhoa = tuKhoa,
            NhanKhoaNgoai = m.Truong.Where(t => t.NguonBang != null && m.Cot.Contains(t.Ten))
                .ToDictionary(t => t.Ten, t => BangData.LuaChon(t).GroupBy(x => x.v).ToDictionary(g => g.Key, g => g.First().l))
        };
    }

    public BangFormVM? Form(BangMeta m, string? ma)
    {
        var hang = ma == null ? null : m.Hang.FirstOrDefault(r => m.KhoaCua(r) == ma);
        if (ma != null && hang == null) return null;
        var vm = new BangFormVM
        {
            Meta = m, MaGoc = hang == null ? null : ma, GiaTri = hang == null ? new() : new(hang),
            LuaChon = m.Truong.Where(t => t.LuaChon != null || t.NguonBang != null).ToDictionary(t => t.Ten, BangData.LuaChon)
        };
        if (m.Slug == "thanh-toan" && hang == null)
        {
            // Mỗi đơn hàng chỉ có một phiếu thanh toán (tạo tự động lúc đặt hàng): chỉ chọn được đơn chưa có.
            var daCo = BangData.Rows("thanh-toan").Select(r => r["MaDH"]).ToHashSet();
            vm.LuaChon["MaDH"] = vm.LuaChon["MaDH"].Where(o => !daCo.Contains(o.v)).ToList();
        }
        if (m.Slug == "phieu-bao-hanh" && hang == null)
        {
            // Phiếu bảo hành chỉ lập cho đơn đã giao.
            var daGiao = KhoDuLieu.DonHang.Where(d => d.TrangThai == "Đã giao").Select(d => d.MaDH).ToHashSet();
            vm.LuaChon["MaDH"] = vm.LuaChon["MaDH"].Where(o => daGiao.Contains(o.v)).ToList();
        }
        if (m.Slug == "giao-hang")
        {
            // Phiếu giao hàng: chỉ chọn được đơn đang chờ xử lý và chưa có phiếu (khi sửa thì giữ đơn hiện tại).
            var maHienTai = hang?.GetValueOrDefault("MaDH");
            var canGiao = KhoDuLieu.DonHang.Where(d => d.TrangThai == "Chờ xử lý" && d.VanChuyen == null).Select(d => d.MaDH).ToHashSet();
            vm.LuaChon["MaDH"] = vm.LuaChon["MaDH"].Where(o => canGiao.Contains(o.v) || o.v == maHienTai).ToList();
            if (hang == null)
            {
                vm.GiaTri["TrangThai"] = "Chờ lấy hàng";
                if (vm.LuaChon["MaDH"].Count == 1) vm.GiaTri["MaDH"] = vm.LuaChon["MaDH"][0].v;   // chỉ còn một đơn thì chọn sẵn
            }
        }
        return vm;
    }

    // Lưu một dòng (thêm hoặc sửa). Trả về null nếu thành công, ngược lại là câu báo lỗi.
    public string? Luu(BangMeta m, string? maGoc, IDictionary<string, string> form)
    {
        var id = m.Slug;
        var cu = maGoc == null ? null : m.Hang.FirstOrDefault(r => m.KhoaCua(r) == maGoc);
        if (cu != null && BangData.LyDoKhoa(id, cu) is string khoa) return "Không sửa được: " + khoa + ".";
        var moi = new Dictionary<string, string>();
        foreach (var t in m.Truong)
        {
            var v = form.TryGetValue(t.Ten, out var x) ? x.Trim() : "";
            if (t.CoDinh != null) v = t.CoDinh;
            if (t.Kieu == "password") v = v == "" ? cu?.GetValueOrDefault(t.Ten, "") ?? "" : MatKhau.Bam(v);   // lưu bản băm
            if (t.BatBuoc && !t.TuSinh && v == "") return "Vui lòng nhập: " + t.Nhan;
            if (t.Kieu != "password" && t.Kieu != "select" && BangData.DoDai(m, t.Ten) is int toiDa && v.Length > toiDa) return t.Nhan + " tối đa " + toiDa + " ký tự.";
            if (t.Kieu == "password" && v != "" && v != cu?.GetValueOrDefault(t.Ten) && (form.TryGetValue(t.Ten, out var mk) ? mk : "").Trim().Length < 6) return "Mật khẩu cần có ít nhất 6 ký tự.";
            if (v != "" && t.Kieu == "number")
            {
                if (!decimal.TryParse(v, NumberStyles.Any, CultureInfo.InvariantCulture, out var so)) return t.Nhan + " phải là số.";
                if (so < 0) return t.Nhan + " không được là số âm.";
                if (so == 0 && t.Ten is "SoThang" or "ThuTu") return t.Nhan + " phải lớn hơn 0.";
            }
            if (v != "" && t.Kieu == "date" && !DateTime.TryParse(v, CultureInfo.InvariantCulture, DateTimeStyles.None, out _)) return t.Nhan + " không đúng định dạng ngày.";
            if (v != "" && t.Kieu == "email" && !new System.ComponentModel.DataAnnotations.EmailAddressAttribute().IsValid(v)) return t.Nhan + " không đúng định dạng.";
            if (v != "" && t.Kieu == "tel" && (v.Length != 10 || !v.All(char.IsDigit))) return t.Nhan + " phải gồm đúng 10 chữ số.";
            moi[t.Ten] = v;
        }
        if (id is "khach-hang" or "nhan-vien")
        {
            // Email dùng để đăng nhập nên không được trùng giữa khách hàng và nhân viên.
            bool trung = BangData.Rows("khach-hang").Concat(BangData.Rows("nhan-vien"))
                .Any(r => r != cu && string.Equals(r.GetValueOrDefault("Email"), moi["Email"], StringComparison.OrdinalIgnoreCase));
            if (trung) return "Email " + moi["Email"] + " đã được dùng.";
        }
        if (id == "thanh-toan" && BangData.Rows("thanh-toan").Any(r => r != cu && r["MaDH"] == moi["MaDH"]))
            return "Đơn " + moi["MaDH"] + " đã có phiếu thanh toán (mỗi đơn chỉ có một).";
        if (id == "thanh-toan" && moi["TrangThai"] == "Đã thanh toán" && moi["NgayThanhToan"] == "")
            return "Đã thanh toán thì phải có ngày thanh toán.";
        if (id == "phieu-bao-hanh")
        {
            if (cu != null && (cu["MaSP"] != moi["MaSP"] || cu["MaDH"] != moi["MaDH"]))
                return "Không đổi sản phẩm / đơn hàng của phiếu bảo hành đã lập (xóa phiếu sai rồi lập phiếu mới).";
            var dh = KhoDuLieu.DonHang.FirstOrDefault(d => d.MaDH == moi["MaDH"]);
            if (dh == null || dh.TrangThai != "Đã giao") return "Chỉ lập phiếu bảo hành cho đơn hàng đã giao.";
            var dong = dh.Items.FirstOrDefault(i => i.MaSP == moi["MaSP"]);
            if (dong == null) return "Sản phẩm " + moi["MaSP"] + " không có trong đơn hàng " + moi["MaDH"] + ".";
            var soPhieu = BangData.Rows("phieu-bao-hanh").Count(r => r != cu && r["MaDH"] == moi["MaDH"] && r["MaSP"] == moi["MaSP"]);
            if (soPhieu >= dong.SoLuong) return $"Đơn {moi["MaDH"]} mua {dong.SoLuong} sản phẩm {moi["MaSP"]} và đã có đủ {soPhieu} phiếu bảo hành.";
        }
        if (id == "chi-tiet-bao-hanh")
        {
            if (cu != null && cu["MaPBH"] != moi["MaPBH"]) return "Không chuyển chi tiết bảo hành sang phiếu khác.";
            var maSP = BangData.Rows("phieu-bao-hanh").FirstOrDefault(r => r["MaPBH"] == moi["MaPBH"])?.GetValueOrDefault("MaSP");
            if (!BangData.Rows("chinh-sach-bao-hanh").Any(r => r["MaSP"] == maSP && r["MaTP"] == moi["MaTP"]))
                return "Thành phần này không có trong chính sách bảo hành của sản phẩm " + maSP + ".";
        }
        // Tên dùng để chọn ở form sản phẩm / bộ lọc nên không được trùng.
        var cotTen = id switch { "danh-muc" => "TenDM", "nhom-san-pham" => "TenNhom", "thuong-hieu" => "TenTH", "nuoc-san-xuat" => "TenNSX", "thanh-phan" => "TenTP", "thong-so" => "TenTS", _ => null };
        if (cotTen != null && m.Hang.Any(r => r != cu && string.Equals(r.GetValueOrDefault(cotTen)?.Trim(), moi[cotTen], StringComparison.OrdinalIgnoreCase)))
            return m.Lay(cotTen)!.Nhan + " \"" + moi[cotTen] + "\" đã có.";
        if (id == "chi-tiet-bao-hanh")
        {
            var pbh = BangData.Rows("phieu-bao-hanh").FirstOrDefault(r => r["MaPBH"] == moi["MaPBH"]);
            if (moi["NgayKT"] == "") moi["NgayKT"] = BangData.TinhNgayKT(pbh?.GetValueOrDefault("MaSP"), moi["MaTP"], pbh?.GetValueOrDefault("NgayBD"));
        }
        if (KiemTraNgay(id, moi) is string loiNgay) return loiNgay;
        if (id == "sua-chua")
        {
            // Nhận máy trong hạn bảo hành của thành phần thì miễn phí, hết hạn mới tính phí.
            var ct = BangData.Rows("chi-tiet-bao-hanh").FirstOrDefault(r => r["MaCTBH"] == moi["MaCTBH"]);
            if (ct != null && DateTime.TryParse(moi["NgayNhan"], CultureInfo.InvariantCulture, DateTimeStyles.None, out var nn)
                && DateTime.TryParse(ct.GetValueOrDefault("NgayKT"), CultureInfo.InvariantCulture, DateTimeStyles.None, out var kt) && nn.Date <= kt.Date) moi["ChiPhi"] = "0";
            else if (moi["ChiPhi"] == "") moi["ChiPhi"] = "0";
        }
        try
        {
            if (cu == null)
            {
                if (!m.Truong.Any(t => t.TuSinh) && m.Hang.Any(r => m.KhoaCua(r) == m.KhoaCua(moi))) return "Mã " + m.KhoaCua(moi) + " đã tồn tại.";
                Db.GiaoDich(g =>
                {
                    BangData.Them(m, moi, g);
                    if (id == "phieu-bao-hanh") BangData.TaoChiTietBaoHanh(g, moi["MaPBH"], moi["MaSP"], moi["NgayBD"]);   // tự tạo chi tiết theo chính sách
                });
            }
            else Db.GiaoDich(g =>
            {
                BangData.CapNhat(m, maGoc!, moi, g);
                // Đổi ngày bắt đầu của phiếu bảo hành: tính lại ngày hết hạn từng thành phần theo chính sách.
                if (id == "phieu-bao-hanh")
                    g.Chay(@"UPDATE c SET NgayKT = DATEADD(MONTH, cs.SoThang, p.NgayBD)
                             FROM ChiTietBaoHanh c JOIN PhieuBaoHanh p ON p.MaPBH = c.MaPBH
                             JOIN ChinhSachBaoHanh cs ON cs.MaSP = p.MaSP AND cs.MaTP = c.MaTP
                             WHERE p.MaPBH = @p0", moi["MaPBH"]);
            });
        }
        catch (SqlException ex) { return "Không lưu được " + m.TenDon + ": " + Db.LoiDeHieu(ex) + "."; }
        return null;
    }

    // Kiểm tra thứ tự ngày theo quy trình: ngày đặt hàng ≤ ngày giao / thanh toán / bắt đầu bảo hành ≤ ngày nhận sửa chữa;
    // các việc đã xảy ra (thanh toán, giao xong, bắt đầu bảo hành, nhận sửa chữa) không được ở tương lai.
    private static string? KiemTraNgay(string id, Dictionary<string, string> moi)
    {
        static DateTime? Ngay(string? v) => DateTime.TryParse(v, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d) ? d.Date : null;
        static string D(DateTime d) => d.ToString("dd/MM/yyyy");
        var homNay = DateTime.Today;
        DateTime? NgayDat(string? maDH) => KhoDuLieu.DonHang.FirstOrDefault(d => d.MaDH == maDH)?.NgayDat.Date;

        switch (id)
        {
            case "phieu-bao-hanh":
            {
                var bd = Ngay(moi["NgayBD"]); var dat = NgayDat(moi["MaDH"]);
                if (bd == null) return null;
                if (dat != null && bd < dat) return $"Ngày bắt đầu bảo hành không được trước ngày đặt hàng ({D(dat.Value)}).";
                if (bd > homNay) return "Ngày bắt đầu bảo hành không được sau hôm nay.";
                break;
            }
            case "thanh-toan":
            {
                var tt = Ngay(moi["NgayThanhToan"]); var dat = NgayDat(moi["MaDH"]);
                if (tt == null) return null;
                if (dat != null && tt < dat) return $"Ngày thanh toán không được trước ngày đặt hàng ({D(dat.Value)}).";
                if (tt > homNay) return "Ngày thanh toán không được sau hôm nay.";
                break;
            }
            case "giao-hang":
            {
                var gh = Ngay(moi["NgayGiao"]); var dat = NgayDat(moi["MaDH"]);
                if (gh == null) return null;
                if (dat != null && gh < dat) return $"Ngày giao không được trước ngày đặt hàng ({D(dat.Value)}).";
                if (moi["TrangThai"] == "Đã giao" && gh > homNay) return "Đơn đã giao thì ngày giao không được sau hôm nay.";
                break;
            }
            case "chi-tiet-bao-hanh":
            {
                var pbh = BangData.Rows("phieu-bao-hanh").FirstOrDefault(r => r["MaPBH"] == moi["MaPBH"]);
                var kt = Ngay(moi["NgayKT"]); var bd = Ngay(pbh?.GetValueOrDefault("NgayBD"));
                if (kt != null && bd != null && kt <= bd) return $"Ngày kết thúc bảo hành phải sau ngày bắt đầu của phiếu ({D(bd.Value)}).";
                break;
            }
            case "sua-chua":
            {
                var nn = Ngay(moi["NgayNhan"]);
                var ct = BangData.Rows("chi-tiet-bao-hanh").FirstOrDefault(r => r["MaCTBH"] == moi["MaCTBH"]);
                var pbh = ct == null ? null : BangData.Rows("phieu-bao-hanh").FirstOrDefault(r => r["MaPBH"] == ct["MaPBH"]);
                var bd = Ngay(pbh?.GetValueOrDefault("NgayBD"));
                if (nn == null) return null;
                if (bd != null && nn < bd) return $"Ngày nhận sửa chữa không được trước ngày bắt đầu bảo hành ({D(bd.Value)}).";
                if (nn > homNay) return "Ngày nhận sửa chữa không được sau hôm nay.";
                break;
            }
        }
        return null;
    }

    // Xóa một dòng (kiểm tra ràng buộc trước). Trả về câu thông báo.
    public string Xoa(BangMeta m, string ma)
    {
        var r = m.Hang.FirstOrDefault(x => m.KhoaCua(x) == ma);
        if (r == null) return "Không tìm thấy " + m.TenDon + " " + ma + ".";
        var lyDo = BangData.LyDoKhoa(m.Slug, r) ?? BangData.DangDuocDung(m.Slug, r);
        if (lyDo != null) return "Không xóa được " + m.TenDon + " " + ma + ": " + lyDo + ".";
        try
        {
            Db.GiaoDich(g =>
            {
                if (m.Slug == "phieu-bao-hanh") g.Chay("DELETE FROM ChiTietBaoHanh WHERE MaPBH = @p0", ma);
                var where = string.Join(" AND ", m.CotKhoa.Select((k, i) => $"{k} = @p{i}"));
                g.Chay($"DELETE FROM {m.BangSql} WHERE {where}", m.CotKhoa.Length == 1 ? new object?[] { ma } : ma.Split('|'));
            });
            return "Đã xóa " + m.TenDon + " " + ma;
        }
        catch (SqlException ex) { return "Không xóa được " + m.TenDon + " " + ma + ": " + Db.LoiDeHieu(ex) + "."; }
    }
}
