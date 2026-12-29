/* =====================================================================
   CSDL: DienGiaDung  —  Website quản lý mặt hàng Điện Gia Dụng
   Sinh theo mô hình CDM PowerDesigner "DienGiaDung.cdm" (12/2026)
   Hệ quản trị: Microsoft SQL Server 2019/2022 (chạy được trên SSMS)

   Quy ước kiểu dữ liệu từ CDM:
     VA(n)   -> VARCHAR(n)        VMBT(n) -> NVARCHAR(n) (có dấu tiếng Việt)
     DC18,0  -> DECIMAL(18,0)     I       -> INT
     DT      -> DATETIME          BL      -> BIT
     NO (Serial) -> INT IDENTITY(1,1)

   20 bảng = 16 thực thể + 4 kết hợp có thuộc tính
   (ChiTietDonHang, ChinhSachBaoHanh, GiaTriThongSo, NhomThongSo).
   Các kết hợp 1-n còn lại trở thành khóa ngoại.
   ===================================================================== */

USE master;
GO
IF DB_ID(N'DienGiaDung') IS NOT NULL
BEGIN
    ALTER DATABASE DienGiaDung SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DienGiaDung;
END
GO
CREATE DATABASE DienGiaDung COLLATE Vietnamese_CI_AS;
GO
USE DienGiaDung;
GO

/* ===================== 1. DANH MỤC SẢN PHẨM ===================== */

CREATE TABLE DanhMuc (
    MaDM        VARCHAR(10)    NOT NULL,
    TenDM       NVARCHAR(100)  NOT NULL,
    MoTa        NVARCHAR(255)  NULL,
    CONSTRAINT PK_DanhMuc PRIMARY KEY (MaDM)
);

-- Kết hợp CHUA: NhomSanPham (1,1) thuộc DanhMuc (0,n)
CREATE TABLE NhomSanPham (
    MaNhom      VARCHAR(10)    NOT NULL,
    MaDM        VARCHAR(10)    NOT NULL,
    TenNhom     NVARCHAR(100)  NOT NULL,
    MoTa        NVARCHAR(255)  NULL,
    CONSTRAINT PK_NhomSanPham PRIMARY KEY (MaNhom),
    CONSTRAINT FK_NhomSanPham_DanhMuc FOREIGN KEY (MaDM) REFERENCES DanhMuc(MaDM)
);

CREATE TABLE ThuongHieu (
    MaTH        VARCHAR(10)    NOT NULL,
    TenTH       NVARCHAR(100)  NOT NULL,
    MoTa        NVARCHAR(255)  NULL,
    CONSTRAINT PK_ThuongHieu PRIMARY KEY (MaTH)
);

CREATE TABLE NuocSanXuat (
    MaNSX       VARCHAR(10)    NOT NULL,
    TenNSX      NVARCHAR(100)  NOT NULL,
    CONSTRAINT PK_NuocSanXuat PRIMARY KEY (MaNSX)
);

-- Kết hợp GOM / CUNGCAP / SANXUAT: SanPham (1,1) — Nhóm, Thương hiệu, Nước SX (0,n)
CREATE TABLE SanPham (
    MaSP        VARCHAR(10)    NOT NULL,
    MaNhom      VARCHAR(10)    NOT NULL,
    MaTH        VARCHAR(10)    NOT NULL,
    MaNSX       VARCHAR(10)    NOT NULL,
    TenSP       NVARCHAR(200)  NOT NULL,
    MoTa        NVARCHAR(255)  NULL,
    HinhAnh     VARCHAR(255)   NULL,
    GiaBan      DECIMAL(18,0)  NOT NULL,
    SoLuongTon  INT            NOT NULL CONSTRAINT DF_SanPham_SoLuongTon DEFAULT 0,
    TrangThai   NVARCHAR(30)   NOT NULL CONSTRAINT DF_SanPham_TrangThai DEFAULT N'Đang bán',
    CONSTRAINT PK_SanPham PRIMARY KEY (MaSP),
    CONSTRAINT FK_SanPham_NhomSanPham FOREIGN KEY (MaNhom) REFERENCES NhomSanPham(MaNhom),
    CONSTRAINT FK_SanPham_ThuongHieu  FOREIGN KEY (MaTH)   REFERENCES ThuongHieu(MaTH),
    CONSTRAINT FK_SanPham_NuocSanXuat FOREIGN KEY (MaNSX)  REFERENCES NuocSanXuat(MaNSX),
    CONSTRAINT CK_SanPham_GiaBan     CHECK (GiaBan >= 0),
    CONSTRAINT CK_SanPham_SoLuongTon CHECK (SoLuongTon >= 0),
    CONSTRAINT CK_SanPham_TrangThai  CHECK (TrangThai IN (N'Đang bán', N'Hết hàng', N'Ngừng bán'))
);

/* ===================== 2. THÔNG SỐ KỸ THUẬT ===================== */

CREATE TABLE ThongSo (
    MaTS        VARCHAR(10)    NOT NULL,
    TenTS       NVARCHAR(100)  NOT NULL,
    DonVi       NVARCHAR(30)   NULL,
    KieuDuLieu  NVARCHAR(20)   NULL,
    CONSTRAINT PK_ThongSo PRIMARY KEY (MaTS),
    CONSTRAINT CK_ThongSo_KieuDuLieu CHECK (KieuDuLieu IS NULL OR KieuDuLieu IN (N'Chuỗi', N'Số'))
);

-- Kết hợp NhomThongSo (NhomSanPham 0,n — ThongSo 0,n): nhóm SP dùng những thông số nào
CREATE TABLE NhomThongSo (
    MaNhom      VARCHAR(10)    NOT NULL,
    MaTS        VARCHAR(10)    NOT NULL,
    BatBuoc     BIT            NOT NULL CONSTRAINT DF_NhomThongSo_BatBuoc DEFAULT 0,
    ThuTu       INT            NULL,
    CONSTRAINT PK_NhomThongSo PRIMARY KEY (MaNhom, MaTS),
    CONSTRAINT FK_NhomThongSo_NhomSanPham FOREIGN KEY (MaNhom) REFERENCES NhomSanPham(MaNhom),
    CONSTRAINT FK_NhomThongSo_ThongSo     FOREIGN KEY (MaTS)   REFERENCES ThongSo(MaTS),
    CONSTRAINT CK_NhomThongSo_ThuTu CHECK (ThuTu IS NULL OR ThuTu > 0)
);

-- Kết hợp GiaTriThongSo (SanPham 0,n — ThongSo 0,n): giá trị thông số của từng sản phẩm
CREATE TABLE GiaTriThongSo (
    MaSP        VARCHAR(10)    NOT NULL,
    MaTS        VARCHAR(10)    NOT NULL,
    GiaTri      NVARCHAR(255)  NOT NULL,
    CONSTRAINT PK_GiaTriThongSo PRIMARY KEY (MaSP, MaTS),
    CONSTRAINT FK_GiaTriThongSo_SanPham FOREIGN KEY (MaSP) REFERENCES SanPham(MaSP) ON DELETE CASCADE,
    CONSTRAINT FK_GiaTriThongSo_ThongSo FOREIGN KEY (MaTS) REFERENCES ThongSo(MaTS)
);

/* ===================== 3. NGƯỜI DÙNG ===================== */

CREATE TABLE KhachHang (
    MaKH        VARCHAR(10)    NOT NULL,
    HoTen       NVARCHAR(100)  NULL,
    Email       VARCHAR(100)   NOT NULL,
    SDT         VARCHAR(10)    NULL,
    MatKhau     VARCHAR(255)   NOT NULL,
    CONSTRAINT PK_KhachHang PRIMARY KEY (MaKH),
    CONSTRAINT AK_Email_KhachHang UNIQUE (Email),
    CONSTRAINT CK_KhachHang_Email CHECK (Email LIKE '%_@_%._%'),
    CONSTRAINT CK_KhachHang_SDT   CHECK (SDT IS NULL OR (LEN(SDT) = 10 AND SDT NOT LIKE '%[^0-9]%'))
);

CREATE TABLE NhanVien (
    MaNV        VARCHAR(10)    NOT NULL,
    HoTen       NVARCHAR(100)  NOT NULL,
    Email       VARCHAR(100)   NOT NULL,
    MatKhau     VARCHAR(255)   NOT NULL,
    VaiTro      NVARCHAR(30)   NOT NULL CONSTRAINT DF_NhanVien_VaiTro DEFAULT N'NhanVien',
    CONSTRAINT PK_NhanVien PRIMARY KEY (MaNV),
    CONSTRAINT CK_NhanVien_Email  CHECK (Email LIKE '%_@_%._%'),
    CONSTRAINT CK_NhanVien_VaiTro CHECK (VaiTro IN (N'Admin', N'NhanVien'))
);

-- Kết hợp CODIACHI: DiaChiGiaoHang (1,1) — KhachHang (0,n)
CREATE TABLE DiaChiGiaoHang (
    MaDC         INT IDENTITY(1,1) NOT NULL,
    MaKH         VARCHAR(10)    NOT NULL,
    TenNguoiNhan NVARCHAR(100)  NOT NULL,
    SDTNhan      VARCHAR(10)    NOT NULL,
    DiaChi       NVARCHAR(255)  NOT NULL,
    CONSTRAINT PK_DiaChiGiaoHang PRIMARY KEY (MaDC),
    CONSTRAINT FK_DiaChiGiaoHang_KhachHang FOREIGN KEY (MaKH) REFERENCES KhachHang(MaKH),
    CONSTRAINT CK_DiaChiGiaoHang_SDTNhan CHECK (LEN(SDTNhan) = 10 AND SDTNhan NOT LIKE '%[^0-9]%')
);

/* ===================== 4. ĐƠN HÀNG ===================== */

-- DAT: DonHang (1,1) — KhachHang (0,n)
-- GIAODEN: DonHang (1,1) — DiaChiGiaoHang (0,n)
-- XULY: DonHang (0,1) — NhanVien (0,n)  => MaNV cho phép NULL (đơn chưa xử lý)
CREATE TABLE DonHang (
    MaDH        VARCHAR(15)    NOT NULL,
    MaKH        VARCHAR(10)    NOT NULL,
    MaDC        INT            NOT NULL,
    MaNV        VARCHAR(10)    NULL,
    NgayDat     DATETIME       NOT NULL CONSTRAINT DF_DonHang_NgayDat DEFAULT GETDATE(),
    TongTien    DECIMAL(18,0)  NOT NULL CONSTRAINT DF_DonHang_TongTien DEFAULT 0,
    TrangThai   NVARCHAR(30)   NOT NULL CONSTRAINT DF_DonHang_TrangThai DEFAULT N'Chờ xử lý',
    CONSTRAINT PK_DonHang PRIMARY KEY (MaDH),
    CONSTRAINT FK_DonHang_KhachHang      FOREIGN KEY (MaKH) REFERENCES KhachHang(MaKH),
    CONSTRAINT FK_DonHang_DiaChiGiaoHang FOREIGN KEY (MaDC) REFERENCES DiaChiGiaoHang(MaDC),
    CONSTRAINT FK_DonHang_NhanVien       FOREIGN KEY (MaNV) REFERENCES NhanVien(MaNV),
    CONSTRAINT CK_DonHang_TongTien  CHECK (TongTien >= 0),
    CONSTRAINT CK_DonHang_TrangThai CHECK (TrangThai IN (N'Chờ xử lý', N'Đang giao', N'Đã giao', N'Đã hủy'))
);

-- Kết hợp ChiTietDonHang (DonHang 1,n — SanPham 0,n)
CREATE TABLE ChiTietDonHang (
    MaDH        VARCHAR(15)    NOT NULL,
    MaSP        VARCHAR(10)    NOT NULL,
    SoLuong     INT            NOT NULL,
    DonGia      DECIMAL(18,0)  NOT NULL,
    CONSTRAINT PK_ChiTietDonHang PRIMARY KEY (MaDH, MaSP),
    CONSTRAINT FK_ChiTietDonHang_DonHang FOREIGN KEY (MaDH) REFERENCES DonHang(MaDH) ON DELETE CASCADE,
    CONSTRAINT FK_ChiTietDonHang_SanPham FOREIGN KEY (MaSP) REFERENCES SanPham(MaSP),
    CONSTRAINT CK_ChiTietDonHang_SoLuong CHECK (SoLuong > 0),
    CONSTRAINT CK_ChiTietDonHang_DonGia  CHECK (DonGia >= 0)
);

-- THANHTOAN: ThanhToanDonHang (1,1) — DonHang (0,n)
CREATE TABLE ThanhToanDonHang (
    MaTT          INT IDENTITY(1,1) NOT NULL,
    MaDH          VARCHAR(15)    NOT NULL,
    SoTien        DECIMAL(18,0)  NOT NULL,
    NgayThanhToan DATETIME       NULL,
    PhuongThuc    NVARCHAR(30)   NOT NULL,
    TrangThai     NVARCHAR(30)   NOT NULL CONSTRAINT DF_ThanhToan_TrangThai DEFAULT N'Chưa thanh toán',
    CONSTRAINT PK_ThanhToanDonHang PRIMARY KEY (MaTT),
    CONSTRAINT FK_ThanhToanDonHang_DonHang FOREIGN KEY (MaDH) REFERENCES DonHang(MaDH),
    CONSTRAINT CK_ThanhToan_SoTien     CHECK (SoTien >= 0),
    CONSTRAINT CK_ThanhToan_PhuongThuc CHECK (PhuongThuc = N'COD'),
    CONSTRAINT CK_ThanhToan_TrangThai  CHECK (TrangThai IN (N'Chưa thanh toán', N'Đã thanh toán')),
    -- Đã thanh toán thì phải có ngày thanh toán
    CONSTRAINT CK_ThanhToan_Ngay CHECK (TrangThai <> N'Đã thanh toán' OR NgayThanhToan IS NOT NULL)
);

-- GIAO: GiaoHang (1,1) — DonHang (0,1)  => mỗi đơn có tối đa 1 phiếu giao (UNIQUE MaDH)
CREATE TABLE GiaoHang (
    MaGH           INT IDENTITY(1,1) NOT NULL,
    MaDH           VARCHAR(15)    NOT NULL,
    DonViVanChuyen NVARCHAR(100)  NOT NULL,
    NgayGiao       DATETIME       NULL,
    TrangThai      NVARCHAR(30)   NOT NULL CONSTRAINT DF_GiaoHang_TrangThai DEFAULT N'Chờ lấy hàng',
    CONSTRAINT PK_GiaoHang PRIMARY KEY (MaGH),
    CONSTRAINT FK_GiaoHang_DonHang FOREIGN KEY (MaDH) REFERENCES DonHang(MaDH),
    CONSTRAINT UQ_GiaoHang_MaDH UNIQUE (MaDH),
    CONSTRAINT CK_GiaoHang_TrangThai CHECK (TrangThai IN (N'Chờ lấy hàng', N'Đang giao', N'Đã giao', N'Giao thất bại'))
);

/* ===================== 5. BẢO HÀNH THEO THÀNH PHẦN ===================== */

CREATE TABLE ThanhPhan (
    MaTP        VARCHAR(10)    NOT NULL,
    TenTP       NVARCHAR(100)  NOT NULL,
    CONSTRAINT PK_ThanhPhan PRIMARY KEY (MaTP)
);

-- Kết hợp ChinhSachBaoHanh (SanPham 0,n — ThanhPhan 0,n)
CREATE TABLE ChinhSachBaoHanh (
    MaSP        VARCHAR(10)    NOT NULL,
    MaTP        VARCHAR(10)    NOT NULL,
    SoThang     INT            NOT NULL,
    DieuKien    NVARCHAR(255)  NULL,
    CONSTRAINT PK_ChinhSachBaoHanh PRIMARY KEY (MaSP, MaTP),
    CONSTRAINT FK_ChinhSachBaoHanh_SanPham   FOREIGN KEY (MaSP) REFERENCES SanPham(MaSP) ON DELETE CASCADE,
    CONSTRAINT FK_ChinhSachBaoHanh_ThanhPhan FOREIGN KEY (MaTP) REFERENCES ThanhPhan(MaTP),
    CONSTRAINT CK_ChinhSachBaoHanh_SoThang CHECK (SoThang > 0)
);

-- BAOHANHCHO: PhieuBaoHanh (1,1) — SanPham (0,n)
-- PHATHANH:   PhieuBaoHanh (1,1) — DonHang (0,n)
CREATE TABLE PhieuBaoHanh (
    MaPBH       VARCHAR(15)    NOT NULL,
    MaSP        VARCHAR(10)    NOT NULL,
    MaDH        VARCHAR(15)    NOT NULL,
    NgayBD      DATETIME       NOT NULL,
    CONSTRAINT PK_PhieuBaoHanh PRIMARY KEY (MaPBH),
    CONSTRAINT FK_PhieuBaoHanh_SanPham FOREIGN KEY (MaSP) REFERENCES SanPham(MaSP),
    CONSTRAINT FK_PhieuBaoHanh_DonHang FOREIGN KEY (MaDH) REFERENCES DonHang(MaDH),
    -- Sản phẩm của phiếu phải nằm trong đơn hàng phát hành phiếu
    CONSTRAINT FK_PhieuBaoHanh_ChiTietDonHang FOREIGN KEY (MaDH, MaSP) REFERENCES ChiTietDonHang(MaDH, MaSP)
);

-- GOMCHITIET:       ChiTietBaoHanh (1,1) — PhieuBaoHanh (1,n)
-- BAOHANHTHANHPHAN: ChiTietBaoHanh (1,1) — ThanhPhan (0,n)
CREATE TABLE ChiTietBaoHanh (
    MaCTBH      VARCHAR(20)    NOT NULL,
    MaPBH       VARCHAR(15)    NOT NULL,
    MaTP        VARCHAR(10)    NOT NULL,
    NgayKT      DATETIME       NOT NULL,
    CONSTRAINT PK_ChiTietBaoHanh PRIMARY KEY (MaCTBH),
    CONSTRAINT FK_ChiTietBaoHanh_PhieuBaoHanh FOREIGN KEY (MaPBH) REFERENCES PhieuBaoHanh(MaPBH),
    CONSTRAINT FK_ChiTietBaoHanh_ThanhPhan    FOREIGN KEY (MaTP)  REFERENCES ThanhPhan(MaTP),
    CONSTRAINT UQ_ChiTietBaoHanh_PBH_TP UNIQUE (MaPBH, MaTP)   -- mỗi thành phần 1 dòng / phiếu
);

-- COSUACHUA: SuaChua (1,1) — ChiTietBaoHanh (0,n)
-- TIEPNHAN:  SuaChua (1,1) — NhanVien (0,n)
CREATE TABLE SuaChua (
    MaSuaChua   VARCHAR(20)     NOT NULL,
    MaCTBH      VARCHAR(20)     NOT NULL,
    MaNV        VARCHAR(10)     NOT NULL,
    NgayNhan    DATETIME        NOT NULL CONSTRAINT DF_SuaChua_NgayNhan DEFAULT GETDATE(),
    MoTaLoi     NVARCHAR(2000)  NOT NULL,
    ChiPhi      DECIMAL(18,0)   NULL,
    TrangThai   NVARCHAR(30)    NOT NULL CONSTRAINT DF_SuaChua_TrangThai DEFAULT N'Đã tiếp nhận',
    CONSTRAINT PK_SuaChua PRIMARY KEY (MaSuaChua),
    CONSTRAINT FK_SuaChua_ChiTietBaoHanh FOREIGN KEY (MaCTBH) REFERENCES ChiTietBaoHanh(MaCTBH),
    CONSTRAINT FK_SuaChua_NhanVien       FOREIGN KEY (MaNV)   REFERENCES NhanVien(MaNV),
    CONSTRAINT CK_SuaChua_ChiPhi    CHECK (ChiPhi IS NULL OR ChiPhi >= 0),
    CONSTRAINT CK_SuaChua_TrangThai CHECK (TrangThai IN (N'Đã tiếp nhận', N'Đang sửa chữa', N'Đã sửa xong', N'Đã trả khách'))
);
GO

/* ===================== 6. CHỈ MỤC CHO KHÓA NGOẠI HAY TRA CỨU ===================== */
CREATE INDEX IX_SanPham_MaNhom          ON SanPham(MaNhom);
CREATE INDEX IX_DonHang_MaKH            ON DonHang(MaKH);
CREATE INDEX IX_DonHang_NgayDat         ON DonHang(NgayDat);
CREATE INDEX IX_DiaChiGiaoHang_MaKH     ON DiaChiGiaoHang(MaKH);
CREATE INDEX IX_ThanhToanDonHang_MaDH   ON ThanhToanDonHang(MaDH);
CREATE INDEX IX_PhieuBaoHanh_MaDH       ON PhieuBaoHanh(MaDH);
CREATE INDEX IX_SuaChua_MaCTBH          ON SuaChua(MaCTBH);
GO

/* ===================== 7. TRIGGER GIỮ DỮ LIỆU NHẤT QUÁN ===================== */

-- Địa chỉ giao của đơn phải thuộc chính khách hàng đặt đơn
CREATE TRIGGER trg_DonHang_KiemTraDiaChi ON DonHang
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN DiaChiGiaoHang dc ON dc.MaDC = i.MaDC
               WHERE dc.MaKH <> i.MaKH)
    BEGIN
        RAISERROR (N'Địa chỉ giao hàng không thuộc khách hàng của đơn.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END
GO

-- TongTien của đơn = tổng SoLuong * DonGia (tự cập nhật khi thêm/sửa/xóa chi tiết)
CREATE TRIGGER trg_ChiTietDonHang_TongTien ON ChiTietDonHang
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dh
    SET TongTien = ISNULL((SELECT SUM(ct.SoLuong * ct.DonGia) FROM ChiTietDonHang ct WHERE ct.MaDH = dh.MaDH), 0)
    FROM DonHang dh
    WHERE dh.MaDH IN (SELECT MaDH FROM inserted UNION SELECT MaDH FROM deleted);
END
GO

-- Email đăng nhập không được trùng giữa NhanVien và KhachHang (vì dùng chung 1 form đăng nhập)
CREATE TRIGGER trg_KhachHang_EmailKhongTrungNV ON KhachHang
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN NhanVien nv ON nv.Email = i.Email)
    BEGIN
        RAISERROR (N'Email đã được dùng cho tài khoản nhân viên.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END
GO

CREATE TRIGGER trg_NhanVien_EmailKhongTrung ON NhanVien
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN KhachHang kh ON kh.Email = i.Email)
       OR EXISTS (SELECT Email FROM NhanVien GROUP BY Email HAVING COUNT(*) > 1)
    BEGIN
        RAISERROR (N'Email nhân viên bị trùng.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END
GO

/* ===================== 8. DỮ LIỆU MẪU (khớp sản phẩm thật từ fptshop.com.vn) ===================== */
SET NOCOUNT ON;

-- ===== DanhMuc =====
INSERT INTO DanhMuc (MaDM, TenDM, MoTa) VALUES
  ('DM01', N'Nhà bếp', N'Thiết bị nấu nướng, chế biến thực phẩm'),
  ('DM02', N'Điện lạnh', N'Tủ lạnh, tủ đông bảo quản thực phẩm'),
  ('DM03', N'Giặt ủi & vệ sinh', N'Máy giặt, bàn ủi, máy hút bụi'),
  ('DM04', N'Làm mát & lọc khí', N'Quạt, điều hòa, máy lọc không khí');

-- ===== NhomSanPham =====
INSERT INTO NhomSanPham (MaNhom, MaDM, TenNhom, MoTa) VALUES
  ('NH01', 'DM01', N'Nồi cơm điện', N'Nồi cơm điện cơ, điện tử và cao tần cho gia đình, nấu cơm ngon và giữ ấm lâu.'),
  ('NH02', 'DM01', N'Bếp từ', N'Bếp từ đơn, bếp từ đôi và bếp lắp âm, nấu nhanh, an toàn và tiết kiệm điện.'),
  ('NH03', 'DM01', N'Nồi chiên không dầu', N'Nồi chiên không dầu nhiều dung tích, chiên nướng giòn ngon với rất ít dầu mỡ.'),
  ('NH04', 'DM01', N'Máy xay sinh tố', N'Máy xay sinh tố nhiều cối, xay sinh tố, thịt, hạt và gia vị cho căn bếp gia đình.'),
  ('NH05', 'DM02', N'Tủ lạnh', N'Tủ lạnh ngăn đá trên, nhiều cửa và side by side, phần lớn dùng công nghệ Inverter tiết kiệm điện.'),
  ('NH06', 'DM02', N'Tủ đông', N'Tủ đông dạng nằm và dạng đứng, có loại Inverter và không Inverter, trữ đông thực phẩm số lượng lớn.'),
  ('NH07', 'DM03', N'Máy giặt', N'Máy giặt cửa trước và cửa trên, động cơ Inverter, giặt sạch và êm.'),
  ('NH08', 'DM03', N'Bàn ủi', N'Bàn ủi hơi nước cầm tay, để bàn và dạng đứng, làm phẳng quần áo nhanh.'),
  ('NH09', 'DM03', N'Máy hút bụi', N'Máy hút bụi dạng hộp, cầm tay và không dây cho việc vệ sinh nhà cửa.'),
  ('NH10', 'DM04', N'Quạt', N'Quạt đứng từ 5 đến 9 cánh, có dòng động cơ DC inverter tiết kiệm điện và quạt thông minh.'),
  ('NH11', 'DM04', N'Máy lọc không khí', N'Máy lọc không khí với bộ lọc HEPA, loại bỏ bụi mịn và mùi hôi trong phòng.'),
  ('NH12', 'DM04', N'Máy lạnh', N'Máy lạnh treo tường Inverter với nhiều công suất, phù hợp nhiều diện tích phòng.');

-- ===== ThuongHieu =====
INSERT INTO ThuongHieu (MaTH, TenTH, MoTa) VALUES
  ('TH01', N'Cuckoo', NULL),
  ('TH02', N'Toshiba', NULL),
  ('TH03', N'Sunhouse', NULL),
  ('TH04', N'Hafele', NULL),
  ('TH05', N'Sharp', NULL),
  ('TH06', N'Kangaroo', NULL),
  ('TH07', N'Goldsun', NULL),
  ('TH08', N'LG', NULL),
  ('TH09', N'Aqua', NULL),
  ('TH10', N'Casper', NULL),
  ('TH11', N'Hòa Phát', NULL),
  ('TH12', N'Panasonic', NULL),
  ('TH13', N'Philips', NULL),
  ('TH14', N'Samsung', NULL),
  ('TH15', N'Dreame', NULL),
  ('TH16', N'Xiaomi', NULL),
  ('TH17', N'Comfee', NULL);

INSERT INTO ThuongHieu (MaTH, TenTH, MoTa) VALUES
  ('TH18', N'Magic', NULL),
  ('TH19', N'Electrolux', NULL),
  ('TH20', N'Mova', NULL),
  ('TH21', N'Asia', NULL),
  ('TH22', N'Levoit', NULL),
  ('TH23', N'Lumias', NULL),
  ('TH24', N'Daikin', NULL);

-- ===== NuocSanXuat =====
-- Nước sản xuất thật của từng sản phẩm (FPT Shop không ghi nên tra theo model ở meta.vn / dienmaycholon.com, mục "Sản xuất tại").
INSERT INTO NuocSanXuat (MaNSX, TenNSX) VALUES
  ('HQ', N'Hàn Quốc'),
  ('ID', N'Indonesia'),
  ('MY', N'Malaysia'),
  ('TL', N'Thái Lan'),
  ('TQ', N'Trung Quốc'),
  ('VN', N'Việt Nam');

-- ===== SanPham =====
-- 100 sản phẩm thật lấy từ fptshop.com.vn (SP001–SP050 ngày 11/12/2026, SP051–SP100 ngày 16/12/2026) (tên, giá bán, bảo hành, thông số, ảnh) ngày 11/12/2026. Tồn kho là số liệu của cửa hàng.
INSERT INTO SanPham (MaSP, MaNhom, MaTH, MaNSX, TenSP, MoTa, HinhAnh, GiaBan, SoLuongTon, TrangThai) VALUES
  ('SP001', 'NH01', 'TH01', 'TQ', N'Nồi cơm điện Cuckoo 1.8 lít CR-1020F', N'Nồi cơm điện tử dung tích 1.8 lít, phù hợp cho 4–6 người, có lòng nồi phủ men chống dính và bảng điều khiển cảm ứng.', 'sp001-noi-com-dien-cuckoo-1-8-lit-cr-1020f.jpg', 1990000, 15, N'Đang bán'),
  ('SP002', 'NH01', 'TH01', 'HQ', N'Nồi cơm điện tử Cuckoo 1.8 lít CRP-PK1000S/BKCGVNCV', N'Nồi cơm điện tử 1.8 lít với bảng điều khiển cảm ứng, 14 chức năng nấu và chế độ tự vệ sinh bằng hơi nước.', 'sp002-noi-com-dien-tu-cuckoo-1-8-lit-crp-pk1000s-bkcgvncv.jpg', 3790000, 8, N'Đang bán'),
  ('SP003', 'NH01', 'TH02', 'TQ', N'Nồi cơm điện tử Toshiba 1.8 lít RC-18DR3PV(G)', N'Nồi cơm điện tử 1.8 lít với công nghệ nấu 3D, 11 chế độ nấu tự động, hẹn giờ tối đa 24 tiếng.', 'sp003-noi-com-dien-tu-toshiba-1-8-lit-rc-18dr3pv-g.jpg', 2290000, 22, N'Đang bán'),
  ('SP004', 'NH01', 'TH02', 'TQ', N'Nồi cơm điện cao tần Toshiba 1.8 lít RC-18IX1PV', N'Nồi cơm điện cao tần 1.8 lít, lòng nồi 7 lớp phủ chống dính Carbon Binchotan, hẹn giờ tối đa 24 giờ, giữ ấm đến 30 tiếng.', 'sp004-noi-com-dien-cao-tan-toshiba-1-8-lit-rc-18ix1pv.jpg', 3190000, 6, N'Đang bán'),
  ('SP005', 'NH02', 'TH03', 'TL', N'Bếp điện từ đôi lắp âm Sunhouse Mama MMB82112-TMT', N'Bếp từ đôi lắp âm với hai vùng nấu độc lập, mặt kính Ultra Vitro Ceramic, công suất tối đa 2200W mỗi vùng và công nghệ Inverter.', 'sp005-bep-dien-tu-doi-lap-am-sunhouse-mama-mmb82112-tmt.jpg', 7490000, 10, N'Đang bán'),
  ('SP006', 'NH02', 'TH04', 'TQ', N'Bếp điện từ đơn Hafele HSI-I2711B 2000W (Kèm nồi)', N'Bếp từ đơn Hafele công suất 2000 W, mặt kính pha lê, bảng điều khiển cảm ứng có đèn LED với 10 mức gia nhiệt, nhỏ gọn và có kèm nồi.', 'sp006-bep-dien-tu-don-hafele-hsi-i2711b-2000w-kem-noi.jpg', 1090000, 30, N'Đang bán'),
  ('SP007', 'NH02', 'TH04', 'MY', N'Bếp điện từ đôi lắp âm cảm ứng Hafele HC-I2712A (536.61.716)', N'Bếp từ đôi lắp âm Hafele, mặt kính Schott Ceran, tổng công suất 3800 W, mỗi vùng nấu 2000 W và tăng cường Booster lên 2200 W, điều khiển cảm ứng có màn hình hiển thị.', 'sp007-bep-dien-tu-doi-lap-am-cam-ung-hafele-hc-i2712a-536-61-716.jpg', 7290000, 18, N'Đang bán'),
  ('SP008', 'NH02', 'TH04', 'TQ', N'Bếp điện từ đơn cảm ứng Hafele HSI-21FW 2000W (Kèm nồi)', N'Bếp từ đơn Hafele công suất 2000 W, mặt kính cường lực, điều khiển cảm ứng với 10 mức công suất và hẹn giờ tắt tối đa 99 phút, có kèm nồi.', 'sp008-bep-dien-tu-don-cam-ung-hafele-hsi-21fw-2000w-kem-noi.jpg', 1090000, 25, N'Đang bán'),
  ('SP009', 'NH03', 'TH05', 'TQ', N'Nồi chiên không dầu Sharp 5.2 lít KF-AF55EV-BK', N'Nồi chiên không dầu Sharp dung tích 5.2 lít, công suất 1500 W, nhiệt độ tối đa 200 °C, điều khiển nút nhấn kèm màn hình LED và hẹn giờ đến 60 phút.', 'sp009-noi-chien-khong-dau-sharp-5-2-lit-kf-af55ev-bk.jpg', 1690000, 9, N'Đang bán'),
  ('SP010', 'NH03', 'TH03', 'TQ', N'Nồi chiên không dầu Sunhouse 6 lít SHD4026', N'Nồi chiên không dầu Sunhouse dung tích 6 lít, công suất 1750 W, điều khiển bằng 2 núm xoay dễ dùng, chỉnh nhiệt từ 80 đến 200 °C và hẹn giờ 1–60 phút.', 'sp010-noi-chien-khong-dau-sunhouse-6-lit-shd4026.jpg', 1590000, 14, N'Đang bán'),
  ('SP011', 'NH03', 'TH06', 'TQ', N'Nồi chiên không dầu điện tử Kangaroo 8 lít KG8AF1A', N'Nồi chiên không dầu điện tử Kangaroo dung tích 8 lít, công suất 1700 W, công nghệ Rapid Air, điều khiển cảm ứng có màn hình và 10 chế độ nấu tự động.', 'sp011-noi-chien-khong-dau-dien-tu-kangaroo-8-lit-kg8af1a.jpg', 1599000, 20, N'Đang bán'),
  ('SP012', 'NH03', 'TH06', 'TQ', N'Nồi chiên không dầu Kangaroo 12.5 lít KG12AF6A', N'Nồi chiên không dầu Kangaroo dung tích lớn 12.5 lít, công suất 1600 W, công nghệ Rapid Air với 16 chế độ nấu, điều khiển cảm ứng, kèm bộ 6 phụ kiện chiên nướng.', 'sp012-noi-chien-khong-dau-kangaroo-12-5-lit-kg12af6a.jpg', 2299000, 7, N'Đang bán'),
  ('SP013', 'NH04', 'TH06', 'TQ', N'Máy xay sinh tố đa năng 4 cối Kangaroo KG4B3', N'Máy xay sinh tố đa năng Kangaroo 4 cối (sinh tố 1 lít, xay thịt 500 ml, xay hạt 300 ml), công suất 380 W, lưỡi dao thép không gỉ, 2 tốc độ kèm chế độ nhồi.', 'sp013-may-xay-sinh-to-da-nang-4-coi-kangaroo-kg4b3.jpg', 690000, 40, N'Đang bán'),
  ('SP014', 'NH04', 'TH03', 'TQ', N'Máy xay sinh tố Sunhouse SHD5582W', N'Máy xay sinh tố Sunhouse công suất 400 W với 3 cối thủy tinh (1.5 L, 0.3 L, 0.2 L), lưỡi dao inox, 2 tốc độ kèm chế độ nhồi.', 'sp014-may-xay-sinh-to-sunhouse-shd5582w.jpg', 799000, 35, N'Đang bán'),
  ('SP015', 'NH04', 'TH07', 'TQ', N'Máy xay sinh tố 2 cối Goldsun GBL4103', N'Máy xay sinh tố Goldsun 2 cối, công suất 400 W, cối nhựa không mùi, lưỡi dao thép không gỉ, thân máy nhựa ABS và 2 chế độ xay.', 'sp015-may-xay-sinh-to-2-coi-goldsun-gbl4103.jpg', 389000, 28, N'Đang bán'),
  ('SP016', 'NH04', 'TH03', 'TQ', N'Máy xay sinh tố 2 cối Sunhouse HTD5113G', N'Máy xay sinh tố Sunhouse 2 cối (1 lít và 300 ml), công suất 350 W, lưỡi dao inox 201, 2 tốc độ kèm chế độ nhồi.', 'sp016-may-xay-sinh-to-2-coi-sunhouse-htd5113g.jpg', 399000, 16, N'Đang bán'),
  ('SP017', 'NH05', 'TH05', 'TQ', N'Tủ lạnh Sharp Inverter 181 lít SJ-X198V-DG', N'Tủ lạnh Sharp ngăn đá trên dung tích 181 lít (ngăn đá 49 lít, ngăn lạnh 132 lít), công nghệ Inverter tiết kiệm điện, kích thước gọn 134 x 54.5 x 55.5 cm.', 'sp017-tu-lanh-sharp-inverter-181-lit-sj-x198v-dg.jpg', 4990000, 6, N'Đang bán'),
  ('SP018', 'NH05', 'TH08', 'VN', N'Tủ lạnh LG Smart Inverter 217 lít GV-B212WB', N'Tủ lạnh LG Smart Inverter ngăn đá trên dung tích 217 lít (ngăn đá 56 lít, ngăn lạnh 161 lít), làm lạnh Linear Cooling và Multi Air Flow giúp thực phẩm tươi lâu.', 'sp018-tu-lanh-lg-smart-inverter-217-lit-gv-b212wb.jpg', 3990000, 12, N'Đang bán'),
  ('SP019', 'NH05', 'TH09', 'VN', N'Tủ lạnh Aqua Inverter 212 lít AQR-T239FA(HB)', N'Tủ lạnh Aqua ngăn đá trên dung tích 212 lít, công nghệ Twin Inverter, làm lạnh đa chiều, kháng khuẩn khử mùi Nano Fresh Ag+ và chiếu sáng bằng đèn LED.', 'sp019-tu-lanh-aqua-inverter-212-lit-aqr-t239fa-hb.jpg', 3990000, 9, N'Đang bán'),
  ('SP020', 'NH05', 'TH10', 'TQ', N'Tủ lạnh Casper EcoFresh Inverter 430 lít RM-430PB', N'Tủ lạnh Casper 4 cửa dung tích 430 lít, công nghệ Advanced Inverter, làm lạnh Multi Air Flow, có ngăn đông mềm từ -1°C đến 5°C.', 'sp020-tu-lanh-casper-ecofresh-inverter-430-lit-rm-430pb.jpg', 7990000, 5, N'Đang bán'),
  ('SP021', 'NH06', 'TH11', 'VN', N'Tủ đông Hòa Phát 240 lít HPF BD6240', N'Tủ đông Hòa Phát dung tích 240 lít, 2 ngăn 2 cánh, dàn lạnh bằng đồng, dùng gas R600a, loại không Inverter.', 'sp021-tu-dong-hoa-phat-240-lit-hpf-bd6240.jpg', 5990000, 4, N'Đang bán'),
  ('SP022', 'NH06', 'TH02', 'TQ', N'Tủ đông Toshiba Inverter 362 lít GR-RC470CM', N'Tủ đông Toshiba dạng tủ nằm 2 cửa dung tích 362 lít, công nghệ Inverter, ngăn đông từ -24°C đến -12°C, ngăn mát từ 0°C đến 10°C, trữ đông đến 100 giờ khi mất điện.', 'sp022-tu-dong-toshiba-inverter-362-lit-gr-rc470cm.jpg', 8990000, 7, N'Đang bán'),
  ('SP023', 'NH06', 'TH11', 'VN', N'Tủ đông Hòa Phát 330 lít HPF BD6330', N'Tủ đông Hòa Phát dung tích 330 lít, 2 ngăn 2 cánh, dàn lạnh bằng đồng, gas R600a, chế độ Extra Freezing làm lạnh sâu đến -30 °C, loại không Inverter.', 'sp023-tu-dong-hoa-phat-330-lit-hpf-bd6330.jpg', 8490000, 10, N'Đang bán'),
  ('SP024', 'NH06', 'TH11', 'VN', N'Tủ đông Hòa Phát 162 lít HPF AD6162', N'Tủ đông Hòa Phát 1 ngăn 1 cánh dung tích 162 lít, dàn lạnh bằng đồng, gas R600a, kích thước gọn 814 x 866 x 532 mm, loại không Inverter.', 'sp024-tu-dong-hoa-phat-162-lit-hpf-ad6162.jpg', 5490000, 0, N'Hết hàng'),
  ('SP025', 'NH07', 'TH08', 'TQ', N'Máy giặt cửa trước LG Inverter 9 kg FB1209S5M', N'Máy giặt cửa trước LG khối lượng giặt 9 kg, động cơ Inverter Direct Drive, công nghệ 6 Motion DD và giặt hơi nước, tốc độ vắt 1200 vòng/phút, 10 chương trình giặt.', 'sp025-may-giat-cua-truoc-lg-inverter-9-kg-fb1209s5m.jpg', 7990000, 8, N'Đang bán'),
  ('SP026', 'NH07', 'TH10', 'TQ', N'Máy giặt cửa trước Casper EcoWash+ Inverter 10.5 kg WF-105VG5', N'Máy giặt cửa trước Casper khối lượng giặt 10.5 kg, động cơ Inverter BLDC, công nghệ Fuzzy Logic và Steam Wash, lồng giặt thép không gỉ, 16 chương trình giặt.', 'sp026-may-giat-cua-truoc-casper-ecowash-inverter-10-5-kg-wf-105vg5.jpg', 4990000, 12, N'Đang bán'),
  ('SP027', 'NH07', 'TH02', 'TL', N'Máy giặt cửa trước Toshiba Inverter 8.5 kg TW-BK95S3V(SK)', N'Máy giặt cửa trước Toshiba khối lượng giặt 8.5 kg, động cơ Inverter BLDC, công nghệ Color Care và Real Inverter, 10 chương trình giặt.', 'sp027-may-giat-cua-truoc-toshiba-inverter-8-5-kg-tw-bk95s3v-sk.jpg', 4990000, 6, N'Đang bán'),
  ('SP028', 'NH07', 'TH12', 'VN', N'Máy giặt cửa trước Panasonic Inverter 9 kg NA-V90FA1LVT', N'Máy giặt cửa trước Panasonic khối lượng giặt 9 kg, công nghệ Inverter, giặt nước nóng StainMaster+ từ 40 đến 90°C, tính năng AI Smart Wash và ActiveFoam.', 'sp028-may-giat-cua-truoc-panasonic-inverter-9-kg-na-v90fa1lvt.jpg', 5990000, 9, N'Đang bán'),
  ('SP029', 'NH08', 'TH13', 'TQ', N'Bàn ủi hơi nước Philips DST1040/30', N'Bàn ủi hơi nước Philips công suất 2000 W, bình nước 250 ml, mặt đế phủ chống dính, lượng hơi 20 g/phút và tăng cường đến 90 g.', 'sp029-ban-ui-hoi-nuoc-philips-dst1040-30.jpg', 549000, 30, N'Đang bán'),
  ('SP030', 'NH08', 'TH13', 'TQ', N'Bàn ủi hơi nước Philips GC1740/20', N'Bàn ủi hơi nước Philips công suất 2000 W, bình nước 0.2 lít, mặt đế hợp kim phủ chống dính, có nút trượt xả cặn, nặng 1080 g.', 'sp030-ban-ui-hoi-nuoc-philips-gc1740-20.jpg', 545000, 26, N'Đang bán'),
  ('SP031', 'NH08', 'TH03', 'TQ', N'Bàn ủi hơi nước đứng Sunhouse SHD2109', N'Bàn ủi hơi nước dạng đứng Sunhouse công suất 1800 W, bình nước lớn 1.6 lít, lượng hơi 32 g/phút, làm nóng chỉ khoảng 35 giây.', 'sp031-ban-ui-hoi-nuoc-dung-sunhouse-shd2109.jpg', 1090000, 18, N'Đang bán'),
  ('SP032', 'NH08', 'TH03', 'TQ', N'Bàn ủi hơi nước Sunhouse SHD2066', N'Bàn ủi hơi nước Sunhouse công suất 2000 W, mặt đế phủ chống dính Ceramic, 5 chế độ nhiệt, nặng 1.07 kg.', 'sp032-ban-ui-hoi-nuoc-sunhouse-shd2066.jpg', 379000, 22, N'Đang bán'),
  ('SP033', 'NH09', 'TH14', 'VN', N'Máy hút bụi dạng hộp Samsung VC18M3110VB/SV', N'Máy hút bụi dạng hộp có dây Samsung, công suất 1800 W (lực hút 360 W), hộp bụi 2 lít, dây nguồn 6 m tự thu.', 'sp033-may-hut-bui-dang-hop-samsung-vc18m3110vb-sv.jpg', 1890000, 11, N'Đang bán'),
  ('SP034', 'NH09', 'TH15', 'TQ', N'Máy hút bụi không dây Dreame R10', N'Máy hút bụi cầm tay không dây Dreame, lực hút 20.000 Pa, bộ lọc HEPA 5 lớp, hộp bụi 0.6 lít, pin 2500 mAh dùng khoảng 60 phút.', 'sp034-may-hut-bui-khong-day-dreame-r10.jpg', 7490000, 7, N'Đang bán'),
  ('SP035', 'NH09', 'TH14', 'VN', N'Máy hút bụi dạng hộp Samsung VCC8836V36/XSV', N'Máy hút bụi dạng hộp có dây Samsung, công suất 2200 W (lực hút 230 W), hộp bụi 2 lít, bộ lọc HEPA H13, dây nguồn dài 7 m.', 'sp035-may-hut-bui-dang-hop-samsung-vcc8836v36-xsv.jpg', 1490000, 15, N'Đang bán'),
  ('SP036', 'NH09', 'TH16', 'TQ', N'Máy hút bụi cầm tay Xiaomi Mi Cleaner Light', N'Máy hút bụi cầm tay không dây Xiaomi nặng 1.2 kg, lực hút 17.000 Pa, bộ lọc HEPA 3 lớp, pin 2500 mAh dùng khoảng 45 phút.', 'sp036-may-hut-bui-cam-tay-xiaomi-mi-cleaner-light.jpg', 1590000, 13, N'Đang bán'),
  ('SP037', 'NH10', 'TH03', 'TQ', N'Quạt đứng Sunhouse 8 cánh SHD7346 60W', N'Quạt đứng Sunhouse 8 cánh sải 35 cm, công suất 60 W, 5 mức gió, điều khiển cảm ứng và remote, hẹn giờ tối đa 9 giờ.', 'sp037-quat-dung-sunhouse-8-canh-shd7346-60w.jpg', 882000, 24, N'Đang bán'),
  ('SP038', 'NH10', 'TH06', 'TQ', N'Quạt đứng Kangaroo 7 cánh KG729 33W', N'Quạt đứng Kangaroo 7 cánh dùng động cơ DC inverter tiết kiệm điện, công suất 33 W, 32 mức gió, điều khiển bằng remote, hẹn giờ tối đa 12 giờ.', 'sp038-quat-dung-kangaroo-7-canh-kg729-33w.jpg', 990000, 20, N'Đang bán'),
  ('SP039', 'NH10', 'TH02', 'TQ', N'Quạt đứng Toshiba 5 cánh F-LSA10(H)VN 50W', N'Quạt đứng Toshiba 5 cánh cao tối đa 1.3 m, công suất 50 W, 3 mức gió cùng chế độ Natural, Sleep, Quiet, hẹn giờ 30–120 phút.', 'sp039-quat-dung-toshiba-5-canh-f-lsa10-h-vn-50w.jpg', 1090000, 17, N'Đang bán'),
  ('SP040', 'NH10', 'TH06', 'TQ', N'Quạt đứng Kangaroo 5 cánh KG726 45W', N'Quạt Kangaroo 5 cánh dùng được cả dạng đứng và để bàn, công suất 45 W, 3 chế độ gió thường, tự nhiên, ban đêm, điều khiển remote, hẹn giờ tối đa 8 giờ.', 'sp040-quat-dung-kangaroo-5-canh-kg726-45w.jpg', 899000, 19, N'Đang bán'),
  ('SP041', 'NH11', 'TH05', 'TL', N'Máy lọc không khí Sharp PureFit FX-S82V 57W', N'Máy lọc không khí Sharp cho phòng đến 62 m², lưu lượng gió 480 m³/giờ, CADR bụi 438 m³/giờ, bộ lọc 3 lớp màng nanoHD plus, cảm biến mùi, bụi, nhiệt độ, độ ẩm và ánh sáng.', 'sp041-may-loc-khong-khi-sharp-purefit-fx-s82v-57w.jpg', 7490000, 5, N'Đang bán'),
  ('SP042', 'NH11', 'TH05', 'TL', N'Máy lọc không khí Sharp FP-S42V-L 23W', N'Máy lọc không khí Sharp cho phòng 30 m², công suất 23 W, bộ lọc HEPA khử mùi lọc được bụi siêu mịn PM 0.1, 5 cảm biến và 6 chế độ hoạt động.', 'sp042-may-loc-khong-khi-sharp-fp-s42v-l-23w.jpg', 4590000, 9, N'Đang bán'),
  ('SP043', 'NH11', 'TH08', 'HQ', N'Máy lọc không khí 2 tầng LG PuriCare 360 AS10GDWH0.ABAE 70W', N'Máy lọc không khí LG PuriCare 360 hai tầng cho phòng đến 100 m², bộ lọc HEPA H13, cảm biến bụi PM 1.0, độ ồn chỉ 20–31 dB.', 'sp043-may-loc-khong-khi-2-tang-lg-puricare-360-as10gdwh0-abae-70w.jpg', 19990000, 6, N'Đang bán'),
  ('SP044', 'NH11', 'TH16', 'TQ', N'Máy lọc không khí Xiaomi Mi Air Purifier 3C (BHR4518GL)', N'Máy lọc không khí Xiaomi cho phòng khoảng 35 m², CADR 320 m³/giờ, bộ lọc HEPA H13 3 lớp, cảm biến laser đo chất lượng không khí.', 'sp044-may-loc-khong-khi-xiaomi-mi-air-purifier-3c-bhr4518gl.jpg', 1790000, 12, N'Đang bán'),
  ('SP045', 'NH12', 'TH08', 'TL', N'Máy lạnh LG DUALCOOL Inverter 1 HP V10WIN1', N'Máy lạnh 1 chiều LG 1 HP (8.800 BTU) cho phòng dưới 15 m², công nghệ Dual Inverter tiết kiệm điện, màng lọc bụi PM2.5.', 'sp045-may-lanh-lg-dualcool-inverter-1-hp-v10win1.jpg', 5990000, 10, N'Đang bán'),
  ('SP046', 'NH12', 'TH10', 'TL', N'Máy lạnh Casper ProAir Inverter 1 HP GC-09IB36', N'Máy lạnh Casper 1 HP (9.000 BTU) cho phòng dưới 15 m², công nghệ Advanced Inverter, gas R32, chế độ Turbo làm lạnh nhanh và iClean tự làm sạch.', 'sp046-may-lanh-casper-proair-inverter-1-hp-gc-09ib36.jpg', 5990000, 7, N'Đang bán'),
  ('SP047', 'NH12', 'TH14', 'TL', N'Máy lạnh Samsung Digital Inverter 1 HP AR10DYHZAWKNSV', N'Máy lạnh 1 chiều Samsung 1 HP (9.000 BTU) cho phòng dưới 15 m², công nghệ Digital Inverter Boost, lọc khí Easy Filter Plus, đảo gió 4 hướng.', 'sp047-may-lanh-samsung-digital-inverter-1-hp-ar10dyhzawknsv.jpg', 6890000, 8, N'Đang bán'),
  ('SP048', 'NH12', 'TH17', 'TL', N'Máy lạnh Comfee Inverter 1 HP CFS-10VAFF-V', N'Máy lạnh Comfee 1 HP (9.000 BTU) cho phòng 15–20 m², công nghệ Inverter, gas R32, dàn lạnh chạy êm 32–40.5 dB.', 'sp048-may-lanh-comfee-inverter-1-hp-cfs-10vaff-v.jpg', 5990000, 11, N'Đang bán'),
  ('SP049', 'NH06', 'TH11', 'VN', N'Tủ đông Hòa Phát Inverter 245 lít HPF BD8245', N'Tủ đông Hòa Phát dung tích 245 lít, công nghệ Inverter tiết kiệm điện, dùng gas R600a.', 'sp049-tu-dong-hoa-phat-inverter-245-lit-hpf-bd8245.jpg', 7590000, 14, N'Đang bán'),
  ('SP050', 'NH06', 'TH11', 'VN', N'Tủ đông Hòa Phát 271 lít HPF BD6271', N'Tủ đông Hòa Phát dung tích 271 lít, 2 ngăn 2 cánh, dàn lạnh bằng đồng, gas R600a, loại không Inverter.', 'sp050-tu-dong-hoa-phat-271-lit-hpf-bd6271.jpg', 7490000, 9, N'Đang bán');

-- SP001–SP100: 100 sản phẩm thật lấy từ fptshop.com.vn (giá, ảnh, thông số, bảo hành).
INSERT INTO SanPham (MaSP, MaNhom, MaTH, MaNSX, TenSP, MoTa, HinhAnh, GiaBan, SoLuongTon, TrangThai) VALUES
  ('SP051', 'NH01', 'TH05', 'TL', N'Nồi cơm điện Sharp 1.8 lít KS-N182ETV "SW"', N'Nồi cơm điện 1.8 lít cho 4–6 người, công nghệ nấu 2D, lòng nồi chống dính Poly-flon, giữ ấm khoảng 5 tiếng, kèm xửng hấp.', 'sp051-noi-com-dien-sharp-1-8-lit-ks-n182etv-sw.jpg', 1290000, 12, N'Đang bán'),
  ('SP052', 'NH01', 'TH02', 'VN', N'Nồi cơm điện Toshiba 1.8 lít RC-18JFM(H)VN', N'Nồi cơm điện 1.8 lít nấu bằng nhiệt 3D, tự chuyển giữ ấm, lòng nồi chống dính dày 1 mm, điều khiển nút gạt đơn giản.', 'sp052-noi-com-dien-toshiba-1-8-lit-rc-18jfm-h-vn.jpg', 769000, 18, N'Đang bán'),
  ('SP053', 'NH01', 'TH03', 'TQ', N'Nồi cơm điện cao tần Sunhouse Mama SHD8955', N'Nồi cơm điện cao tần 1.5 lít, công suất 1200W, lòng nồi 7 lớp chống dính Whitford, van xả hơi thông minh, phù hợp gia đình 2–4 người.', 'sp053-noi-com-dien-cao-tan-sunhouse-mama-shd8955.jpg', 2190000, 9, N'Đang bán'),
  ('SP054', 'NH01', 'TH13', 'TQ', N'Nồi cơm điện Philips 1.8 lít HD3213/31', N'Nồi cơm điện 1.8 lít lòng nồi dạng niêu, công nghệ nấu 3D, giữ ấm đến 48 giờ, phù hợp gia đình 4–6 người.', 'sp054-noi-com-dien-philips-1-8-lit-hd3213-31.jpg', 1490000, 15, N'Đang bán'),
  ('SP055', 'NH02', 'TH03', 'TQ', N'Bếp điện từ đơn cảm ứng Sunhouse SHD6869 2000W (Kèm nồi)', N'Bếp từ đơn 2000W mặt kính Ceramic, điều khiển cảm ứng, 8 chế độ nấu, tự ngắt khi quá nhiệt, khóa trẻ em, tặng kèm nồi.', 'sp055-bep-dien-tu-don-cam-ung-sunhouse-shd6869-2000w-kem-noi.jpg', 990000, 20, N'Đang bán'),
  ('SP056', 'NH02', 'TH06', 'TQ', N'Bếp điện từ đơn cảm ứng Kangaroo KG20IH8 2000W (Kèm nồi)', N'Bếp từ đơn 2000W thiết kế tròn, nặng 1.8 kg, mặt kính chịu nhiệt, điều khiển cảm ứng, tự ngắt khi quá nhiệt, tặng kèm nồi.', 'sp056-bep-dien-tu-don-cam-ung-kangaroo-kg20ih8-2000w-kem-noi.jpg', 849000, 14, N'Đang bán'),
  ('SP057', 'NH02', 'TH02', 'TQ', N'Bếp điện từ đơn cảm ứng Toshiba IC-20S3PV 2000W (Kèm nồi)', N'Bếp từ đơn cảm ứng 2000W, mặt kính Ceramic Hegon chống thấm, hoạt động ổn định ở điện áp 130V–270V, tặng kèm nồi.', 'sp057-bep-dien-tu-don-cam-ung-toshiba-ic-20s3pv-2000w-kem-noi.jpg', 1590000, 11, N'Đang bán'),
  ('SP058', 'NH02', 'TH18', 'TQ', N'Bếp điện từ đơn cảm ứng Magic A-52 1500W', N'Bếp từ đơn 1500W mặt kính cường lực, điều khiển cảm ứng, hẹn giờ tự tắt, nặng khoảng 2 kg, phù hợp sinh viên và gia đình nhỏ.', 'sp058-bep-dien-tu-don-cam-ung-magic-a-52-1500w.jpg', 790000, 25, N'Đang bán'),
  ('SP059', 'NH03', 'TH05', 'TQ', N'Nồi chiên không dầu Sharp 3.5 lít KF-AF42MV-ST', N'Nồi chiên không dầu 3.5 lít, công nghệ Rapid Hot Air giúp chín đều, lòng nồi chống dính, hai nút xoay có chú thích tiếng Việt.', 'sp059-noi-chien-khong-dau-sharp-3-5-lit-kf-af42mv-st.jpg', 1090000, 16, N'Đang bán'),
  ('SP060', 'NH03', 'TH04', 'TQ', N'Nồi chiên không dầu Hafele 11 lít AF-602A (535.43.711)', N'Nồi chiên không dầu 11 lít cửa kính, quạt đối lưu, có lồng quay, 8 chương trình cài sẵn, bảng điều khiển cảm ứng.', 'sp060-noi-chien-khong-dau-hafele-11-lit-af-602a-535-43-711.jpg', 1650000, 10, N'Đang bán'),
  ('SP061', 'NH03', 'TH03', 'TQ', N'Nồi chiên không dầu điện tử Sunhouse Mama 10.5 lít SHD4093', N'Nồi chiên không dầu 10.5 lít, gia nhiệt kép và đối lưu 360 độ, bảng cảm ứng 10 chương trình, cửa kính quan sát món ăn.', 'sp061-noi-chien-khong-dau-dien-tu-sunhouse-mama-10-5-lit-shd4093.jpg', 2590000, 8, N'Đang bán'),
  ('SP062', 'NH03', 'TH05', 'TQ', N'Nồi chiên không dầu Sharp 5.5 lít KF-AF70EV-BK', N'Nồi chiên không dầu 5.5 lít cho 4–7 người, luồng khí nóng Rapid Hot Air giúp món ăn giòn đều, bảng cảm ứng 7 chế độ cài sẵn.', 'sp062-noi-chien-khong-dau-sharp-5-5-lit-kf-af70ev-bk.jpg', 3040000, 13, N'Đang bán'),
  ('SP063', 'NH04', 'TH02', 'TQ', N'Máy xay sinh tố Toshiba BL-70PR1NV', N'Máy xay sinh tố 700W, lưỡi dao 6 cánh thép không gỉ, động cơ dây đồng, có chế độ tự làm sạch cối và tự ngắt khi quá tải.', 'sp063-may-xay-sinh-to-toshiba-bl-70pr1nv.jpg', 1250000, 22, N'Đang bán'),
  ('SP064', 'NH04', 'TH05', 'TQ', N'Máy xay sinh tố Sharp 1.5 lít EM-S155GV-ST', N'Máy xay sinh tố 500W, cối thủy tinh 1.5 lít kèm cối nhỏ, 5 tốc độ, khóa an toàn và tự ngắt khi quá nhiệt.', 'sp064-may-xay-sinh-to-sharp-1-5-lit-em-s155gv-st.jpg', 999000, 17, N'Đang bán'),
  ('SP065', 'NH04', 'TH13', 'TQ', N'Máy xay sinh tố Philips HR2221/00', N'Máy xay 700W công nghệ ProBlend Crush xay đá nhanh, 5 tốc độ, lưỡi dao và nắp tháo rời dễ vệ sinh.', 'sp065-may-xay-sinh-to-philips-hr2221-00.jpg', 1190000, 30, N'Đang bán'),
  ('SP066', 'NH04', 'TH04', 'TQ', N'Máy xay sinh tố Hafele HSB-0621FS (535.43.277)', N'Máy xay sinh tố 600W với 3 cối, lưỡi dao 6 cánh thép không gỉ xay được đá, các bộ phận tháo rời dễ vệ sinh.', 'sp066-may-xay-sinh-to-hafele-hsb-0621fs-535-43-277.jpg', 790000, 19, N'Đang bán'),
  ('SP067', 'NH05', 'TH05', 'TQ', N'Tủ lạnh Sharp Inverter 247 lít SJ-X270V-DG', N'Tủ lạnh Inverter 247 lít thiết kế tối giản cho gia đình 2–3 người, làm lạnh đa chiều Multi Airflow, vận hành êm, đèn LED.', 'sp067-tu-lanh-sharp-inverter-247-lit-sj-x270v-dg.jpg', 6190000, 7, N'Đang bán'),
  ('SP068', 'NH05', 'TH02', 'TL', N'Tủ lạnh Toshiba Inverter 194 lít GR-RT252WE-PMV(52)', N'Tủ lạnh 194 lít ngăn đá trên, Origin Inverter tiết kiệm điện, khử mùi PureBio, làm lạnh đa chiều, có ngăn cấp đông mềm.', 'sp068-tu-lanh-toshiba-inverter-194-lit-gr-rt252we-pmv-52.jpg', 4990000, 9, N'Đang bán'),
  ('SP069', 'NH05', 'TH14', 'VN', N'Tủ lạnh Samsung Inverter 208 lít RT20HAR8DBU/SV', N'Tủ lạnh ngăn đá trên 208 lít, Digital Inverter tiết kiệm điện và êm, lọc than hoạt tính khử mùi, ngăn rau củ giữ ẩm.', 'sp069-tu-lanh-samsung-inverter-208-lit-rt20har8dbu-sv.jpg', 6090000, 6, N'Đang bán'),
  ('SP070', 'NH05', 'TH09', 'VN', N'Tủ lạnh Aqua 130 lít AQR-T160FA(BS)', N'Tủ lạnh 130 lít cho gia đình nhỏ, khay kính chịu lực, khử mùi diệt khuẩn Nano Fresh Ag+, làm lạnh đa chiều.', 'sp070-tu-lanh-aqua-130-lit-aqr-t160fa-bs.jpg', 4690000, 11, N'Đang bán'),
  ('SP071', 'NH05', 'TH02', 'TL', N'Tủ lạnh Toshiba Inverter 253 lít GR-RT329WE-PMV(52)', N'Tủ lạnh 253 lít ngăn đá trên cho gia đình 3–4 người, Origin Inverter, lọc PureBio khử mùi, có ngăn Cooling Zone 0°C.', 'sp071-tu-lanh-toshiba-inverter-253-lit-gr-rt329we-pmv-52.jpg', 6490000, 8, N'Đang bán'),
  ('SP072', 'NH05', 'TH10', 'TQ', N'Tủ lạnh Casper EcoFresh Inverter 458 lít RS-460PG', N'Tủ lạnh Side by Side 458 lít cho gia đình 4–5 người, Advanced Inverter tiết kiệm điện, làm lạnh đa chiều, bảng cảm ứng ngoài cửa.', 'sp072-tu-lanh-casper-ecofresh-inverter-458-lit-rs-460pg.jpg', 7990000, 5, N'Đang bán'),
  ('SP073', 'NH06', 'TH11', 'VN', N'Tủ đông Hòa Phát 106 lít HPF UAH6106', N'Tủ đông đứng 106 lít 4 ngăn cho gia đình nhỏ, gas R600a, công nghệ Extra Freezing đông sâu đến -30°C.', 'sp073-tu-dong-hoa-phat-106-lit-hpf-uah6106.jpg', 4490000, 0, N'Hết hàng'),
  ('SP074', 'NH06', 'TH11', 'VN', N'Tủ đông Hòa Phát 352 lít HPF AD6352', N'Tủ đông nằm ngang 352 lít hai cánh mở, Extra Freezing đông sâu đến -30°C, gas R600a, có bánh xe, hợp gia đình và kinh doanh nhỏ.', 'sp074-tu-dong-hoa-phat-352-lit-hpf-ad6352.jpg', 7490000, 6, N'Đang bán'),
  ('SP075', 'NH06', 'TH08', 'TQ', N'Tủ đông LG Inverter 291 lít C30WH', N'Tủ đông nằm 1 cửa 291 lít cho gia đình, cửa hàng, quán ăn; có khóa trẻ em, giỏ chứa và núm chỉnh nhiệt bên ngoài.', 'sp075-tu-dong-lg-inverter-291-lit-c30wh.jpg', 5490000, 10, N'Đang bán'),
  ('SP076', 'NH06', 'TH08', 'ID', N'Tủ đông LG Inverter 165 lít LOF16BGM', N'Tủ đông đứng Inverter 165 lít cho gia đình nhỏ, tiết kiệm điện, vận hành êm, có 6 kệ và 1 ngăn kéo.', 'sp076-tu-dong-lg-inverter-165-lit-lof16bgm.jpg', 6090000, 7, N'Đang bán'),
  ('SP077', 'NH07', 'TH05', 'TQ', N'Máy giặt cửa trên Sharp 8.5 kg ES-Y85HV-S', N'Máy giặt cửa trên 8.5 kg, công nghệ Fuzzy Logic, vắt 700 vòng/phút, luồng nước 3 chiều, có khóa trẻ em và hẹn giờ.', 'sp077-may-giat-cua-tren-sharp-8-5-kg-es-y85hv-s.jpg', 3990000, 9, N'Đang bán'),
  ('SP078', 'NH07', 'TH02', 'TL', N'Máy giặt cửa trên Toshiba 9 kg AW-M1000FV(MK)', N'Máy giặt cửa trên 9 kg cho gia đình 3–5 người, Fuzzy Logic tự cân chỉnh nước và thời gian, lồng ngôi sao pha lê.', 'sp078-may-giat-cua-tren-toshiba-9-kg-aw-m1000fv-mk.jpg', 5690000, 12, N'Đang bán'),
  ('SP079', 'NH07', 'TH09', 'VN', N'Máy giặt cửa trên Aqua 8 kg AWM8-316K(B)', N'Máy giặt cửa trên 8 kg, lồng thép không gỉ, Aroma+ giúp đồ thơm mềm, mâm giặt ABT kháng khuẩn, cho gia đình 3–5 người.', 'sp079-may-giat-cua-tren-aqua-8-kg-awm8-316k-b.jpg', 4490000, 8, N'Đang bán'),
  ('SP080', 'NH07', 'TH19', 'TL', N'Máy giặt cửa trước Electrolux Inverter 10 kg EWF1024D3WC', N'Máy giặt lồng ngang 10 kg UltimateCare 300, động cơ Inverter tiết kiệm điện, giặt hơi nước diệt khuẩn, 12 chương trình.', 'sp080-may-giat-cua-truoc-electrolux-inverter-10-kg-ewf1024d3wc.jpg', 9490000, 6, N'Đang bán'),
  ('SP081', 'NH08', 'TH13', 'TQ', N'Bàn ủi hơi nước Philips GC1756/20', N'Bàn ủi hơi nước 2000W, mặt đế hợp kim chống dính, có chức năng xả cặn giúp phun hơi ổn định và bền máy.', 'sp081-ban-ui-hoi-nuoc-philips-gc1756-20.jpg', 799000, 24, N'Đang bán'),
  ('SP082', 'NH08', 'TH13', 'TQ', N'Bàn ủi hơi nước đứng Philips GC482', N'Bàn ủi hơi nước đứng gọn nhẹ 1600W, làm phẳng tốt đồ lụa và len, bình nước 1.4 lít tháo rời được.', 'sp082-ban-ui-hoi-nuoc-dung-philips-gc482.jpg', 1269000, 15, N'Đang bán'),
  ('SP083', 'NH08', 'TH06', 'TQ', N'Bàn ủi hơi nước Kangaroo KGSI2300', N'Bàn ủi hơi nước 2200W, đế kép chống dính, chỉnh được nhiệt và lượng hơi, dây xoay 360 độ, tự ngắt khi quá nhiệt.', 'sp083-ban-ui-hoi-nuoc-kangaroo-kgsi2300.jpg', 399000, 28, N'Đang bán'),
  ('SP084', 'NH08', 'TH13', 'TQ', N'Bàn ủi hơi nước cầm tay Philips STH5010/70', N'Bàn ủi hơi nước cầm tay nhỏ gọn 1400W, làm nóng khoảng 35 giây, chế độ Max và ECO, ủi được nhiều loại vải.', 'sp084-ban-ui-hoi-nuoc-cam-tay-philips-sth5010-70.jpg', 1090000, 20, N'Đang bán'),
  ('SP085', 'NH09', 'TH13', 'TQ', N'Máy hút bụi dạng hộp Philips FC9570/01', N'Máy hút bụi dạng hộp không túi 1900W, hộp bụi 1.5 lít, đầu hút TriActive và bộ lọc Allergy H13 phù hợp người dị ứng.', 'sp085-may-hut-bui-dang-hop-philips-fc9570-01.jpg', 3490000, 10, N'Đang bán'),
  ('SP086', 'NH09', 'TH13', 'TQ', N'Máy hút bụi dạng hộp Philips XB2023/01', N'Máy hút bụi dạng hộp nhỏ gọn, lực hút 360W, hộp bụi 1.3 lít, bộ lọc Super Clean tháo rời vệ sinh được, dây nguồn 6 m.', 'sp086-may-hut-bui-dang-hop-philips-xb2023-01.jpg', 1990000, 9, N'Đang bán'),
  ('SP087', 'NH09', 'TH20', 'TQ', N'Máy hút bụi cầm tay không dây Mova S4 Detect', N'Máy hút bụi cầm tay không dây lực hút 150AW, vừa hút vừa lau, chạy đến 90 phút ở chế độ Eco, dễ vệ sinh.', 'sp087-may-hut-bui-cam-tay-khong-day-mova-s4-detect.jpg', 6990000, 6, N'Đang bán'),
  ('SP088', 'NH09', 'TH18', 'TQ', N'Máy hút bụi không dây Magic A-062', N'Máy hút bụi không dây 2 trong 1, đổi nhanh giữa dạng cây và cầm tay, lực hút 8.500 Pa, lọc HEPA, kèm ba đầu hút.', 'sp088-may-hut-bui-khong-day-magic-a-062.jpg', 849000, 21, N'Đang bán'),
  ('SP089', 'NH10', 'TH21', 'VN', N'Quạt đứng Asia 5 cánh VY619990 55W', N'Quạt đứng 5 cánh sải 40 cm, động cơ bạc thau chạy êm, 3 mức gió, điều khiển núm vặn đơn giản, có đảo chiều.', 'sp089-quat-dung-asia-5-canh-vy619990-55w.jpg', 799000, 26, N'Đang bán'),
  ('SP090', 'NH10', 'TH02', 'TQ', N'Quạt đứng Toshiba DC inverter 9 cánh F-LSD10(W)VN 30W', N'Quạt đứng DC inverter tiết kiệm điện, 26 mức gió, 4 chế độ gió, hẹn giờ đến 12 giờ, chế độ Silent rất êm.', 'sp090-quat-dung-toshiba-dc-inverter-9-canh-f-lsd10-w-vn-30w.jpg', 1990000, 13, N'Đang bán'),
  ('SP091', 'NH10', 'TH16', 'TQ', N'Quạt đứng thông minh Xiaomi 7 cánh Mi Smart Standing Fan 2 Lite PYV4007GL', N'Quạt đứng thông minh 7 cánh, 38W, 3 mức gió, điều khiển qua app Mi Home hoặc giọng nói, góc xoay 90 độ.', 'sp091-quat-dung-thong-minh-xiaomi-7-canh-mi-smart-standing-fan-2-lite-pyv4007gl.jpg', 1170000, 18, N'Đang bán'),
  ('SP092', 'NH10', 'TH09', 'VN', N'Quạt đứng AQUA 7 cánh AQS-FED3502R(W)-VN 50W', N'Quạt đứng 7 cánh 50W, motor bạc thau, 3 mức gió, điều khiển cảm ứng và remote, hẹn giờ 12 giờ, lồng quạt an toàn.', 'sp092-quat-dung-aqua-7-canh-aqs-fed3502r-w-vn-50w.jpg', 940000, 22, N'Đang bán'),
  ('SP093', 'NH11', 'TH16', 'TQ', N'Máy lọc không khí Xiaomi Smart Air Purifier 4 Lite (BHR5274GL) 33W', N'Máy lọc không khí cho phòng 25–43 m², lõi HEPA và than hoạt tính lọc bụi mịn, khử mùi, điều khiển qua app Mi Home.', 'sp093-may-loc-khong-khi-xiaomi-smart-air-purifier-4-lite-bhr5274gl-33w.jpg', 2290000, 11, N'Đang bán'),
  ('SP094', 'NH11', 'TH22', 'TQ', N'Máy lọc không khí Levoit Core 300 45W', N'Máy lọc không khí nhỏ gọn nặng 3.4 kg cho phòng 40 m², ba lớp lọc gồm lọc thô, HEPA H13 và than hoạt tính, chạy êm.', 'sp094-may-loc-khong-khi-levoit-core-300-45w.jpg', 2490000, 16, N'Đang bán'),
  ('SP095', 'NH11', 'TH13', 'TQ', N'Máy lọc không khí Philips AC0650/10 12W', N'Máy lọc không khí cho phòng đến 44 m², màng lọc NanoProtect HEPA 2 lớp, chạy rất êm, điều khiển qua app Philips Air+.', 'sp095-may-loc-khong-khi-philips-ac0650-10-12w.jpg', 1890000, 14, N'Đang bán'),
  ('SP096', 'NH11', 'TH23', 'TQ', N'Máy lọc không khí Lumias Bulma 50W', N'Máy lọc không khí 50W cho phòng khoảng 40 m², lọc bụi mịn PM2.5 bằng màng HEPA, có cảm biến bụi và điều khiển qua ứng dụng.', 'sp096-may-loc-khong-khi-lumias-bulma-50w.jpg', 1990000, 12, N'Đang bán'),
  ('SP097', 'NH12', 'TH05', 'TL', N'Máy lạnh Sharp J-Tech Inverter 1 HP AH-X10CEWC', N'Máy lạnh 1 HP J-Tech Inverter tiết kiệm điện, làm lạnh nhanh, luồng gió Coanda dễ chịu, phù hợp phòng dưới 15 m².', 'sp097-may-lanh-sharp-j-tech-inverter-1-hp-ah-x10cewc.jpg', 7490000, 8, N'Đang bán'),
  ('SP098', 'NH12', 'TH12', 'MY', N'Máy lạnh Panasonic Inverter 1 HP CU/CS-RU9CKH-8D', N'Máy lạnh 1 HP cho phòng dưới 15 m², lọc khí nanoe, Inverter gas R32, chế độ ECO AI tiết kiệm điện, điều khiển qua app.', 'sp098-may-lanh-panasonic-inverter-1-hp-cu-cs-ru9ckh-8d.jpg', 11490000, 7, N'Đang bán'),
  ('SP099', 'NH12', 'TH24', 'VN', N'Máy lạnh Daikin Inverter 1.5 HP ATKB35ZVMV', N'Máy lạnh Inverter 1.5 HP cho phòng 15–20 m², luồng gió Coanda làm mát đều, phin Enzyme Blue khử mùi, máy nén bảo hành 5 năm.', 'sp099-may-lanh-daikin-inverter-1-5-hp-atkb35zvmv.jpg', 12990000, 5, N'Đang bán'),
  ('SP100', 'NH12', 'TH02', 'TL', N'Máy lạnh Toshiba Inverter 1.5 HP RAS-H13S5KCV2G-V', N'Máy lạnh Inverter 1.5 HP cho phòng 15–20 m², Hybrid Inverter tiết kiệm điện, lọc chống nấm mốc, dàn Magic Coil tự làm sạch.', 'sp100-may-lanh-toshiba-inverter-1-5-hp-ras-h13s5kcv2g-v.jpg', 9690000, 9, N'Đang bán');

-- ===== ThongSo =====
INSERT INTO ThongSo (MaTS, TenTS, DonVi, KieuDuLieu) VALUES
  ('TS01', N'Dung tích', NULL, N'Chuỗi'),
  ('TS02', N'Công nghệ nấu', NULL, N'Chuỗi'),
  ('TS03', N'Bảng điều khiển', NULL, N'Chuỗi'),
  ('TS04', N'Lòng nồi', NULL, N'Chuỗi'),
  ('TS05', N'Công suất', NULL, N'Chuỗi'),
  ('TS06', N'Số chức năng nấu', NULL, N'Chuỗi'),
  ('TS07', N'Hẹn giờ', NULL, N'Chuỗi'),
  ('TS08', N'Màu sắc', NULL, N'Chuỗi'),
  ('TS09', N'Loại bếp', NULL, N'Chuỗi'),
  ('TS10', N'Mặt bếp', NULL, N'Chuỗi'),
  ('TS11', N'Công suất mỗi vùng nấu', NULL, N'Chuỗi'),
  ('TS12', N'Mức gia nhiệt', NULL, N'Chuỗi'),
  ('TS13', N'Mặt kính', NULL, N'Chuỗi'),
  ('TS14', N'Kích thước', NULL, N'Chuỗi'),
  ('TS15', N'Tổng công suất', NULL, N'Chuỗi'),
  ('TS16', N'Công suất mỗi vùng', NULL, N'Chuỗi'),
  ('TS17', N'Kiểu lắp đặt', NULL, N'Chuỗi'),
  ('TS18', N'Mức công suất', NULL, N'Chuỗi'),
  ('TS19', N'Hẹn giờ tắt', NULL, N'Chuỗi'),
  ('TS20', N'Điều khiển', NULL, N'Chuỗi'),
  ('TS21', N'Nhiệt độ tối đa', NULL, N'Chuỗi'),
  ('TS22', N'Nhiệt độ', NULL, N'Chuỗi'),
  ('TS23', N'Chế độ nấu', NULL, N'Chuỗi'),
  ('TS24', N'Công nghệ', NULL, N'Chuỗi'),
  ('TS25', N'Phụ kiện', NULL, N'Chuỗi'),
  ('TS26', N'Số cối', NULL, N'Chuỗi'),
  ('TS27', N'Dung tích cối', NULL, N'Chuỗi'),
  ('TS28', N'Tốc độ', NULL, N'Chuỗi'),
  ('TS29', N'Chất liệu cối', NULL, N'Chuỗi'),
  ('TS30', N'Lưỡi dao', NULL, N'Chuỗi'),
  ('TS31', N'Thân máy', NULL, N'Chuỗi'),
  ('TS32', N'Dung tích tổng', NULL, N'Chuỗi'),
  ('TS33', N'Kiểu tủ', NULL, N'Chuỗi'),
  ('TS34', N'Inverter', NULL, N'Chuỗi'),
  ('TS35', N'Ngăn đá', NULL, N'Chuỗi'),
  ('TS36', N'Ngăn lạnh', NULL, N'Chuỗi'),
  ('TS37', N'Dung tích sử dụng', NULL, N'Chuỗi'),
  ('TS38', N'Công nghệ làm lạnh', NULL, N'Chuỗi'),
  ('TS39', N'Kháng khuẩn khử mùi', NULL, N'Chuỗi'),
  ('TS40', N'Chiếu sáng', NULL, N'Chuỗi'),
  ('TS41', N'Ngăn đông mềm', NULL, N'Chuỗi'),
  ('TS42', N'Số ngăn', NULL, N'Chuỗi'),
  ('TS43', N'Dàn lạnh', NULL, N'Chuỗi'),
  ('TS44', N'Gas', NULL, N'Chuỗi'),
  ('TS45', N'Nhiệt độ ngăn đông', NULL, N'Chuỗi'),
  ('TS46', N'Nhiệt độ ngăn mát', NULL, N'Chuỗi'),
  ('TS47', N'Trữ đông khi mất điện', NULL, N'Chuỗi'),
  ('TS48', N'Làm lạnh sâu', NULL, N'Chuỗi'),
  ('TS49', N'Khối lượng giặt', NULL, N'Chuỗi'),
  ('TS50', N'Loại máy', NULL, N'Chuỗi'),
  ('TS51', N'Tốc độ vắt', NULL, N'Chuỗi'),
  ('TS52', N'Số chương trình', NULL, N'Chuỗi'),
  ('TS53', N'Công nghệ giặt', NULL, N'Chuỗi'),
  ('TS54', N'Lồng giặt', NULL, N'Chuỗi'),
  ('TS55', N'Tính năng', NULL, N'Chuỗi'),
  ('TS56', N'Loại', NULL, N'Chuỗi'),
  ('TS57', N'Bình nước', NULL, N'Chuỗi'),
  ('TS58', N'Mặt đế', NULL, N'Chuỗi'),
  ('TS59', N'Lượng hơi', NULL, N'Chuỗi'),
  ('TS60', N'Xả cặn', NULL, N'Chuỗi'),
  ('TS61', N'Trọng lượng', NULL, N'Chuỗi'),
  ('TS62', N'Thời gian làm nóng', NULL, N'Chuỗi'),
  ('TS63', N'Chế độ nhiệt', NULL, N'Chuỗi'),
  ('TS64', N'Hộp bụi', NULL, N'Chuỗi'),
  ('TS65', N'Độ ồn', NULL, N'Chuỗi'),
  ('TS66', N'Dây nguồn', NULL, N'Chuỗi'),
  ('TS67', N'Lực hút', NULL, N'Chuỗi'),
  ('TS68', N'Pin', NULL, N'Chuỗi'),
  ('TS69', N'Bộ lọc', NULL, N'Chuỗi'),
  ('TS70', N'Loại quạt', NULL, N'Chuỗi'),
  ('TS71', N'Số cánh', NULL, N'Chuỗi'),
  ('TS72', N'Số mức gió', NULL, N'Chuỗi'),
  ('TS73', N'Chế độ gió', NULL, N'Chuỗi'),
  ('TS74', N'Diện tích phòng', NULL, N'Chuỗi'),
  ('TS75', N'Lưu lượng gió', NULL, N'Chuỗi'),
  ('TS76', N'CADR bụi', NULL, N'Chuỗi'),
  ('TS77', N'Cảm biến', NULL, N'Chuỗi'),
  ('TS78', N'Lọc bụi', NULL, N'Chuỗi'),
  ('TS79', N'Chế độ', NULL, N'Chuỗi'),
  ('TS80', N'CADR', NULL, N'Chuỗi'),
  ('TS81', N'Công suất làm lạnh', NULL, N'Chuỗi'),
  ('TS82', N'Phạm vi phòng', NULL, N'Chuỗi'),
  ('TS83', N'Lọc khí', NULL, N'Chuỗi'),
  ('TS84', N'Đảo gió', NULL, N'Chuỗi'),
  ('TS85', N'Độ ồn dàn lạnh', NULL, N'Chuỗi');

-- ===== NhomThongSo =====
INSERT INTO NhomThongSo (MaNhom, MaTS, BatBuoc, ThuTu) VALUES
  ('NH01', 'TS01', 1, 1),
  ('NH01', 'TS02', 1, 2),
  ('NH01', 'TS03', 0, 3),
  ('NH01', 'TS04', 0, 4),
  ('NH01', 'TS05', 0, 5),
  ('NH01', 'TS06', 0, 6),
  ('NH01', 'TS07', 0, 7),
  ('NH01', 'TS08', 0, 8),
  ('NH02', 'TS09', 1, 1),
  ('NH02', 'TS10', 0, 2),
  ('NH02', 'TS11', 0, 3),
  ('NH02', 'TS03', 1, 4),
  ('NH02', 'TS05', 0, 5),
  ('NH02', 'TS12', 0, 6),
  ('NH02', 'TS13', 0, 7),
  ('NH02', 'TS14', 0, 8),
  ('NH02', 'TS15', 0, 9),
  ('NH02', 'TS16', 0, 10),
  ('NH02', 'TS17', 0, 11),
  ('NH02', 'TS18', 0, 12),
  ('NH02', 'TS19', 0, 13),
  ('NH03', 'TS01', 1, 1),
  ('NH03', 'TS05', 1, 2),
  ('NH03', 'TS20', 1, 3),
  ('NH03', 'TS21', 0, 4),
  ('NH03', 'TS07', 0, 5),
  ('NH03', 'TS22', 0, 6),
  ('NH03', 'TS23', 0, 7),
  ('NH03', 'TS24', 0, 8),
  ('NH03', 'TS25', 0, 9),
  ('NH04', 'TS05', 1, 1),
  ('NH04', 'TS26', 0, 2),
  ('NH04', 'TS27', 0, 3),
  ('NH04', 'TS28', 1, 4),
  ('NH04', 'TS29', 1, 5),
  ('NH04', 'TS30', 1, 6),
  ('NH04', 'TS31', 0, 7),
  ('NH05', 'TS32', 0, 1),
  ('NH05', 'TS33', 1, 2),
  ('NH05', 'TS34', 1, 3),
  ('NH05', 'TS35', 0, 4),
  ('NH05', 'TS36', 0, 5),
  ('NH05', 'TS14', 0, 6),
  ('NH05', 'TS37', 0, 7),
  ('NH05', 'TS38', 0, 8),
  ('NH05', 'TS39', 0, 9),
  ('NH05', 'TS40', 0, 10),
  ('NH05', 'TS41', 0, 11),
  ('NH06', 'TS01', 1, 1),
  ('NH06', 'TS42', 0, 2),
  ('NH06', 'TS34', 1, 3),
  ('NH06', 'TS43', 0, 4),
  ('NH06', 'TS44', 0, 5),
  ('NH06', 'TS33', 0, 6),
  ('NH06', 'TS45', 0, 7),
  ('NH06', 'TS46', 0, 8),
  ('NH06', 'TS47', 0, 9),
  ('NH06', 'TS48', 0, 10),
  ('NH06', 'TS14', 0, 11),
  ('NH07', 'TS49', 1, 1),
  ('NH07', 'TS50', 1, 2),
  ('NH07', 'TS34', 1, 3),
  ('NH07', 'TS51', 0, 4),
  ('NH07', 'TS52', 0, 5),
  ('NH07', 'TS53', 1, 6),
  ('NH07', 'TS54', 0, 7),
  ('NH07', 'TS14', 0, 8),
  ('NH07', 'TS55', 0, 9),
  ('NH08', 'TS56', 1, 1),
  ('NH08', 'TS05', 1, 2),
  ('NH08', 'TS57', 0, 3),
  ('NH08', 'TS58', 0, 4),
  ('NH08', 'TS59', 0, 5),
  ('NH08', 'TS60', 0, 6),
  ('NH08', 'TS61', 0, 7),
  ('NH08', 'TS62', 0, 8),
  ('NH08', 'TS63', 0, 9),
  ('NH09', 'TS56', 1, 1),
  ('NH09', 'TS05', 0, 2),
  ('NH09', 'TS64', 0, 3),
  ('NH09', 'TS65', 0, 4),
  ('NH09', 'TS66', 0, 5),
  ('NH09', 'TS14', 0, 6),
  ('NH09', 'TS67', 0, 7),
  ('NH09', 'TS68', 0, 8),
  ('NH09', 'TS69', 0, 9),
  ('NH09', 'TS61', 0, 10),
  ('NH10', 'TS70', 1, 1),
  ('NH10', 'TS05', 1, 2),
  ('NH10', 'TS71', 1, 3),
  ('NH10', 'TS72', 0, 4),
  ('NH10', 'TS20', 1, 5),
  ('NH10', 'TS07', 1, 6),
  ('NH10', 'TS73', 0, 7),
  ('NH11', 'TS74', 1, 1),
  ('NH11', 'TS75', 0, 2),
  ('NH11', 'TS76', 0, 3),
  ('NH11', 'TS69', 1, 4),
  ('NH11', 'TS77', 1, 5),
  ('NH11', 'TS65', 0, 6),
  ('NH11', 'TS05', 0, 7),
  ('NH11', 'TS78', 0, 8),
  ('NH11', 'TS79', 0, 9),
  ('NH11', 'TS80', 0, 10),
  ('NH12', 'TS81', 1, 1),
  ('NH12', 'TS34', 1, 2),
  ('NH12', 'TS82', 1, 3),
  ('NH12', 'TS83', 0, 4),
  ('NH12', 'TS56', 0, 5),
  ('NH12', 'TS44', 0, 6),
  ('NH12', 'TS75', 0, 7),
  ('NH12', 'TS24', 0, 8),
  ('NH12', 'TS84', 0, 9),
  ('NH12', 'TS85', 0, 10);

-- ===== GiaTriThongSo =====
INSERT INTO GiaTriThongSo (MaSP, MaTS, GiaTri) VALUES
  ('SP001', 'TS01', N'1.8 lít'),
  ('SP001', 'TS02', N'1D (Toả nhiệt từ 1 hướng)'),
  ('SP001', 'TS03', N'Cảm ứng'),
  ('SP001', 'TS04', N'Hợp kim nhôm phủ men Daikin'),
  ('SP002', 'TS01', N'1.8 lít'),
  ('SP002', 'TS02', N'3D (Toả nhiệt từ 3 hướng)'),
  ('SP002', 'TS05', N'1200 W'),
  ('SP002', 'TS06', N'14'),
  ('SP003', 'TS01', N'1.8 lít'),
  ('SP003', 'TS02', N'3D (Toả nhiệt từ 3 hướng)'),
  ('SP003', 'TS05', N'780 W'),
  ('SP003', 'TS03', N'Cảm ứng có màn hình hiển thị'),
  ('SP003', 'TS07', N'Tối đa 24 giờ'),
  ('SP004', 'TS01', N'1.8 lít'),
  ('SP004', 'TS02', N'Nấu cao tần'),
  ('SP004', 'TS05', N'1300 W'),
  ('SP004', 'TS03', N'Cảm ứng có màn hình hiển thị'),
  ('SP004', 'TS08', N'Bạc'),
  ('SP005', 'TS09', N'Bếp từ đôi'),
  ('SP005', 'TS10', N'Kính Ultra Vitro Ceramic'),
  ('SP005', 'TS11', N'Tối đa 2200 W'),
  ('SP005', 'TS03', N'Cảm ứng'),
  ('SP006', 'TS09', N'Bếp từ đơn'),
  ('SP006', 'TS05', N'2000 W'),
  ('SP006', 'TS03', N'Cảm ứng, đèn LED'),
  ('SP006', 'TS12', N'10 mức'),
  ('SP006', 'TS13', N'Kính pha lê'),
  ('SP006', 'TS14', N'270 x 310 x 65 mm'),
  ('SP007', 'TS09', N'Bếp từ đôi'),
  ('SP007', 'TS15', N'3800 W'),
  ('SP007', 'TS16', N'2000 W (Booster 2200 W)'),
  ('SP007', 'TS13', N'Schott Ceran'),
  ('SP007', 'TS03', N'Cảm ứng có màn hình hiển thị'),
  ('SP007', 'TS17', N'Lắp âm'),
  ('SP008', 'TS09', N'Bếp từ đơn'),
  ('SP008', 'TS05', N'2000 W'),
  ('SP008', 'TS03', N'Cảm ứng'),
  ('SP008', 'TS13', N'Kính cường lực'),
  ('SP008', 'TS18', N'10 mức'),
  ('SP008', 'TS19', N'Tối đa 99 phút'),
  ('SP009', 'TS01', N'5.2 lít'),
  ('SP009', 'TS05', N'1500 W'),
  ('SP009', 'TS20', N'Nút nhấn, màn hình LED'),
  ('SP009', 'TS21', N'200 °C'),
  ('SP009', 'TS07', N'Tối đa 60 phút'),
  ('SP010', 'TS01', N'6 lít'),
  ('SP010', 'TS05', N'1750 W'),
  ('SP010', 'TS20', N'2 núm xoay'),
  ('SP010', 'TS22', N'80–200 °C'),
  ('SP010', 'TS07', N'1–60 phút'),
  ('SP011', 'TS01', N'8 lít'),
  ('SP011', 'TS05', N'1700 W'),
  ('SP011', 'TS20', N'Cảm ứng có màn hình hiển thị'),
  ('SP011', 'TS23', N'10 chế độ tự động'),
  ('SP011', 'TS24', N'Rapid Air'),
  ('SP012', 'TS01', N'12.5 lít'),
  ('SP012', 'TS05', N'1600 W'),
  ('SP012', 'TS20', N'Cảm ứng có màn hình hiển thị'),
  ('SP012', 'TS23', N'16 chế độ'),
  ('SP012', 'TS24', N'Rapid Air'),
  ('SP012', 'TS25', N'6 món chiên nướng'),
  ('SP013', 'TS05', N'380 W'),
  ('SP013', 'TS26', N'4'),
  ('SP013', 'TS27', N'Sinh tố 1 lít, xay thịt 500 ml, xay hạt 300 ml'),
  ('SP013', 'TS28', N'2 tốc độ + nhồi'),
  ('SP013', 'TS29', N'Nhựa'),
  ('SP013', 'TS30', N'Thép không gỉ'),
  ('SP014', 'TS05', N'400 W'),
  ('SP014', 'TS26', N'3 (1.5 L, 0.3 L, 0.2 L)'),
  ('SP014', 'TS29', N'Thủy tinh'),
  ('SP014', 'TS28', N'2 tốc độ + nhồi'),
  ('SP014', 'TS30', N'Inox'),
  ('SP015', 'TS05', N'400 W'),
  ('SP015', 'TS28', N'2 chế độ xay'),
  ('SP015', 'TS29', N'Nhựa không mùi'),
  ('SP015', 'TS30', N'Thép không gỉ'),
  ('SP015', 'TS31', N'Nhựa ABS'),
  ('SP016', 'TS05', N'350 W'),
  ('SP016', 'TS26', N'2'),
  ('SP016', 'TS27', N'1 lít và 300 ml'),
  ('SP016', 'TS28', N'2 tốc độ + nhồi'),
  ('SP016', 'TS29', N'Nhựa'),
  ('SP016', 'TS30', N'Inox 201'),
  ('SP017', 'TS32', N'181 lít'),
  ('SP017', 'TS33', N'Ngăn đá trên'),
  ('SP017', 'TS34', N'Có'),
  ('SP017', 'TS35', N'49 lít'),
  ('SP017', 'TS36', N'132 lít'),
  ('SP017', 'TS14', N'134 x 54.5 x 55.5 cm'),
  ('SP018', 'TS37', N'217 lít'),
  ('SP018', 'TS35', N'56 lít'),
  ('SP018', 'TS36', N'161 lít'),
  ('SP018', 'TS33', N'Ngăn đá trên'),
  ('SP018', 'TS34', N'Có'),
  ('SP018', 'TS38', N'Linear Cooling, Multi Air Flow'),
  ('SP019', 'TS37', N'212 lít'),
  ('SP019', 'TS33', N'Ngăn đá trên'),
  ('SP019', 'TS34', N'Twin Inverter'),
  ('SP019', 'TS38', N'Làm lạnh đa chiều'),
  ('SP019', 'TS39', N'Nano Fresh Ag+'),
  ('SP019', 'TS40', N'Đèn LED'),
  ('SP020', 'TS37', N'430 lít'),
  ('SP020', 'TS33', N'Nhiều cửa (4 cửa)'),
  ('SP020', 'TS34', N'Advanced Inverter'),
  ('SP020', 'TS38', N'Multi Air Flow'),
  ('SP020', 'TS41', N'-1°C đến 5°C'),
  ('SP021', 'TS01', N'240 lít'),
  ('SP021', 'TS42', N'2 ngăn, 2 cánh'),
  ('SP021', 'TS34', N'Không'),
  ('SP021', 'TS43', N'Đồng'),
  ('SP021', 'TS44', N'R600a'),
  ('SP022', 'TS01', N'362 lít'),
  ('SP022', 'TS33', N'Tủ nằm 2 cửa'),
  ('SP022', 'TS34', N'Có'),
  ('SP022', 'TS45', N'-24°C đến -12°C'),
  ('SP022', 'TS46', N'0°C đến 10°C'),
  ('SP022', 'TS47', N'Đến 100 giờ'),
  ('SP023', 'TS01', N'330 lít'),
  ('SP023', 'TS42', N'2 ngăn, 2 cánh'),
  ('SP023', 'TS34', N'Không'),
  ('SP023', 'TS48', N'Extra Freezing, đến -30 °C'),
  ('SP023', 'TS43', N'Đồng'),
  ('SP023', 'TS44', N'R600a'),
  ('SP024', 'TS01', N'162 lít'),
  ('SP024', 'TS42', N'1 ngăn, 1 cánh'),
  ('SP024', 'TS34', N'Không'),
  ('SP024', 'TS43', N'Đồng'),
  ('SP024', 'TS44', N'R600a'),
  ('SP024', 'TS14', N'814 x 866 x 532 mm'),
  ('SP025', 'TS49', N'9 kg'),
  ('SP025', 'TS50', N'Cửa trước (lồng ngang)'),
  ('SP025', 'TS34', N'Inverter Direct Drive'),
  ('SP025', 'TS51', N'1200 vòng/phút'),
  ('SP025', 'TS52', N'10'),
  ('SP025', 'TS53', N'6 Motion DD, giặt hơi nước'),
  ('SP026', 'TS49', N'10.5 kg'),
  ('SP026', 'TS50', N'Cửa trước (lồng ngang)'),
  ('SP026', 'TS34', N'Động cơ Inverter BLDC'),
  ('SP026', 'TS52', N'16'),
  ('SP026', 'TS53', N'Fuzzy Logic, Steam Wash'),
  ('SP026', 'TS54', N'Thép không gỉ'),
  ('SP027', 'TS49', N'8.5 kg'),
  ('SP027', 'TS50', N'Cửa trước (lồng ngang)'),
  ('SP027', 'TS34', N'Có, động cơ BLDC'),
  ('SP027', 'TS52', N'10'),
  ('SP027', 'TS53', N'Color Care, Real Inverter'),
  ('SP027', 'TS14', N'595 x 530 x 850 mm'),
  ('SP028', 'TS49', N'9 kg'),
  ('SP028', 'TS50', N'Cửa trước (lồng ngang)'),
  ('SP028', 'TS34', N'Có'),
  ('SP028', 'TS53', N'StainMaster+ giặt nước nóng 40–90°C'),
  ('SP028', 'TS55', N'AI Smart Wash, ActiveFoam'),
  ('SP029', 'TS56', N'Bàn ủi hơi nước'),
  ('SP029', 'TS05', N'2000 W'),
  ('SP029', 'TS57', N'250 ml'),
  ('SP029', 'TS58', N'Phủ chống dính'),
  ('SP029', 'TS59', N'20 g/phút, tăng cường 90 g'),
  ('SP030', 'TS56', N'Bàn ủi hơi nước'),
  ('SP030', 'TS05', N'2000 W'),
  ('SP030', 'TS57', N'0.2 lít'),
  ('SP030', 'TS58', N'Hợp kim phủ chống dính'),
  ('SP030', 'TS60', N'Có (nút trượt)'),
  ('SP030', 'TS61', N'1080 g'),
  ('SP031', 'TS56', N'Bàn ủi hơi nước đứng'),
  ('SP031', 'TS05', N'1800 W'),
  ('SP031', 'TS57', N'1.6 lít'),
  ('SP031', 'TS59', N'32 g/phút'),
  ('SP031', 'TS62', N'Khoảng 35 giây'),
  ('SP032', 'TS56', N'Bàn ủi hơi nước'),
  ('SP032', 'TS05', N'2000 W'),
  ('SP032', 'TS58', N'Phủ chống dính Ceramic'),
  ('SP032', 'TS63', N'5 chế độ'),
  ('SP032', 'TS61', N'1.07 kg'),
  ('SP033', 'TS56', N'Dạng hộp, có dây'),
  ('SP033', 'TS05', N'1800 W (hút 360 W)'),
  ('SP033', 'TS64', N'2 lít'),
  ('SP033', 'TS65', N'87 dB'),
  ('SP033', 'TS66', N'6 m, tự thu'),
  ('SP033', 'TS14', N'272 x 234 x 407 mm'),
  ('SP034', 'TS56', N'Không dây cầm tay'),
  ('SP034', 'TS05', N'350 W'),
  ('SP034', 'TS67', N'20.000 Pa'),
  ('SP034', 'TS64', N'0.6 lít'),
  ('SP034', 'TS68', N'2500 mAh, khoảng 60 phút'),
  ('SP034', 'TS69', N'5 lớp, HEPA'),
  ('SP035', 'TS56', N'Dạng hộp, có dây'),
  ('SP035', 'TS05', N'2200 W (hút 230 W)'),
  ('SP035', 'TS64', N'2 lít'),
  ('SP035', 'TS69', N'HEPA H13'),
  ('SP035', 'TS65', N'Khoảng 80 dB'),
  ('SP035', 'TS66', N'7 m'),
  ('SP036', 'TS56', N'Cầm tay không dây'),
  ('SP036', 'TS67', N'17.000 Pa'),
  ('SP036', 'TS68', N'2500 mAh, khoảng 45 phút'),
  ('SP036', 'TS69', N'3 lớp, HEPA'),
  ('SP036', 'TS65', N'Dưới 79 dB'),
  ('SP036', 'TS61', N'1.2 kg'),
  ('SP037', 'TS70', N'Quạt đứng'),
  ('SP037', 'TS05', N'60 W'),
  ('SP037', 'TS71', N'8 cánh, sải 35 cm'),
  ('SP037', 'TS72', N'5 mức'),
  ('SP037', 'TS20', N'Cảm ứng và remote'),
  ('SP037', 'TS07', N'Tối đa 9 giờ'),
  ('SP038', 'TS70', N'Quạt đứng, động cơ DC inverter'),
  ('SP038', 'TS05', N'33 W'),
  ('SP038', 'TS71', N'7'),
  ('SP038', 'TS72', N'32'),
  ('SP038', 'TS20', N'Remote'),
  ('SP038', 'TS07', N'Tối đa 12 giờ'),
  ('SP039', 'TS70', N'Quạt đứng, cao tối đa 1.3 m'),
  ('SP039', 'TS05', N'50 W'),
  ('SP039', 'TS71', N'5'),
  ('SP039', 'TS72', N'3 mức + Natural, Sleep, Quiet'),
  ('SP039', 'TS20', N'Nút nhấn và núm xoay'),
  ('SP039', 'TS07', N'30/60/90/120 phút'),
  ('SP040', 'TS70', N'Quạt đứng / để bàn'),
  ('SP040', 'TS05', N'45 W'),
  ('SP040', 'TS71', N'5'),
  ('SP040', 'TS73', N'Thường, Tự nhiên, Ban đêm'),
  ('SP040', 'TS20', N'Remote và nút bấm'),
  ('SP040', 'TS07', N'Tối đa 8 giờ'),
  ('SP041', 'TS74', N'Tối đa 62 m²'),
  ('SP041', 'TS75', N'480 m³/giờ'),
  ('SP041', 'TS76', N'438 m³/giờ'),
  ('SP041', 'TS69', N'3 lớp, màng nanoHD plus'),
  ('SP041', 'TS77', N'Mùi, bụi, nhiệt độ, độ ẩm, ánh sáng'),
  ('SP041', 'TS65', N'16–52 dB'),
  ('SP042', 'TS74', N'30 m²'),
  ('SP042', 'TS05', N'23 W'),
  ('SP042', 'TS69', N'HEPA khử mùi + lọc bụi thô'),
  ('SP042', 'TS78', N'Siêu mịn PM 0.1'),
  ('SP042', 'TS79', N'6 chế độ'),
  ('SP042', 'TS77', N'5 cảm biến (bụi, PM2.5, mùi, nhiệt độ, độ ẩm)'),
  ('SP043', 'TS74', N'100 m²'),
  ('SP043', 'TS69', N'HEPA H13'),
  ('SP043', 'TS05', N'70 W'),
  ('SP043', 'TS77', N'PM 1.0'),
  ('SP043', 'TS65', N'20 - 31 dB'),
  ('SP044', 'TS74', N'Khoảng 35 m²'),
  ('SP044', 'TS80', N'320 m³/giờ'),
  ('SP044', 'TS69', N'HEPA H13, 3 lớp'),
  ('SP044', 'TS05', N'29 W'),
  ('SP044', 'TS77', N'Laser đo chất lượng không khí'),
  ('SP045', 'TS81', N'1 HP - 8.800 BTU'),
  ('SP045', 'TS34', N'Dual Inverter'),
  ('SP045', 'TS82', N'Dưới 15 m²'),
  ('SP045', 'TS83', N'Màng lọc PM2.5'),
  ('SP045', 'TS56', N'1 chiều'),
  ('SP046', 'TS81', N'1 HP - 9.000 BTU'),
  ('SP046', 'TS34', N'Advanced Inverter'),
  ('SP046', 'TS82', N'Dưới 15 m²'),
  ('SP046', 'TS44', N'R32'),
  ('SP046', 'TS75', N'650 m³/h'),
  ('SP046', 'TS24', N'Turbo, iClean'),
  ('SP047', 'TS81', N'1 HP - 9.000 BTU'),
  ('SP047', 'TS34', N'Digital Inverter Boost'),
  ('SP047', 'TS82', N'Dưới 15 m²'),
  ('SP047', 'TS83', N'Easy Filter Plus'),
  ('SP047', 'TS84', N'4 hướng'),
  ('SP047', 'TS56', N'1 chiều'),
  ('SP048', 'TS81', N'1 HP - 9.000 BTU'),
  ('SP048', 'TS34', N'Có'),
  ('SP048', 'TS82', N'15 - 20 m²'),
  ('SP048', 'TS44', N'R32'),
  ('SP048', 'TS85', N'32 - 40.5 dB'),
  ('SP049', 'TS01', N'245 lít'),
  ('SP049', 'TS34', N'Có'),
  ('SP049', 'TS44', N'R600a'),
  ('SP050', 'TS01', N'271 lít'),
  ('SP050', 'TS42', N'2 ngăn, 2 cánh'),
  ('SP050', 'TS34', N'Không'),
  ('SP050', 'TS43', N'Đồng'),
  ('SP050', 'TS44', N'R600a');

INSERT INTO GiaTriThongSo (MaSP, MaTS, GiaTri) VALUES
  ('SP051', 'TS01', N'1.8 lít'),
  ('SP051', 'TS02', N'2D (nhiệt từ 2 hướng)'),
  ('SP051', 'TS03', N'Nút nhấn'),
  ('SP051', 'TS04', N'Phủ chống dính Poly-flon'),
  ('SP051', 'TS05', N'700 W'),
  ('SP051', 'TS08', N'Xám'),
  ('SP052', 'TS01', N'1.8 lít'),
  ('SP052', 'TS02', N'3D (tỏa nhiệt từ 3 hướng)'),
  ('SP052', 'TS03', N'Nút gạt'),
  ('SP052', 'TS04', N'Hợp kim dày 1 mm, phủ chống dính'),
  ('SP052', 'TS05', N'700 W'),
  ('SP052', 'TS06', N'Nấu, hấp, giữ ấm'),
  ('SP052', 'TS08', N'Xám'),
  ('SP053', 'TS01', N'1.5 lít'),
  ('SP053', 'TS02', N'Cao tần (IH)'),
  ('SP053', 'TS03', N'Phím cảm ứng, màn hình LED'),
  ('SP053', 'TS04', N'7 lớp chống dính Whitford'),
  ('SP053', 'TS05', N'1200 W'),
  ('SP053', 'TS07', N'Có'),
  ('SP053', 'TS08', N'Đồng'),
  ('SP054', 'TS01', N'1.8 lít'),
  ('SP054', 'TS02', N'3D (tỏa nhiệt từ 3 hướng)'),
  ('SP054', 'TS03', N'Nút nhấn cơ học'),
  ('SP054', 'TS04', N'5 lớp hợp kim nhôm, chống dính Bakuhanseki'),
  ('SP054', 'TS05', N'600 W'),
  ('SP054', 'TS08', N'Xám đen'),
  ('SP055', 'TS09', N'Bếp từ đơn'),
  ('SP055', 'TS10', N'Kính Ceramic'),
  ('SP055', 'TS03', N'Cảm ứng'),
  ('SP055', 'TS05', N'2000 W'),
  ('SP055', 'TS18', N'8 mức gia nhiệt'),
  ('SP055', 'TS19', N'0–3 tiếng'),
  ('SP056', 'TS09', N'Bếp từ đơn'),
  ('SP056', 'TS10', N'Kính chịu nhiệt'),
  ('SP056', 'TS03', N'Cảm ứng, có màn hình hiển thị'),
  ('SP056', 'TS05', N'2000 W'),
  ('SP057', 'TS09', N'Bếp từ đơn'),
  ('SP057', 'TS10', N'Kính Ceramic Hegon'),
  ('SP057', 'TS03', N'Cảm ứng'),
  ('SP057', 'TS05', N'2000 W'),
  ('SP057', 'TS19', N'Có'),
  ('SP058', 'TS09', N'Bếp từ đơn'),
  ('SP058', 'TS10', N'Kính cường lực'),
  ('SP058', 'TS03', N'Cảm ứng, màn hình LED'),
  ('SP058', 'TS05', N'1500 W'),
  ('SP058', 'TS19', N'Có'),
  ('SP058', 'TS14', N'280 x 68 x 350 mm'),
  ('SP059', 'TS01', N'3.5 lít'),
  ('SP059', 'TS05', N'1450 W'),
  ('SP059', 'TS20', N'2 nút xoay'),
  ('SP059', 'TS24', N'Rapid Hot Air'),
  ('SP060', 'TS01', N'11 lít'),
  ('SP060', 'TS05', N'2000 W'),
  ('SP060', 'TS20', N'Cảm ứng'),
  ('SP060', 'TS21', N'200°C'),
  ('SP060', 'TS07', N'Có'),
  ('SP060', 'TS23', N'8 chương trình cài sẵn'),
  ('SP060', 'TS24', N'Rapid Air, quạt đối lưu, lồng quay'),
  ('SP060', 'TS25', N'Khay nướng, lồng quay, giỏ chiên, xiên nướng'),
  ('SP061', 'TS01', N'10.5 lít'),
  ('SP061', 'TS05', N'2000 W'),
  ('SP061', 'TS20', N'Cảm ứng'),
  ('SP061', 'TS23', N'10 chương trình'),
  ('SP061', 'TS24', N'Gia nhiệt kép, đối lưu 360 độ'),
  ('SP062', 'TS01', N'5.5 lít'),
  ('SP062', 'TS05', N'1700 W'),
  ('SP062', 'TS20', N'Cảm ứng có màn hình'),
  ('SP062', 'TS21', N'200°C'),
  ('SP062', 'TS23', N'7 chế độ cài sẵn (khoai tây, bít tết, bánh, thịt, cá, pizza, gà)'),
  ('SP062', 'TS24', N'Rapid Hot Air'),
  ('SP063', 'TS05', N'700 W'),
  ('SP063', 'TS30', N'6 cánh, thép không gỉ SUS 301'),
  ('SP063', 'TS31', N'Nhựa'),
  ('SP063', 'TS28', N'3 tốc độ, 3 chương trình xay'),
  ('SP063', 'TS29', N'Nhựa'),
  ('SP064', 'TS05', N'500 W'),
  ('SP064', 'TS26', N'2'),
  ('SP064', 'TS27', N'1.5 lít'),
  ('SP064', 'TS28', N'5 mức + 1 chế độ nhồi'),
  ('SP064', 'TS29', N'Thủy tinh (cối lớn), nhựa (cối nhỏ)'),
  ('SP064', 'TS30', N'4 cánh 2 tầng'),
  ('SP065', 'TS05', N'700 W'),
  ('SP065', 'TS26', N'2'),
  ('SP065', 'TS28', N'5 tốc độ + 1 chế độ nhồi'),
  ('SP065', 'TS29', N'Nhựa kháng vỡ'),
  ('SP065', 'TS30', N'4 cánh'),
  ('SP066', 'TS05', N'600 W'),
  ('SP066', 'TS26', N'3'),
  ('SP066', 'TS27', N'1.5 lít (cối lớn)'),
  ('SP066', 'TS28', N'2 mức'),
  ('SP066', 'TS29', N'Thủy tinh'),
  ('SP066', 'TS30', N'6 cánh, thép không gỉ'),
  ('SP066', 'TS31', N'Thép không gỉ + nhựa ABS'),
  ('SP067', 'TS37', N'247 lít'),
  ('SP067', 'TS33', N'Ngăn đá trên, 2 cửa'),
  ('SP067', 'TS34', N'Có'),
  ('SP067', 'TS35', N'52 lít'),
  ('SP067', 'TS36', N'195 lít'),
  ('SP067', 'TS14', N'Cao 1670 mm, rộng 545 mm'),
  ('SP067', 'TS38', N'Multi Airflow'),
  ('SP067', 'TS40', N'Đèn LED'),
  ('SP068', 'TS37', N'194 lít'),
  ('SP068', 'TS33', N'Ngăn đá trên, 2 cửa'),
  ('SP068', 'TS34', N'Origin Inverter'),
  ('SP068', 'TS35', N'62 lít'),
  ('SP068', 'TS38', N'Multi Air Flow'),
  ('SP068', 'TS39', N'PureBio Ag+'),
  ('SP068', 'TS40', N'Đèn LED'),
  ('SP069', 'TS37', N'208 lít'),
  ('SP069', 'TS33', N'Ngăn đá trên'),
  ('SP069', 'TS34', N'Digital Inverter'),
  ('SP069', 'TS35', N'53 lít'),
  ('SP069', 'TS36', N'155 lít'),
  ('SP069', 'TS38', N'All-Around Cooling, No Frost'),
  ('SP069', 'TS39', N'Lọc than hoạt tính'),
  ('SP070', 'TS32', N'143 lít'),
  ('SP070', 'TS37', N'130 lít'),
  ('SP070', 'TS33', N'Ngăn đá trên'),
  ('SP070', 'TS34', N'Không'),
  ('SP070', 'TS35', N'36 lít'),
  ('SP070', 'TS36', N'94 lít'),
  ('SP070', 'TS14', N'124 x 48 x 56.5 cm'),
  ('SP070', 'TS38', N'Làm lạnh đa chiều'),
  ('SP070', 'TS39', N'Nano Fresh Ag+'),
  ('SP070', 'TS40', N'Đèn LED'),
  ('SP071', 'TS37', N'253 lít'),
  ('SP071', 'TS33', N'Ngăn đá trên'),
  ('SP071', 'TS34', N'Origin Inverter'),
  ('SP071', 'TS35', N'61 lít'),
  ('SP071', 'TS38', N'Làm lạnh đa chiều'),
  ('SP071', 'TS39', N'PureBio Ag+'),
  ('SP071', 'TS40', N'Đèn LED'),
  ('SP072', 'TS37', N'458 lít'),
  ('SP072', 'TS33', N'Side by side'),
  ('SP072', 'TS34', N'Advanced Inverter'),
  ('SP072', 'TS35', N'173 lít'),
  ('SP072', 'TS36', N'285 lít'),
  ('SP072', 'TS38', N'Làm lạnh đa chiều'),
  ('SP072', 'TS39', N'Khoang nhôm kháng khuẩn'),
  ('SP072', 'TS40', N'Đèn LED'),
  ('SP073', 'TS01', N'106 lít'),
  ('SP073', 'TS42', N'4 ngăn, 1 cánh'),
  ('SP073', 'TS34', N'Không'),
  ('SP073', 'TS43', N'Hợp kim'),
  ('SP073', 'TS44', N'R600a'),
  ('SP073', 'TS33', N'Tủ đứng'),
  ('SP073', 'TS45', N'-30°C'),
  ('SP073', 'TS14', N'546 x 963 x 568 mm'),
  ('SP074', 'TS01', N'352 lít'),
  ('SP074', 'TS42', N'1 ngăn, 2 cánh'),
  ('SP074', 'TS34', N'Không'),
  ('SP074', 'TS44', N'R600a'),
  ('SP074', 'TS33', N'Tủ nằm ngang'),
  ('SP074', 'TS45', N'-30°C'),
  ('SP074', 'TS14', N'1304 x 890 x 670 mm'),
  ('SP075', 'TS01', N'291 lít'),
  ('SP075', 'TS42', N'1 ngăn, 1 cánh'),
  ('SP075', 'TS34', N'Có'),
  ('SP075', 'TS33', N'Tủ nằm 1 cửa'),
  ('SP076', 'TS01', N'165 lít'),
  ('SP076', 'TS34', N'Smart Inverter Compressor'),
  ('SP076', 'TS44', N'R600a'),
  ('SP076', 'TS33', N'Tủ đứng, 6 kệ + 1 ngăn kéo'),
  ('SP076', 'TS14', N'530 x 1300 x 600 mm'),
  ('SP077', 'TS49', N'8.5 kg'),
  ('SP077', 'TS50', N'Cửa trên (lồng đứng)'),
  ('SP077', 'TS34', N'Không'),
  ('SP077', 'TS51', N'700 vòng/phút'),
  ('SP077', 'TS53', N'Fuzzy Logic, luồng nước 3 chiều'),
  ('SP077', 'TS54', N'Thép không gỉ'),
  ('SP077', 'TS55', N'Khóa trẻ em, hẹn giờ'),
  ('SP078', 'TS49', N'9 kg'),
  ('SP078', 'TS50', N'Cửa trên (lồng đứng)'),
  ('SP078', 'TS34', N'Không'),
  ('SP078', 'TS52', N'8'),
  ('SP078', 'TS53', N'Fuzzy Logic, siêu sóng Greatwaves'),
  ('SP078', 'TS54', N'Thép không gỉ, ngôi sao pha lê'),
  ('SP078', 'TS55', N'Hẹn giờ, khóa trẻ em, tự khởi động lại, vệ sinh lồng I-Clean'),
  ('SP079', 'TS49', N'8 kg'),
  ('SP079', 'TS50', N'Cửa trên (lồng đứng)'),
  ('SP079', 'TS34', N'Không'),
  ('SP079', 'TS52', N'9'),
  ('SP079', 'TS53', N'Aroma+, mâm giặt kháng khuẩn ABT'),
  ('SP079', 'TS54', N'Thép không gỉ, Pillow'),
  ('SP079', 'TS14', N'94.4 x 58 x 52 cm'),
  ('SP079', 'TS55', N'Khóa trẻ em, thêm đồ khi giặt, hẹn giờ'),
  ('SP080', 'TS49', N'10 kg'),
  ('SP080', 'TS50', N'Cửa trước (lồng ngang)'),
  ('SP080', 'TS34', N'Có'),
  ('SP080', 'TS52', N'12'),
  ('SP080', 'TS53', N'Hơi nước Hygienic Care'),
  ('SP080', 'TS54', N'Thép không gỉ'),
  ('SP080', 'TS14', N'85 x 60 x 65.9 cm'),
  ('SP080', 'TS55', N'FullWash 45, Sanitise'),
  ('SP081', 'TS56', N'Bàn ủi hơi nước'),
  ('SP081', 'TS05', N'2000 W'),
  ('SP081', 'TS57', N'0.2 lít'),
  ('SP081', 'TS58', N'Hợp kim chống dính'),
  ('SP081', 'TS60', N'Có'),
  ('SP081', 'TS61', N'1.08 kg'),
  ('SP081', 'TS62', N'1–2 phút'),
  ('SP082', 'TS56', N'Bàn ủi hơi nước đứng'),
  ('SP082', 'TS05', N'1600 W'),
  ('SP082', 'TS57', N'1.4 lít'),
  ('SP082', 'TS60', N'Có'),
  ('SP082', 'TS61', N'4.35 kg'),
  ('SP083', 'TS56', N'Bàn ủi hơi nước'),
  ('SP083', 'TS05', N'2200 W'),
  ('SP083', 'TS58', N'Đế kép chống dính'),
  ('SP083', 'TS61', N'1.1 kg'),
  ('SP083', 'TS63', N'Chỉnh nhiệt và lượng hơi'),
  ('SP084', 'TS56', N'Bàn ủi hơi nước cầm tay'),
  ('SP084', 'TS05', N'1400 W'),
  ('SP084', 'TS57', N'120 ml'),
  ('SP084', 'TS58', N'Nhựa'),
  ('SP084', 'TS59', N'24 g/phút'),
  ('SP084', 'TS62', N'Khoảng 35 giây'),
  ('SP084', 'TS63', N'Max và ECO'),
  ('SP085', 'TS56', N'Dạng hộp, có dây'),
  ('SP085', 'TS05', N'1900 W'),
  ('SP085', 'TS64', N'1.5 lít'),
  ('SP085', 'TS65', N'72–82 dB'),
  ('SP085', 'TS66', N'6 m'),
  ('SP085', 'TS67', N'410 W'),
  ('SP085', 'TS69', N'Allergy H13'),
  ('SP085', 'TS61', N'5.3 kg'),
  ('SP086', 'TS56', N'Dạng hộp, có dây'),
  ('SP086', 'TS05', N'1600–1800 W'),
  ('SP086', 'TS64', N'1.3 lít'),
  ('SP086', 'TS65', N'82 dB'),
  ('SP086', 'TS66', N'6 m'),
  ('SP086', 'TS67', N'360 W'),
  ('SP086', 'TS69', N'Super Clean'),
  ('SP086', 'TS61', N'4.4 kg'),
  ('SP087', 'TS56', N'Cầm tay, không dây'),
  ('SP087', 'TS05', N'425 W'),
  ('SP087', 'TS64', N'0.6 lít'),
  ('SP087', 'TS65', N'75 dB'),
  ('SP087', 'TS67', N'150 AW'),
  ('SP087', 'TS68', N'8 x 2500 mAh, đến 90 phút (Eco)'),
  ('SP087', 'TS61', N'3.6 kg'),
  ('SP088', 'TS56', N'Không dây 2 trong 1 (dạng cây / cầm tay)'),
  ('SP088', 'TS05', N'130 W'),
  ('SP088', 'TS64', N'0.6 lít'),
  ('SP088', 'TS65', N'70 dB'),
  ('SP088', 'TS67', N'8.500 Pa'),
  ('SP088', 'TS68', N'3 x 2000 mAh, khoảng 22 phút'),
  ('SP088', 'TS69', N'HEPA + Pro-Cyclone 4 tầng'),
  ('SP088', 'TS61', N'1.5 kg'),
  ('SP089', 'TS70', N'Quạt đứng'),
  ('SP089', 'TS05', N'55 W'),
  ('SP089', 'TS71', N'5 cánh'),
  ('SP089', 'TS72', N'3 mức'),
  ('SP089', 'TS20', N'Núm vặn'),
  ('SP089', 'TS73', N'Đảo chiều'),
  ('SP089', 'TS07', N'Không có'),
  ('SP090', 'TS70', N'Quạt đứng DC inverter'),
  ('SP090', 'TS05', N'30 W'),
  ('SP090', 'TS71', N'9 cánh'),
  ('SP090', 'TS72', N'26 mức'),
  ('SP090', 'TS20', N'Phím bấm và remote'),
  ('SP090', 'TS07', N'Tối đa 12 giờ'),
  ('SP090', 'TS73', N'Natural, Sleep, Silent, Normal'),
  ('SP091', 'TS70', N'Quạt đứng thông minh'),
  ('SP091', 'TS05', N'38 W'),
  ('SP091', 'TS71', N'7 cánh'),
  ('SP091', 'TS72', N'3 mức'),
  ('SP091', 'TS20', N'App Mi Home, giọng nói'),
  ('SP091', 'TS73', N'Tự nhiên, thổi trực tiếp, ngủ'),
  ('SP091', 'TS07', N'Hẹn giờ bật/tắt qua app Mi Home'),
  ('SP092', 'TS70', N'Quạt đứng'),
  ('SP092', 'TS05', N'50 W'),
  ('SP092', 'TS71', N'7 cánh'),
  ('SP092', 'TS72', N'3 mức'),
  ('SP092', 'TS20', N'Cảm ứng và remote'),
  ('SP092', 'TS07', N'12 giờ'),
  ('SP092', 'TS73', N'Thường'),
  ('SP093', 'TS74', N'25–43 m²'),
  ('SP093', 'TS75', N'360 m³/giờ'),
  ('SP093', 'TS69', N'HEPA + than hoạt tính'),
  ('SP093', 'TS77', N'Bụi mịn PM2.5'),
  ('SP093', 'TS65', N'33.4 dB (ban đêm)'),
  ('SP093', 'TS05', N'33 W'),
  ('SP093', 'TS79', N'Tự động, ban đêm, điều khiển qua app Mi Home'),
  ('SP094', 'TS74', N'40 m²'),
  ('SP094', 'TS77', N'Không có'),
  ('SP094', 'TS69', N'3 lớp: lọc thô, HEPA H13, than hoạt tính'),
  ('SP094', 'TS05', N'45 W'),
  ('SP095', 'TS74', N'Đến 44 m²'),
  ('SP095', 'TS80', N'170 m³/giờ'),
  ('SP095', 'TS77', N'Không có'),
  ('SP095', 'TS69', N'NanoProtect HEPA 2 lớp'),
  ('SP095', 'TS65', N'19–49 dB'),
  ('SP095', 'TS05', N'12 W'),
  ('SP095', 'TS79', N'Ngủ, trung bình, Turbo; điều khiển qua app Air+'),
  ('SP096', 'TS74', N'Khoảng 40 m²'),
  ('SP096', 'TS75', N'320 m³/giờ'),
  ('SP096', 'TS69', N'3 lớp: lọc thô, HEPA, than hoạt tính'),
  ('SP096', 'TS77', N'Cảm biến bụi, đèn báo 3 màu'),
  ('SP096', 'TS05', N'50 W'),
  ('SP096', 'TS79', N'Hẹn giờ, khóa trẻ em, ion/UV'),
  ('SP097', 'TS81', N'1 HP - 9.000 BTU'),
  ('SP097', 'TS34', N'J-Tech Inverter'),
  ('SP097', 'TS82', N'Dưới 15 m²'),
  ('SP097', 'TS56', N'1 chiều (chỉ làm lạnh)'),
  ('SP097', 'TS24', N'Luồng gió Coanda, làm lạnh nhanh'),
  ('SP097', 'TS84', N'Lên/xuống'),
  ('SP098', 'TS81', N'1 HP - 9.040 BTU'),
  ('SP098', 'TS34', N'Có'),
  ('SP098', 'TS82', N'Dưới 15 m²'),
  ('SP098', 'TS83', N'nanoe'),
  ('SP098', 'TS56', N'1 chiều (chỉ làm lạnh)'),
  ('SP098', 'TS44', N'R-32'),
  ('SP098', 'TS24', N'ECO AI, điều khiển qua app Comfort Cloud'),
  ('SP099', 'TS81', N'1.5 HP - 12.300 BTU'),
  ('SP099', 'TS34', N'Có'),
  ('SP099', 'TS82', N'15–20 m²'),
  ('SP099', 'TS83', N'Phin lọc Enzyme Blue'),
  ('SP099', 'TS56', N'1 chiều (chỉ làm lạnh)'),
  ('SP099', 'TS44', N'R-32'),
  ('SP099', 'TS24', N'Luồng gió Coanda, Powerful'),
  ('SP100', 'TS81', N'1.5 HP - 12.000 BTU'),
  ('SP100', 'TS34', N'DC Hybrid Inverter'),
  ('SP100', 'TS82', N'15–20 m²'),
  ('SP100', 'TS83', N'Bộ lọc chống nấm mốc'),
  ('SP100', 'TS56', N'1 chiều (chỉ làm lạnh)'),
  ('SP100', 'TS24', N'Magic Coil, tự làm sạch, chế độ ECO');

-- ===== KhachHang  (mật khẩu mẫu: 123456) =====
INSERT INTO KhachHang (MaKH, HoTen, Email, SDT, MatKhau) VALUES
  ('KH01', N'Nguyễn Văn An', 'an@gmail.com', '0901234567', '123456'),
  ('KH02', N'Trần Thị Bích', 'bich@gmail.com', '0912345678', '123456'),
  ('KH03', N'Lê Hoàng Minh', 'minh@gmail.com', '0923456789', '123456'),
  ('KH04', N'Phạm Thu Hà', 'ha@gmail.com', '0934567890', '123456'),
  ('KH05', N'Võ Quốc Bảo', 'bao@gmail.com', '0945678901', '123456'),
  ('KH06', N'Đặng Mỹ Linh', 'linh@gmail.com', '0956789012', '123456');

-- ===== NhanVien  (admin@dgdm.vn / Admin@123 ; nv@dgdm.vn / 123456 ; tai@dgdm.vn / 123456) =====
INSERT INTO NhanVien (MaNV, HoTen, Email, MatKhau, VaiTro) VALUES
  ('NV01', N'Quản trị viên', 'admin@dgdm.vn', 'Admin@123', N'Admin'),
  ('NV02', N'Hoàng Thị Mai', 'nv@dgdm.vn', '123456', N'NhanVien'),
  ('NV03', N'Phan Văn Tài', 'tai@dgdm.vn', '123456', N'NhanVien');

-- ===== DiaChiGiaoHang (MaDC tự tăng, chèn đúng mã của dữ liệu mẫu) =====
SET IDENTITY_INSERT DiaChiGiaoHang ON;
INSERT INTO DiaChiGiaoHang (MaDC, MaKH, TenNguoiNhan, SDTNhan, DiaChi) VALUES
  (1, 'KH01', N'Nguyễn Văn An', '0901234567', N'12 Nguyễn Huệ, P. Bến Nghé, Q.1, TP. Hồ Chí Minh'),
  (2, 'KH01', N'Nguyễn Thị Lan', '0987654321', N'25 Trần Phú, P. Hải Châu, Đà Nẵng'),
  (3, 'KH02', N'Trần Thị Bích', '0912345678', N'88 Lý Thường Kiệt, Q. Hoàn Kiếm, Hà Nội'),
  (4, 'KH03', N'Lê Hoàng Minh', '0923456789', N'5 Hùng Vương, TP. Huế'),
  (5, 'KH04', N'Phạm Thu Hà', '0934567890', N'17 Trần Hưng Đạo, Q.5, TP. Hồ Chí Minh'),
  (6, 'KH06', N'Đặng Mỹ Linh', '0956789012', N'102 Nguyễn Trãi, Q. Thanh Xuân, Hà Nội'),
  (7, 'KH05', N'Võ Quốc Bảo', '0945678901', N'30 Lê Duẩn, TP. Cần Thơ');
SET IDENTITY_INSERT DiaChiGiaoHang OFF;

-- ===== DonHang (106 đơn: 7 đơn mẫu + đơn lịch sử 01/2025 – 09/2026 cho báo cáo doanh thu) =====
INSERT INTO DonHang (MaDH, MaKH, MaDC, MaNV, NgayDat, TongTien, TrangThai) VALUES
  ('DH2406200007', 'KH01', 1, 'NV02', '2024-06-20', 1990000, N'Đã giao'),
  ('DH2501020103', 'KH01', 1, 'NV03', '2025-01-02T10:31:00', 5990000, N'Đã giao'),
  ('DH2501050106', 'KH01', 1, 'NV02', '2025-01-05T16:36:00', 7990000, N'Đã giao'),
  ('DH2501070102', 'KH04', 5, 'NV03', '2025-01-07T19:24:00', 9980000, N'Đã giao'),
  ('DH2501110105', 'KH01', 1, 'NV02', '2025-01-11T13:07:00', 5990000, N'Đã giao'),
  ('DH2501120104', 'KH02', 3, 'NV02', '2025-01-12T13:04:00', 1890000, N'Đã hủy'),
  ('DH2501160101', 'KH02', 3, 'NV03', '2025-01-16T09:15:00', 15980000, N'Đã giao'),
  ('DH2502010111', 'KH04', 5, 'NV02', '2025-02-01T11:25:00', 9380000, N'Đã giao'),
  ('DH2502050112', 'KH04', 5, 'NV02', '2025-02-05T08:21:00', 690000, N'Đã giao'),
  ('DH2502070109', 'KH03', 4, 'NV03', '2025-02-07T15:04:00', 1890000, N'Đã giao'),
  ('DH2502080108', 'KH03', 4, 'NV02', '2025-02-08T12:15:00', 1098000, N'Đã hủy'),
  ('DH2502170110', 'KH04', 5, 'NV02', '2025-02-17T15:41:00', 7990000, N'Đã giao'),
  ('DH2502270107', 'KH05', 7, 'NV03', '2025-02-27T18:22:00', 7990000, N'Đã giao'),
  ('DH2503070115', 'KH02', 3, 'NV03', '2025-03-07T13:35:00', 11980000, N'Đã giao'),
  ('DH2503080114', 'KH02', 3, 'NV02', '2025-03-08T09:55:00', 13980000, N'Đã giao'),
  ('DH2503120117', 'KH05', 7, 'NV02', '2025-03-12T08:29:00', 690000, N'Đã giao'),
  ('DH2503130113', 'KH05', 7, 'NV03', '2025-03-13T08:53:00', 7880000, N'Đã giao'),
  ('DH2503200116', 'KH03', 4, 'NV03', '2025-03-20T11:50:00', 1890000, N'Đã giao'),
  ('DH2504040119', 'KH05', 7, 'NV03', '2025-04-04T08:34:00', 1990000, N'Đã giao'),
  ('DH2504130120', 'KH02', 3, 'NV02', '2025-04-13T17:37:00', 6680000, N'Đã hủy'),
  ('DH2504270118', 'KH03', 4, 'NV03', '2025-04-27T13:48:00', 7490000, N'Đã giao'),
  ('DH2505110121', 'KH03', 4, 'NV03', '2025-05-11T13:17:00', 8680000, N'Đã giao'),
  ('DH2505210123', 'KH04', 5, 'NV02', '2025-05-21T10:48:00', 13980000, N'Đã giao'),
  ('DH2505220124', 'KH04', 5, 'NV02', '2025-05-22T15:06:00', 1890000, N'Đã giao'),
  ('DH2505230122', 'KH01', 1, 'NV02', '2025-05-23T18:27:00', 5990000, N'Đã hủy'),
  ('DH2506040129', 'KH03', 4, 'NV03', '2025-06-04T11:46:00', 1890000, N'Đã giao'),
  ('DH2506090126', 'KH01', 1, 'NV02', '2025-06-09T19:42:00', 549000, N'Đã giao'),
  ('DH2506220128', 'KH01', 1, 'NV03', '2025-06-22T15:21:00', 17970000, N'Đã giao'),
  ('DH2506240127', 'KH01', 1, 'NV03', '2025-06-24T12:40:00', 1764000, N'Đã giao'),
  ('DH2506240125', 'KH03', 4, 'NV02', '2025-06-24T17:23:00', 1890000, N'Đã giao'),
  ('DH2507120132', 'KH05', 7, 'NV02', '2025-07-12T11:35:00', 1990000, N'Đã giao'),
  ('DH2507140130', 'KH03', 4, 'NV03', '2025-07-14T16:50:00', 7490000, N'Đã giao'),
  ('DH2507220133', 'KH03', 4, 'NV02', '2025-07-22T15:49:00', 14980000, N'Đã giao'),
  ('DH2507240131', 'KH05', 7, 'NV03', '2025-07-24T12:35:00', 549000, N'Đã giao'),
  ('DH2508020136', 'KH01', 1, 'NV03', '2025-08-02T11:33:00', 549000, N'Đã giao'),
  ('DH2508030139', 'KH04', 5, 'NV02', '2025-08-03T17:41:00', 9480000, N'Đã giao'),
  ('DH2508080137', 'KH05', 7, 'NV03', '2025-08-08T15:22:00', 11980000, N'Đã giao'),
  ('DH2508100135', 'KH01', 1, 'NV02', '2025-08-10T19:13:00', 8372000, N'Đã giao'),
  ('DH2508200138', 'KH03', 4, 'NV03', '2025-08-20T11:04:00', 7990000, N'Đã giao'),
  ('DH2508250134', 'KH06', 6, 'NV03', '2025-08-25T18:14:00', 2572000, N'Đã giao'),
  ('DH2509120145', 'KH03', 4, 'NV03', '2025-09-12T15:01:00', 7490000, N'Đã giao'),
  ('DH2509140144', 'KH01', 1, 'NV02', '2025-09-14T08:10:00', 3680000, N'Đã giao'),
  ('DH2509140142', 'KH03', 4, 'NV03', '2025-09-14T19:53:00', 5990000, N'Đã giao'),
  ('DH2509160141', 'KH05', 7, 'NV02', '2025-09-16T10:35:00', 3380000, N'Đã giao'),
  ('DH2509170143', 'KH06', 6, 'NV02', '2025-09-17T18:31:00', 7990000, N'Đã giao'),
  ('DH2509240140', 'KH02', 3, 'NV03', '2025-09-24T14:04:00', 7490000, N'Đã giao'),
  ('DH2510100147', 'KH05', 7, 'NV03', '2025-10-10T17:24:00', 882000, N'Đã giao'),
  ('DH2510120148', 'KH02', 3, 'NV03', '2025-10-12T11:10:00', 7990000, N'Đã giao'),
  ('DH2510160146', 'KH04', 5, 'NV03', '2025-10-16T18:22:00', 2439000, N'Đã giao'),
  ('DH2511010154', 'KH01', 1, 'NV02', '2025-11-01T15:40:00', 690000, N'Đã giao'),
  ('DH2511130149', 'KH02', 3, 'NV02', '2025-11-13T13:29:00', 1890000, N'Đã giao'),
  ('DH2511150152', 'KH03', 4, 'NV02', '2025-11-15T17:53:00', 6872000, N'Đã giao'),
  ('DH2511180150', 'KH02', 3, 'NV02', '2025-11-18T19:41:00', 9180000, N'Đã giao'),
  ('DH2511200153', 'KH03', 4, 'NV03', '2025-11-20T17:22:00', 5990000, N'Đã giao'),
  ('DH2511220151', 'KH04', 5, 'NV03', '2025-11-22T11:10:00', 1690000, N'Đã giao'),
  ('DH2512020158', 'KH03', 4, 'NV03', '2025-12-02T11:21:00', 5990000, N'Đã giao'),
  ('DH2512090155', 'KH06', 6, 'NV02', '2025-12-09T17:22:00', 15980000, N'Đã giao'),
  ('DH2512180160', 'KH03', 4, 'NV03', '2025-12-18T16:33:00', 549000, N'Đã giao'),
  ('DH2512190157', 'KH01', 1, 'NV03', '2025-12-19T11:31:00', 1690000, N'Đã giao'),
  ('DH2512240156', 'KH03', 4, 'NV02', '2025-12-24T15:34:00', 7490000, N'Đã giao'),
  ('DH2512250159', 'KH06', 6, 'NV03', '2025-12-25T11:02:00', 1764000, N'Đã giao'),
  ('DH2601010163', 'KH02', 3, 'NV03', '2026-01-01T17:00:00', 882000, N'Đã giao'),
  ('DH2601090164', 'KH06', 6, 'NV02', '2026-01-09T17:07:00', 7490000, N'Đã giao'),
  ('DH2601130162', 'KH03', 4, 'NV03', '2026-01-13T08:29:00', 1690000, N'Đã giao'),
  ('DH2601250161', 'KH01', 1, 'NV03', '2026-01-25T10:50:00', 13980000, N'Đã giao'),
  ('DH2602010167', 'KH05', 7, 'NV02', '2026-02-01T11:35:00', 9480000, N'Đã giao'),
  ('DH2602080168', 'KH01', 1, 'NV03', '2026-02-08T11:29:00', 3370000, N'Đã giao'),
  ('DH2602140165', 'KH02', 3, 'NV02', '2026-02-14T15:44:00', 8680000, N'Đã giao'),
  ('DH2602260166', 'KH03', 4, 'NV02', '2026-02-26T16:53:00', 7490000, N'Đã giao'),
  ('DH2603020172', 'KH02', 3, 'NV03', '2026-03-02T08:46:00', 6872000, N'Đã giao'),
  ('DH2603080170', 'KH01', 1, 'NV02', '2026-03-08T13:22:00', 13980000, N'Đã giao'),
  ('DH2603090169', 'KH01', 1, 'NV02', '2026-03-09T18:25:00', 882000, N'Đã giao'),
  ('DH2603170171', 'KH03', 4, 'NV03', '2026-03-17T16:22:00', 690000, N'Đã giao'),
  ('DH2603270173', 'KH01', 1, 'NV03', '2026-03-27T10:03:00', 1764000, N'Đã giao'),
  ('DH2604060175', 'KH03', 4, 'NV03', '2026-04-06T09:13:00', 549000, N'Đã giao'),
  ('DH2604120179', 'KH01', 1, 'NV03', '2026-04-12T16:02:00', 2439000, N'Đã giao'),
  ('DH2604160177', 'KH02', 3, 'NV03', '2026-04-16T11:17:00', 5990000, N'Đã giao'),
  ('DH2604180176', 'KH04', 5, 'NV03', '2026-04-18T09:23:00', 13980000, N'Đã giao'),
  ('DH2604210174', 'KH02', 3, 'NV03', '2026-04-21T12:41:00', 1990000, N'Đã giao'),
  ('DH2604230178', 'KH05', 7, 'NV03', '2026-04-23T19:53:00', 7490000, N'Đã giao'),
  ('DH2605100183', 'KH01', 1, 'NV02', '2026-05-10T19:27:00', 19470000, N'Đã giao'),
  ('DH2605150182', 'KH02', 3, 'NV03', '2026-05-15T14:53:00', 7490000, N'Đã giao'),
  ('DH2605150181', 'KH04', 5, 'NV02', '2026-05-15T17:07:00', 7490000, N'Đã giao'),
  ('DH2605240180', 'KH06', 6, 'NV02', '2026-05-24T19:37:00', 12670000, N'Đã giao'),
  ('DH2606030186', 'KH03', 4, 'NV02', '2026-06-03T19:31:00', 1990000, N'Đã giao'),
  ('DH2606060185', 'KH05', 7, 'NV02', '2026-06-06T12:24:00', 549000, N'Đã giao'),
  ('DH2606100187', 'KH05', 7, 'NV02', '2026-06-10T09:54:00', 7990000, N'Đã giao'),
  ('DH2606150188', 'KH03', 4, 'NV02', '2026-06-15T13:49:00', 690000, N'Đã giao'),
  ('DH2606190184', 'KH02', 3, 'NV03', '2026-06-19T12:30:00', 15980000, N'Đã giao'),
  ('DH2607070190', 'KH02', 3, 'NV03', '2026-07-07T15:12:00', 1990000, N'Đã giao'),
  ('DH2607080189', 'KH04', 5, 'NV03', '2026-07-08T11:24:00', 7990000, N'Đã giao'),
  ('DH2607080191', 'KH04', 5, 'NV02', '2026-07-08T16:23:00', 11270000, N'Đã giao'),
  ('DH2608010196', 'KH04', 5, 'NV03', '2026-08-01T15:41:00', 7990000, N'Đã giao'),
  ('DH2608070195', 'KH06', 6, 'NV02', '2026-08-07T16:10:00', 3380000, N'Đã giao'),
  ('DH2608130192', 'KH06', 6, 'NV02', '2026-08-13T11:04:00', 6872000, N'Đã giao'),
  ('DH2608220193', 'KH04', 5, 'NV02', '2026-08-22T11:45:00', 7980000, N'Đã giao'),
  ('DH2608220194', 'KH05', 7, 'NV03', '2026-08-22T14:54:00', 5990000, N'Đã giao'),
  ('DH2609010198', 'KH04', 5, 'NV02', '2026-09-01T11:05:00', 7990000, N'Đã giao'),
  ('DH2609030197', 'KH03', 4, 'NV03', '2026-09-03T16:16:00', 7990000, N'Đã giao'),
  ('DH2609160199', 'KH02', 3, 'NV03', '2026-09-16T08:41:00', 9680000, N'Đã hủy');
INSERT INTO DonHang (MaDH, MaKH, MaDC, MaNV, NgayDat, TongTien, TrangThai) VALUES
  ('DH2610050006', 'KH06', 6, 'NV02', '2026-10-05', 7990000, N'Đã giao'),
  ('DH2610090005', 'KH05', 7, 'NV03', '2026-10-09', 5990000, N'Đã hủy'),
  ('DH2610120004', 'KH04', 5, 'NV03', '2026-10-12', 882000, N'Đã giao'),
  ('DH2610150003', 'KH03', 4, 'NV02', '2026-10-15', 7990000, N'Đã giao'),
  ('DH2610180002', 'KH02', 3, 'NV02', '2026-10-18', 1690000, N'Đang giao'),
  ('DH2610190001', 'KH01', 1, NULL, '2026-10-19', 8539000, N'Chờ xử lý');

-- ===== ChiTietDonHang =====
INSERT INTO ChiTietDonHang (MaDH, MaSP, SoLuong, DonGia) VALUES
  ('DH2406200007', 'SP001', 1, 1990000),
  ('DH2501020103', 'SP045', 1, 5990000),
  ('DH2501050106', 'SP025', 1, 7990000),
  ('DH2501070102', 'SP001', 1, 1990000),
  ('DH2501070102', 'SP020', 1, 7990000),
  ('DH2501110105', 'SP045', 1, 5990000),
  ('DH2501120104', 'SP033', 1, 1890000),
  ('DH2501160101', 'SP020', 2, 7990000),
  ('DH2502010111', 'SP041', 1, 7490000),
  ('DH2502010111', 'SP033', 1, 1890000),
  ('DH2502050112', 'SP013', 1, 690000),
  ('DH2502070109', 'SP033', 1, 1890000),
  ('DH2502080108', 'SP029', 2, 549000),
  ('DH2502170110', 'SP020', 1, 7990000),
  ('DH2502270107', 'SP025', 1, 7990000),
  ('DH2503070115', 'SP045', 2, 5990000),
  ('DH2503080114', 'SP025', 1, 7990000),
  ('DH2503080114', 'SP021', 1, 5990000),
  ('DH2503120117', 'SP013', 1, 690000),
  ('DH2503130113', 'SP033', 1, 1890000),
  ('DH2503130113', 'SP045', 1, 5990000),
  ('DH2503200116', 'SP033', 1, 1890000),
  ('DH2504040119', 'SP001', 1, 1990000),
  ('DH2504130120', 'SP045', 1, 5990000),
  ('DH2504130120', 'SP013', 1, 690000),
  ('DH2504270118', 'SP005', 1, 7490000),
  ('DH2505110121', 'SP025', 1, 7990000),
  ('DH2505110121', 'SP013', 1, 690000),
  ('DH2505210123', 'SP025', 1, 7990000),
  ('DH2505210123', 'SP021', 1, 5990000),
  ('DH2505220124', 'SP033', 1, 1890000),
  ('DH2505230122', 'SP021', 1, 5990000),
  ('DH2506040129', 'SP033', 1, 1890000),
  ('DH2506090126', 'SP029', 1, 549000),
  ('DH2506220128', 'SP020', 2, 7990000),
  ('DH2506220128', 'SP001', 1, 1990000),
  ('DH2506240127', 'SP037', 2, 882000),
  ('DH2506240125', 'SP033', 1, 1890000),
  ('DH2507120132', 'SP001', 1, 1990000),
  ('DH2507140130', 'SP005', 1, 7490000),
  ('DH2507220133', 'SP005', 1, 7490000),
  ('DH2507220133', 'SP041', 1, 7490000),
  ('DH2507240131', 'SP029', 1, 549000),
  ('DH2508020136', 'SP029', 1, 549000),
  ('DH2508030139', 'SP041', 1, 7490000),
  ('DH2508030139', 'SP001', 1, 1990000),
  ('DH2508080137', 'SP021', 2, 5990000),
  ('DH2508100135', 'SP005', 1, 7490000),
  ('DH2508100135', 'SP037', 1, 882000),
  ('DH2508200138', 'SP025', 1, 7990000),
  ('DH2508250134', 'SP009', 1, 1690000),
  ('DH2508250134', 'SP037', 1, 882000),
  ('DH2509120145', 'SP041', 1, 7490000),
  ('DH2509140144', 'SP009', 1, 1690000),
  ('DH2509140144', 'SP001', 1, 1990000),
  ('DH2509140142', 'SP045', 1, 5990000),
  ('DH2509160141', 'SP009', 2, 1690000),
  ('DH2509170143', 'SP020', 1, 7990000),
  ('DH2509240140', 'SP041', 1, 7490000),
  ('DH2510100147', 'SP037', 1, 882000),
  ('DH2510120148', 'SP025', 1, 7990000),
  ('DH2510160146', 'SP033', 1, 1890000),
  ('DH2510160146', 'SP029', 1, 549000),
  ('DH2511010154', 'SP013', 1, 690000),
  ('DH2511130149', 'SP033', 1, 1890000),
  ('DH2511150152', 'SP045', 1, 5990000),
  ('DH2511150152', 'SP037', 1, 882000),
  ('DH2511180150', 'SP009', 1, 1690000),
  ('DH2511180150', 'SP041', 1, 7490000),
  ('DH2511200153', 'SP045', 1, 5990000),
  ('DH2511220151', 'SP009', 1, 1690000),
  ('DH2512020158', 'SP045', 1, 5990000),
  ('DH2512090155', 'SP020', 1, 7990000),
  ('DH2512090155', 'SP025', 1, 7990000),
  ('DH2512180160', 'SP029', 1, 549000),
  ('DH2512190157', 'SP009', 1, 1690000),
  ('DH2512240156', 'SP005', 1, 7490000),
  ('DH2512250159', 'SP037', 2, 882000),
  ('DH2601010163', 'SP037', 1, 882000),
  ('DH2601090164', 'SP005', 1, 7490000),
  ('DH2601130162', 'SP009', 1, 1690000),
  ('DH2601250161', 'SP025', 1, 7990000),
  ('DH2601250161', 'SP021', 1, 5990000),
  ('DH2602010167', 'SP041', 1, 7490000),
  ('DH2602010167', 'SP001', 1, 1990000),
  ('DH2602080168', 'SP013', 2, 690000),
  ('DH2602080168', 'SP001', 1, 1990000),
  ('DH2602140165', 'SP025', 1, 7990000),
  ('DH2602140165', 'SP013', 1, 690000),
  ('DH2602260166', 'SP041', 1, 7490000),
  ('DH2603020172', 'SP037', 1, 882000),
  ('DH2603020172', 'SP021', 1, 5990000),
  ('DH2603080170', 'SP025', 1, 7990000),
  ('DH2603080170', 'SP045', 1, 5990000),
  ('DH2603090169', 'SP037', 1, 882000),
  ('DH2603170171', 'SP013', 1, 690000),
  ('DH2603270173', 'SP037', 2, 882000),
  ('DH2604060175', 'SP029', 1, 549000),
  ('DH2604120179', 'SP029', 1, 549000),
  ('DH2604120179', 'SP033', 1, 1890000);
INSERT INTO ChiTietDonHang (MaDH, MaSP, SoLuong, DonGia) VALUES
  ('DH2604160177', 'SP021', 1, 5990000),
  ('DH2604180176', 'SP021', 1, 5990000),
  ('DH2604180176', 'SP025', 1, 7990000),
  ('DH2604210174', 'SP001', 1, 1990000),
  ('DH2604230178', 'SP005', 1, 7490000),
  ('DH2605100183', 'SP045', 2, 5990000),
  ('DH2605100183', 'SP041', 1, 7490000),
  ('DH2605150182', 'SP005', 1, 7490000),
  ('DH2605150181', 'SP041', 1, 7490000),
  ('DH2605240180', 'SP045', 2, 5990000),
  ('DH2605240180', 'SP013', 1, 690000),
  ('DH2606030186', 'SP001', 1, 1990000),
  ('DH2606060185', 'SP029', 1, 549000),
  ('DH2606100187', 'SP025', 1, 7990000),
  ('DH2606150188', 'SP013', 1, 690000),
  ('DH2606190184', 'SP025', 1, 7990000),
  ('DH2606190184', 'SP020', 1, 7990000),
  ('DH2607070190', 'SP001', 1, 1990000),
  ('DH2607080189', 'SP020', 1, 7990000),
  ('DH2607080191', 'SP033', 2, 1890000),
  ('DH2607080191', 'SP005', 1, 7490000),
  ('DH2608010196', 'SP020', 1, 7990000),
  ('DH2608070195', 'SP009', 2, 1690000),
  ('DH2608130192', 'SP021', 1, 5990000),
  ('DH2608130192', 'SP037', 1, 882000),
  ('DH2608220193', 'SP001', 1, 1990000),
  ('DH2608220193', 'SP045', 1, 5990000),
  ('DH2608220194', 'SP045', 1, 5990000),
  ('DH2609010198', 'SP025', 1, 7990000),
  ('DH2609030197', 'SP025', 1, 7990000),
  ('DH2609160199', 'SP009', 1, 1690000),
  ('DH2609160199', 'SP020', 1, 7990000),
  ('DH2610050006', 'SP025', 1, 7990000),
  ('DH2610090005', 'SP021', 1, 5990000),
  ('DH2610120004', 'SP037', 1, 882000),
  ('DH2610150003', 'SP020', 1, 7990000),
  ('DH2610180002', 'SP009', 1, 1690000),
  ('DH2610190001', 'SP025', 1, 7990000),
  ('DH2610190001', 'SP029', 1, 549000);

-- ===== ThanhToanDonHang (SoTien = TongTien của đơn) =====
SET IDENTITY_INSERT ThanhToanDonHang ON;
INSERT INTO ThanhToanDonHang (MaTT, MaDH, SoTien, NgayThanhToan, PhuongThuc, TrangThai) VALUES
  (1, 'DH2610150003', 7990000, '2026-10-15', N'COD', N'Đã thanh toán'),
  (2, 'DH2610120004', 882000, '2026-10-13', N'COD', N'Đã thanh toán'),
  (3, 'DH2610050006', 7990000, '2026-10-07', N'COD', N'Đã thanh toán'),
  (4, 'DH2610190001', 8539000, NULL, N'COD', N'Chưa thanh toán'),
  (5, 'DH2610180002', 1690000, NULL, N'COD', N'Chưa thanh toán'),
  (6, 'DH2406200007', 1990000, '2024-06-22', N'COD', N'Đã thanh toán'),
  (7, 'DH2501020103', 5990000, '2025-01-02', N'COD', N'Đã thanh toán'),
  (8, 'DH2501050106', 7990000, '2025-01-05', N'COD', N'Đã thanh toán'),
  (9, 'DH2501070102', 9980000, '2025-01-09', N'COD', N'Đã thanh toán'),
  (10, 'DH2501110105', 5990000, '2025-01-13', N'COD', N'Đã thanh toán'),
  (11, 'DH2501120104', 1890000, NULL, N'COD', N'Chưa thanh toán'),
  (12, 'DH2501160101', 15980000, '2025-01-16', N'COD', N'Đã thanh toán'),
  (13, 'DH2502010111', 9380000, '2025-02-03', N'COD', N'Đã thanh toán'),
  (14, 'DH2502050112', 690000, '2025-02-07', N'COD', N'Đã thanh toán'),
  (15, 'DH2502070109', 1890000, '2025-02-09', N'COD', N'Đã thanh toán'),
  (16, 'DH2502080108', 1098000, NULL, N'COD', N'Chưa thanh toán'),
  (17, 'DH2502170110', 7990000, '2025-02-17', N'COD', N'Đã thanh toán'),
  (18, 'DH2502270107', 7990000, '2025-03-01', N'COD', N'Đã thanh toán'),
  (19, 'DH2503070115', 11980000, '2025-03-07', N'COD', N'Đã thanh toán'),
  (20, 'DH2503080114', 13980000, '2025-03-10', N'COD', N'Đã thanh toán'),
  (21, 'DH2503120117', 690000, '2025-03-14', N'COD', N'Đã thanh toán'),
  (22, 'DH2503130113', 7880000, '2025-03-13', N'COD', N'Đã thanh toán'),
  (23, 'DH2503200116', 1890000, '2025-03-22', N'COD', N'Đã thanh toán'),
  (24, 'DH2504040119', 1990000, '2025-04-06', N'COD', N'Đã thanh toán'),
  (25, 'DH2504130120', 6680000, NULL, N'COD', N'Chưa thanh toán'),
  (26, 'DH2504270118', 7490000, '2025-04-27', N'COD', N'Đã thanh toán'),
  (27, 'DH2505110121', 8680000, '2025-05-13', N'COD', N'Đã thanh toán'),
  (28, 'DH2505210123', 13980000, '2025-05-23', N'COD', N'Đã thanh toán'),
  (29, 'DH2505220124', 1890000, '2025-05-22', N'COD', N'Đã thanh toán'),
  (30, 'DH2505230122', 5990000, NULL, N'COD', N'Chưa thanh toán'),
  (31, 'DH2506040129', 1890000, '2025-06-04', N'COD', N'Đã thanh toán'),
  (32, 'DH2506090126', 549000, '2025-06-11', N'COD', N'Đã thanh toán'),
  (33, 'DH2506220128', 17970000, '2025-06-24', N'COD', N'Đã thanh toán'),
  (34, 'DH2506240127', 1764000, '2025-06-26', N'COD', N'Đã thanh toán'),
  (35, 'DH2506240125', 1890000, '2025-06-24', N'COD', N'Đã thanh toán'),
  (36, 'DH2507120132', 1990000, '2025-07-14', N'COD', N'Đã thanh toán'),
  (37, 'DH2507140130', 7490000, '2025-07-16', N'COD', N'Đã thanh toán'),
  (38, 'DH2507220133', 14980000, '2025-07-24', N'COD', N'Đã thanh toán'),
  (39, 'DH2507240131', 549000, '2025-07-26', N'COD', N'Đã thanh toán'),
  (40, 'DH2508020136', 549000, '2025-08-04', N'COD', N'Đã thanh toán'),
  (41, 'DH2508030139', 9480000, '2025-08-03', N'COD', N'Đã thanh toán'),
  (42, 'DH2508080137', 11980000, '2025-08-08', N'COD', N'Đã thanh toán'),
  (43, 'DH2508100135', 8372000, '2025-08-10', N'COD', N'Đã thanh toán'),
  (44, 'DH2508200138', 7990000, '2025-08-20', N'COD', N'Đã thanh toán'),
  (45, 'DH2508250134', 2572000, '2025-08-27', N'COD', N'Đã thanh toán'),
  (46, 'DH2509120145', 7490000, '2025-09-12', N'COD', N'Đã thanh toán'),
  (47, 'DH2509140144', 3680000, '2025-09-14', N'COD', N'Đã thanh toán'),
  (48, 'DH2509140142', 5990000, '2025-09-16', N'COD', N'Đã thanh toán'),
  (49, 'DH2509160141', 3380000, '2025-09-16', N'COD', N'Đã thanh toán'),
  (50, 'DH2509170143', 7990000, '2025-09-17', N'COD', N'Đã thanh toán'),
  (51, 'DH2509240140', 7490000, '2025-09-26', N'COD', N'Đã thanh toán'),
  (52, 'DH2510100147', 882000, '2025-10-12', N'COD', N'Đã thanh toán'),
  (53, 'DH2510120148', 7990000, '2025-10-14', N'COD', N'Đã thanh toán'),
  (54, 'DH2510160146', 2439000, '2025-10-16', N'COD', N'Đã thanh toán'),
  (55, 'DH2511010154', 690000, '2025-11-03', N'COD', N'Đã thanh toán'),
  (56, 'DH2511130149', 1890000, '2025-11-15', N'COD', N'Đã thanh toán'),
  (57, 'DH2511150152', 6872000, '2025-11-15', N'COD', N'Đã thanh toán'),
  (58, 'DH2511180150', 9180000, '2025-11-20', N'COD', N'Đã thanh toán'),
  (59, 'DH2511200153', 5990000, '2025-11-20', N'COD', N'Đã thanh toán'),
  (60, 'DH2511220151', 1690000, '2025-11-24', N'COD', N'Đã thanh toán'),
  (61, 'DH2512020158', 5990000, '2025-12-02', N'COD', N'Đã thanh toán'),
  (62, 'DH2512090155', 15980000, '2025-12-09', N'COD', N'Đã thanh toán'),
  (63, 'DH2512180160', 549000, '2025-12-18', N'COD', N'Đã thanh toán'),
  (64, 'DH2512190157', 1690000, '2025-12-21', N'COD', N'Đã thanh toán'),
  (65, 'DH2512240156', 7490000, '2025-12-26', N'COD', N'Đã thanh toán'),
  (66, 'DH2512250159', 1764000, '2025-12-27', N'COD', N'Đã thanh toán'),
  (67, 'DH2601010163', 882000, '2026-01-01', N'COD', N'Đã thanh toán'),
  (68, 'DH2601090164', 7490000, '2026-01-11', N'COD', N'Đã thanh toán'),
  (69, 'DH2601130162', 1690000, '2026-01-15', N'COD', N'Đã thanh toán'),
  (70, 'DH2601250161', 13980000, '2026-01-25', N'COD', N'Đã thanh toán'),
  (71, 'DH2602010167', 9480000, '2026-02-01', N'COD', N'Đã thanh toán'),
  (72, 'DH2602080168', 3370000, '2026-02-08', N'COD', N'Đã thanh toán'),
  (73, 'DH2602140165', 8680000, '2026-02-14', N'COD', N'Đã thanh toán'),
  (74, 'DH2602260166', 7490000, '2026-02-26', N'COD', N'Đã thanh toán'),
  (75, 'DH2603020172', 6872000, '2026-03-02', N'COD', N'Đã thanh toán'),
  (76, 'DH2603080170', 13980000, '2026-03-08', N'COD', N'Đã thanh toán'),
  (77, 'DH2603090169', 882000, '2026-03-09', N'COD', N'Đã thanh toán'),
  (78, 'DH2603170171', 690000, '2026-03-17', N'COD', N'Đã thanh toán'),
  (79, 'DH2603270173', 1764000, '2026-03-29', N'COD', N'Đã thanh toán'),
  (80, 'DH2604060175', 549000, '2026-04-08', N'COD', N'Đã thanh toán'),
  (81, 'DH2604120179', 2439000, '2026-04-12', N'COD', N'Đã thanh toán'),
  (82, 'DH2604160177', 5990000, '2026-04-18', N'COD', N'Đã thanh toán'),
  (83, 'DH2604180176', 13980000, '2026-04-18', N'COD', N'Đã thanh toán'),
  (84, 'DH2604210174', 1990000, '2026-04-21', N'COD', N'Đã thanh toán'),
  (85, 'DH2604230178', 7490000, '2026-04-23', N'COD', N'Đã thanh toán'),
  (86, 'DH2605100183', 19470000, '2026-05-12', N'COD', N'Đã thanh toán'),
  (87, 'DH2605150182', 7490000, '2026-05-17', N'COD', N'Đã thanh toán'),
  (88, 'DH2605150181', 7490000, '2026-05-15', N'COD', N'Đã thanh toán'),
  (89, 'DH2605240180', 12670000, '2026-05-26', N'COD', N'Đã thanh toán'),
  (90, 'DH2606030186', 1990000, '2026-06-05', N'COD', N'Đã thanh toán'),
  (91, 'DH2606060185', 549000, '2026-06-08', N'COD', N'Đã thanh toán'),
  (92, 'DH2606100187', 7990000, '2026-06-12', N'COD', N'Đã thanh toán'),
  (93, 'DH2606150188', 690000, '2026-06-17', N'COD', N'Đã thanh toán'),
  (94, 'DH2606190184', 15980000, '2026-06-21', N'COD', N'Đã thanh toán'),
  (95, 'DH2607070190', 1990000, '2026-07-09', N'COD', N'Đã thanh toán'),
  (96, 'DH2607080189', 7990000, '2026-07-10', N'COD', N'Đã thanh toán'),
  (97, 'DH2607080191', 11270000, '2026-07-10', N'COD', N'Đã thanh toán'),
  (98, 'DH2608010196', 7990000, '2026-08-03', N'COD', N'Đã thanh toán'),
  (99, 'DH2608070195', 3380000, '2026-08-07', N'COD', N'Đã thanh toán'),
  (100, 'DH2608130192', 6872000, '2026-08-15', N'COD', N'Đã thanh toán');
INSERT INTO ThanhToanDonHang (MaTT, MaDH, SoTien, NgayThanhToan, PhuongThuc, TrangThai) VALUES
  (101, 'DH2608220193', 7980000, '2026-08-24', N'COD', N'Đã thanh toán'),
  (102, 'DH2608220194', 5990000, '2026-08-22', N'COD', N'Đã thanh toán'),
  (103, 'DH2609010198', 7990000, '2026-09-01', N'COD', N'Đã thanh toán'),
  (104, 'DH2609030197', 7990000, '2026-09-05', N'COD', N'Đã thanh toán'),
  (105, 'DH2609160199', 9680000, NULL, N'COD', N'Chưa thanh toán'),
  (106, 'DH2610090005', 5990000, NULL, N'COD', N'Chưa thanh toán');
SET IDENTITY_INSERT ThanhToanDonHang OFF;

-- ===== GiaoHang =====
SET IDENTITY_INSERT GiaoHang ON;
INSERT INTO GiaoHang (MaGH, MaDH, DonViVanChuyen, NgayGiao, TrangThai) VALUES
  (1, 'DH2610180002', N'Shipper', '2026-10-20', N'Đang giao'),
  (2, 'DH2610150003', N'Shipper', '2026-10-16', N'Đã giao'),
  (3, 'DH2610120004', N'Shipper', '2026-10-13', N'Đã giao'),
  (4, 'DH2610050006', N'Shipper', '2026-10-07', N'Đã giao'),
  (5, 'DH2406200007', N'Shipper', '2024-06-22', N'Đã giao');
SET IDENTITY_INSERT GiaoHang OFF;

-- ===== ThanhPhan =====
INSERT INTO ThanhPhan (MaTP, TenTP) VALUES
  ('TP01', N'Toàn bộ máy'),
  ('TP02', N'Máy nén'),
  ('TP03', N'Động cơ');

-- ===== ChinhSachBaoHanh =====
INSERT INTO ChinhSachBaoHanh (MaSP, MaTP, SoThang, DieuKien) VALUES
  ('SP001', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP002', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP003', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP004', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP005', 'TP01', 36, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP006', 'TP01', 36, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP007', 'TP01', 36, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP008', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP009', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP010', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP011', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP012', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP013', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP014', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP015', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP016', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP017', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP018', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP019', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP020', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP020', 'TP02', 144, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP021', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP022', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP022', 'TP02', 120, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP023', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP024', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP025', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP025', 'TP03', 120, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP026', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP026', 'TP03', 144, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP027', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP027', 'TP03', 120, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP028', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP029', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP030', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP031', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP032', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP033', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP034', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP035', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP036', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP037', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP038', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP039', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP040', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP041', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP042', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP043', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP044', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP045', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP046', 'TP01', 36, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP046', 'TP02', 144, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP047', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP047', 'TP02', 120, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP048', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP049', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP050', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn');

INSERT INTO ChinhSachBaoHanh (MaSP, MaTP, SoThang, DieuKien) VALUES
  ('SP051', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP052', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP053', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP054', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP055', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP056', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP057', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP058', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP059', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP060', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP061', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP062', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP063', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP064', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP065', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP066', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP067', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP068', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP069', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP069', 'TP02', 120, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP070', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP071', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP072', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP072', 'TP02', 144, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP073', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP074', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP075', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP075', 'TP02', 120, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP076', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP076', 'TP02', 120, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP077', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP078', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP078', 'TP03', 120, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP079', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP080', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP081', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP082', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP083', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP084', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP085', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP086', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP087', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP088', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP089', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP090', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP091', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP092', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP093', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP094', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP095', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP096', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP097', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP098', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP099', 'TP01', 12, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP099', 'TP02', 60, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP100', 'TP01', 36, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn');

-- ===== PhieuBaoHanh =====
INSERT INTO PhieuBaoHanh (MaPBH, MaSP, MaDH, NgayBD) VALUES
  ('PBH0001', 'SP020', 'DH2610150003', '2026-10-15'),
  ('PBH0002', 'SP025', 'DH2610050006', '2026-10-07'),
  ('PBH0003', 'SP037', 'DH2610120004', '2026-10-13'),
  ('PBH0004', 'SP001', 'DH2406200007', '2024-06-20');

-- ===== ChiTietBaoHanh =====
INSERT INTO ChiTietBaoHanh (MaCTBH, MaPBH, MaTP, NgayKT) VALUES
  ('CT0001', 'PBH0001', 'TP01', '2028-10-15'),
  ('CT0002', 'PBH0001', 'TP02', '2038-10-15'),
  ('CT0003', 'PBH0002', 'TP01', '2028-10-07'),
  ('CT0004', 'PBH0002', 'TP03', '2036-10-07'),
  ('CT0005', 'PBH0003', 'TP01', '2027-10-13'),
  ('CT0006', 'PBH0004', 'TP01', '2025-06-20');

-- ===== SuaChua =====
INSERT INTO SuaChua (MaSuaChua, MaCTBH, MaNV, NgayNhan, MoTaLoi, ChiPhi, TrangThai) VALUES
  ('SC001', 'CT0003', 'NV02', '2026-10-12', N'Máy rung mạnh khi vắt', 0, N'Đang sửa chữa'),
  ('SC002', 'CT0005', 'NV03', '2026-10-17', N'Quạt không quay', 0, N'Đã sửa xong'),
  ('SC003', 'CT0006', 'NV02', '2025-08-03', N'Nồi không lên nguồn (hết hạn bảo hành)', 180000, N'Đã trả khách');
GO

/* ===================== 9. BỔ SUNG 3 NHÓM HÀNG THEO ĐỀ TÀI: MÁY LỌC NƯỚC, MÁY RỬA CHÉN, SMART TIVI =====================
   Đề tài yêu cầu 8 nhóm: Máy lạnh, Tủ lạnh, Máy lọc nước, Nồi chiên, Smart tivi, Máy rửa chén, Nồi cơm điện, Máy lọc không khí.
   24 sản phẩm thật lấy từ dienmayxanh.com ngày 16/12/2026 (tên, giá, nơi sản xuất, bảo hành, thông số trên trang sản phẩm).
   Tồn kho là số liệu của cửa hàng. */
SET NOCOUNT ON;

INSERT INTO DanhMuc (MaDM, TenDM, MoTa) VALUES
  ('DM05', N'Nghe nhìn', N'Smart tivi, Google tivi');

INSERT INTO NhomSanPham (MaNhom, MaDM, TenNhom, MoTa) VALUES
  ('NH13', 'DM01', N'Máy lọc nước', N'Máy lọc nước RO và nóng lạnh, cung cấp nước uống sạch cho gia đình.'),
  ('NH14', 'DM01', N'Máy rửa chén', N'Máy rửa chén độc lập và mini, rửa sạch và sấy khô bát đĩa tự động.'),
  ('NH15', 'DM05', N'Smart tivi', N'Smart tivi và Google tivi 4K với màn hình Mini LED, QLED, QNED, kết nối internet và ứng dụng giải trí.');

INSERT INTO ThuongHieu (MaTH, TenTH, MoTa) VALUES
  ('TH25', N'Sanaky', NULL),
  ('TH26', N'Karofi', NULL),
  ('TH27', N'Mutosi', NULL),
  ('TH28', N'Livotec', NULL),
  ('TH29', N'Bosch', NULL),
  ('TH30', N'Junger', NULL),
  ('TH31', N'Sony', NULL),
  ('TH32', N'TCL', NULL);

INSERT INTO NuocSanXuat (MaNSX, TenNSX) VALUES
  ('BL', N'Ba Lan');

INSERT INTO SanPham (MaSP, MaNhom, MaTH, MaNSX, TenSP, MoTa, HinhAnh, GiaBan, SoLuongTon, TrangThai) VALUES
  -- Máy lọc nước
  ('SP101', 'NH13', 'TH03', 'VN', N'Máy lọc nước RO nóng nguội lạnh Hydrogen Sunhouse UltraPURE SHA76623KL 11 lõi', N'Máy lọc nước RO 11 lõi kiểu tủ đứng, có nước nóng, nguội và lạnh (làm lạnh bằng Block), bổ sung Hydrogen, công suất lọc 10 - 15 lít/giờ.', 'sp101-may-loc-nuoc-ro-sunhouse-ultrapure-sha76623kl.png', 9090000, 8, N'Đang bán'),
  ('SP102', 'NH13', 'TH11', 'VN', N'Máy lọc nước RO nóng nguội lạnh Hydrogen Hòa Phát HPN666 11 lõi', N'Máy lọc nước RO 11 lõi kiểu tủ đứng, nóng nguội lạnh, bổ sung Hydrogen, công suất lọc 20 lít/giờ, tổng dung tích bình chứa 9 lít.', 'sp102-may-loc-nuoc-ro-hoa-phat-hpn666.jpg', 6590000, 10, N'Đang bán'),
  ('SP103', 'NH13', 'TH25', 'VN', N'Máy lọc nước RO nóng nguội lạnh Hydrogen Sanaky SNK-S3HK85 10 lõi', N'Máy lọc nước RO 10 lõi kiểu tủ đứng, nóng nguội lạnh, bổ sung Hydrogen, công suất lọc 17 - 20 lít/giờ, Block làm lạnh bảo hành 5 năm.', 'sp103-may-loc-nuoc-ro-sanaky-snk-s3hk85.png', 6390000, 7, N'Đang bán'),
  ('SP104', 'NH13', 'TH26', 'VN', N'Máy lọc nước RO nóng nguội lạnh Karofi KAD-X58 11 lõi', N'Máy lọc nước RO 11 lõi kiểu tủ đứng, lõi RO nhập từ Mỹ, nóng nguội lạnh, công suất lọc 10 lít/giờ, tổng dung tích bình chứa 7 lít.', 'sp104-may-loc-nuoc-ro-karofi-kad-x58.jpg', 10190000, 6, N'Đang bán'),
  ('SP105', 'NH13', 'TH06', 'VN', N'Máy lọc nước RO Hydrogen Kangaroo KG100HU 5 lõi', N'Máy lọc nước RO 5 lõi nhỏ gọn, đặt để bàn hoặc lắp âm tủ bếp, bổ sung Hydrogen, công suất lọc 17 lít/giờ.', 'sp105-may-loc-nuoc-ro-kangaroo-kg100hu.jpg', 4990000, 12, N'Đang bán'),
  ('SP106', 'NH13', 'TH02', 'TQ', N'Máy lọc nước RO nóng nguội lạnh Hydrogen Toshiba TWP-WA3SVN(K) 10 lõi', N'Máy lọc nước RO 10 lõi kiểu tủ đứng, lõi RO nhập từ Mỹ, nóng nguội lạnh, tự động báo thay lõi, công suất lọc 16 lít/giờ.', 'sp106-may-loc-nuoc-ro-toshiba-twp-wa3svn-k.png', 10140000, 5, N'Đang bán'),
  ('SP107', 'NH13', 'TH27', 'VN', N'Máy lọc nước RO nóng nguội lạnh Mutosi MP-N911 11 lõi', N'Máy lọc nước RO 11 lõi kiểu tủ đứng, nóng nguội lạnh, công suất lọc 20 lít/giờ, hệ thống nóng lạnh bảo hành 5 năm.', 'sp107-may-loc-nuoc-ro-mutosi-mp-n911.png', 9240000, 6, N'Đang bán'),
  ('SP108', 'NH13', 'TH28', 'VN', N'Máy lọc nước RO nóng nguội lạnh Hydrogen Livotec 828 12 lõi', N'Máy lọc nước RO 12 lõi kiểu tủ đứng, nóng nguội lạnh, bổ sung Hydrogen, công suất lọc 20 lít/giờ, tổng dung tích bình chứa 7 lít.', 'sp108-may-loc-nuoc-ro-livotec-828.png', 7890000, 9, N'Đang bán'),
  -- Máy rửa chén
  ('SP109', 'NH14', 'TH29', 'BL', N'Máy rửa chén độc lập Bosch SMS26AI01F', N'Máy rửa chén độc lập sức chứa 12 bộ châu Âu (3 - 4 bữa ăn Việt), 6 chương trình rửa, công suất 2400 W, độ ồn 48 dB.', 'sp109-may-rua-chen-doc-lap-bosch-sms26ai01f.jpg', 13070000, 4, N'Đang bán'),
  ('SP110', 'NH14', 'TH19', 'TQ', N'Máy rửa chén mini Electrolux EFC3862MS', N'Máy rửa chén mini đặt bàn, sức chứa 8 bộ châu Âu (2 - 3 bữa ăn Việt), 7 chương trình rửa, công suất 1620 W.', N'sp110-may-rua-chen-mini-electrolux-efc3862ms.jpg', 7690000, 8, N'Đang bán'),
  ('SP111', 'NH14', 'TH02', 'TQ', N'Máy rửa chén độc lập Toshiba DW-15F8(B)-VN', N'Máy rửa chén độc lập sức chứa 15 bộ châu Âu (3 - 4 bữa ăn Việt), 11 chương trình rửa, độ ồn chỉ 43 dB.', N'sp111-may-rua-chen-doc-lap-toshiba-dw-15f8-b-vn.jpg', 16590000, 5, N'Đang bán'),
  ('SP112', 'NH14', 'TH08', 'HQ', N'Máy rửa chén độc lập LG LDT14BGA3', N'Máy rửa chén độc lập sức chứa 14 bộ châu Âu (3 - 4 bữa ăn Việt), 10 chương trình rửa, vận hành êm 41 dB.', 'sp112-may-rua-chen-doc-lap-lg-ldt14bga3.jpg', 20990000, 3, N'Đang bán'),
  ('SP113', 'NH14', 'TH04', 'TQ', N'Máy rửa chén độc lập Hafele HDW-F6053S (535.29.702)', N'Máy rửa chén độc lập sức chứa 15 bộ châu Âu (4 - 5 bữa ăn Việt), 8 chương trình rửa, công suất 1760 - 2100 W.', N'sp113-may-rua-chen-doc-lap-hafele-hdw-f6053s-535-29-702.jpg', 15990000, 4, N'Đang bán'),
  ('SP114', 'NH14', 'TH17', 'TQ', N'Máy rửa chén độc lập Comfee CDW-8F60RB', N'Máy rửa chén độc lập sức chứa 10 bộ châu Âu (3 - 4 bữa ăn Việt), 7 chương trình rửa, giá dễ tiếp cận.', N'sp114-may-rua-chen-doc-lap-comfee-cdw-8f60rb.jpg', 6090000, 10, N'Đang bán'),
  ('SP115', 'NH14', 'TH12', 'TQ', N'Máy rửa chén độc lập Panasonic NP-6V4MUEVN', N'Máy rửa chén độc lập sức chứa 15 bộ châu Âu (khoảng 4 bữa ăn Việt), 8 chương trình rửa, công suất 1760 - 2100 W.', 'sp115-may-rua-chen-doc-lap-panasonic-np-6v4muevn.jpg', 15990000, 5, N'Đang bán'),
  ('SP116', 'NH14', 'TH30', 'TL', N'Máy rửa chén độc lập Junger Leopard DWJ-103 Pro', N'Máy rửa chén độc lập sức chứa 12 - 13 bộ châu Âu (3 - 4 bữa ăn Việt), 12 chương trình rửa, bảo hành chính hãng 4 năm.', 'sp116-may-rua-chen-doc-lap-junger-leopard-dwj-103-pro.jpg', 13990000, 6, N'Đang bán'),
  -- Smart tivi
  ('SP117', 'NH15', 'TH14', 'VN', N'Smart Tivi Mini LED Samsung 4K 55 inch UA55M1EHAKXXV', N'Smart tivi Mini LED 55 inch độ phân giải 4K, hệ điều hành Tizen, ra mắt năm 2026.', 'sp117-smart-tivi-mini-led-samsung-55-inch-ua55m1ehakxxv.jpg', 10990000, 7, N'Đang bán'),
  ('SP118', 'NH15', 'TH08', 'ID', N'Smart Tivi QNED LG AI 4K 65 inch 65QNED70BSA', N'Smart tivi QNED 65 inch độ phân giải 4K, đèn nền Mini LED, hệ điều hành webOS, ra mắt năm 2026.', 'sp118-smart-tivi-qned-lg-65-inch-65qned70bsa.jpg', 15890000, 4, N'Đang bán'),
  ('SP119', 'NH15', 'TH31', 'VN', N'Google Tivi Sony 4K 55 inch K-55S25VM2', N'Google tivi Sony BRAVIA 55 inch độ phân giải 4K, đèn nền Direct LED, hệ điều hành Google TV.', 'sp119-google-tivi-sony-55-inch-k-55s25vm2.jpg', 18290000, 5, N'Đang bán'),
  ('SP120', 'NH15', 'TH14', 'VN', N'Smart Tivi Mini LED Samsung AI 4K 55 inch UA55M8XHA', N'Smart tivi Mini LED 55 inch độ phân giải 4K, có AI, hệ điều hành Tizen, ra mắt năm 2026.', 'sp120-smart-tivi-mini-led-samsung-55-inch-ua55m8xha.jpg', 14990000, 6, N'Đang bán'),
  ('SP121', 'NH15', 'TH08', 'ID', N'Smart Tivi QNED LG AI 4K 55 inch 55QNED70BSA', N'Smart tivi QNED 55 inch độ phân giải 4K, đèn nền Mini LED, hệ điều hành webOS, ra mắt năm 2026.', 'sp121-smart-tivi-qned-lg-55-inch-55qned70bsa.jpg', 13690000, 6, N'Đang bán'),
  ('SP122', 'NH15', 'TH32', 'VN', N'Google Tivi QLED TCL 4K 55 inch 55T6D', N'Google tivi QLED 55 inch độ phân giải 4K, tấm nền HVA, hệ điều hành Google TV, ra mắt năm 2026.', 'sp122-google-tivi-qled-tcl-55-inch-55t6d.jpg', 10990000, 8, N'Đang bán'),
  ('SP123', 'NH15', 'TH32', 'VN', N'Google Tivi TCL AI 4K 55 inch 55P635', N'Google tivi 55 inch độ phân giải 4K, tấm nền VA, hệ điều hành Google TV.', 'sp123-google-tivi-tcl-55-inch-55p635.jpg', 8990000, 10, N'Đang bán'),
  ('SP124', 'NH15', 'TH02', 'VN', N'Smart Tivi Toshiba AI 4K 65 inch 65C350RP', N'Smart tivi 65 inch độ phân giải 4K, tấm nền IPS, hệ điều hành VIDAA, ra mắt năm 2025.', 'sp124-smart-tivi-toshiba-65-inch-65c350rp.jpg', 14290000, 5, N'Đang bán');

-- Thông số riêng của 3 nhóm mới (dùng lại TS05 Công suất, TS17 Kiểu lắp đặt, TS50 Loại máy, TS52 Số chương trình, TS55 Tính năng, TS65 Độ ồn)
INSERT INTO ThongSo (MaTS, TenTS, DonVi, KieuDuLieu) VALUES
  ('TS86', N'Kích thước màn hình', NULL, N'Chuỗi'),
  ('TS87', N'Độ phân giải', NULL, N'Chuỗi'),
  ('TS88', N'Hệ điều hành', NULL, N'Chuỗi'),
  ('TS89', N'Loại tivi', NULL, N'Chuỗi'),
  ('TS90', N'Tấm nền / đèn nền', NULL, N'Chuỗi'),
  ('TS91', N'Năm ra mắt', NULL, N'Chuỗi'),
  ('TS92', N'Số lõi lọc', NULL, N'Chuỗi'),
  ('TS93', N'Công nghệ lọc', NULL, N'Chuỗi'),
  ('TS94', N'Công suất lọc', NULL, N'Chuỗi'),
  ('TS95', N'Dung tích bình chứa', NULL, N'Chuỗi'),
  ('TS96', N'Chế độ nước', NULL, N'Chuỗi'),
  ('TS97', N'Số bộ chén', NULL, N'Chuỗi'),
  ('TS98', N'Lõi RO', NULL, N'Chuỗi');

INSERT INTO NhomThongSo (MaNhom, MaTS, BatBuoc, ThuTu) VALUES
  ('NH13', 'TS93', 1, 1),
  ('NH13', 'TS92', 1, 2),
  ('NH13', 'TS98', 0, 3),
  ('NH13', 'TS96', 0, 4),
  ('NH13', 'TS94', 1, 5),
  ('NH13', 'TS95', 0, 6),
  ('NH13', 'TS17', 0, 7),
  ('NH13', 'TS55', 0, 8),
  ('NH14', 'TS50', 1, 1),
  ('NH14', 'TS97', 1, 2),
  ('NH14', 'TS52', 1, 3),
  ('NH14', 'TS05', 0, 4),
  ('NH14', 'TS65', 0, 5),
  ('NH15', 'TS86', 1, 1),
  ('NH15', 'TS87', 1, 2),
  ('NH15', 'TS89', 0, 3),
  ('NH15', 'TS88', 1, 4),
  ('NH15', 'TS90', 0, 5),
  ('NH15', 'TS91', 0, 6);

INSERT INTO GiaTriThongSo (MaSP, MaTS, GiaTri) VALUES
  ('SP101', 'TS93', N'RO, bổ sung Hydrogen'), ('SP101', 'TS92', N'11 lõi'), ('SP101', 'TS98', N'Màng RO Hàn Quốc'), ('SP101', 'TS96', N'Nóng - nguội - lạnh (làm lạnh bằng Block)'), ('SP101', 'TS94', N'10 - 15 lít/giờ'), ('SP101', 'TS95', N'Tổng 11.5 lít'), ('SP101', 'TS17', N'Tủ đứng'),
  ('SP102', 'TS93', N'RO, bổ sung Hydrogen'), ('SP102', 'TS92', N'11 lõi'), ('SP102', 'TS98', N'Màng RO Hàn Quốc'), ('SP102', 'TS96', N'Nóng - nguội - lạnh (làm lạnh bằng Block)'), ('SP102', 'TS94', N'20 lít/giờ'), ('SP102', 'TS95', N'Tổng 9 lít'), ('SP102', 'TS17', N'Tủ đứng'),
  ('SP103', 'TS93', N'RO, bổ sung Hydrogen'), ('SP103', 'TS92', N'10 lõi'), ('SP103', 'TS98', N'Màng RO Hàn Quốc'), ('SP103', 'TS96', N'Nóng - nguội - lạnh (làm lạnh bằng Block)'), ('SP103', 'TS94', N'17 - 20 lít/giờ'), ('SP103', 'TS95', N'Tổng 8.7 lít'), ('SP103', 'TS17', N'Tủ đứng'),
  ('SP104', 'TS93', N'RO'), ('SP104', 'TS92', N'11 lõi'), ('SP104', 'TS98', N'Màng RO Mỹ'), ('SP104', 'TS96', N'Nóng - nguội - lạnh (làm lạnh bằng Block)'), ('SP104', 'TS94', N'10 lít/giờ'), ('SP104', 'TS95', N'Tổng 7 lít'), ('SP104', 'TS17', N'Tủ đứng'),
  ('SP105', 'TS93', N'RO, bổ sung Hydrogen'), ('SP105', 'TS92', N'5 lõi'), ('SP105', 'TS98', N'Màng RO Hàn Quốc'), ('SP105', 'TS94', N'17 lít/giờ'), ('SP105', 'TS95', N'4 lít'), ('SP105', 'TS17', N'Để bàn, lắp âm'),
  ('SP106', 'TS93', N'RO, bổ sung Hydrogen'), ('SP106', 'TS92', N'10 lõi'), ('SP106', 'TS98', N'Màng RO Mỹ'), ('SP106', 'TS96', N'Nóng - nguội - lạnh (làm lạnh bằng Block)'), ('SP106', 'TS94', N'16 lít/giờ'), ('SP106', 'TS95', N'Tổng 10.2 lít'), ('SP106', 'TS17', N'Tủ đứng'), ('SP106', 'TS55', N'Tự động báo thay lõi'),
  ('SP107', 'TS93', N'RO'), ('SP107', 'TS92', N'11 lõi'), ('SP107', 'TS98', N'Màng RO Hàn Quốc'), ('SP107', 'TS96', N'Nóng - nguội - lạnh (làm lạnh bằng Block)'), ('SP107', 'TS94', N'20 lít/giờ'), ('SP107', 'TS95', N'Tổng 9 lít'), ('SP107', 'TS17', N'Tủ đứng'),
  ('SP108', 'TS93', N'RO, bổ sung Hydrogen'), ('SP108', 'TS92', N'12 lõi'), ('SP108', 'TS98', N'Màng RO Hàn Quốc'), ('SP108', 'TS96', N'Nóng - nguội - lạnh (làm lạnh bằng Block)'), ('SP108', 'TS94', N'20 lít/giờ'), ('SP108', 'TS95', N'Tổng 7 lít'), ('SP108', 'TS17', N'Tủ đứng'),
  ('SP109', 'TS50', N'Máy rửa chén độc lập'), ('SP109', 'TS97', N'12 bộ châu Âu (3 - 4 bữa ăn Việt)'), ('SP109', 'TS52', N'6 chương trình'), ('SP109', 'TS05', N'2400 W'), ('SP109', 'TS65', N'48 dB'),
  ('SP110', 'TS50', N'Máy rửa chén mini'), ('SP110', 'TS97', N'8 bộ châu Âu (2 - 3 bữa ăn Việt)'), ('SP110', 'TS52', N'7 chương trình'), ('SP110', 'TS05', N'1620 W'), ('SP110', 'TS65', N'49 dB'),
  ('SP111', 'TS50', N'Máy rửa chén độc lập'), ('SP111', 'TS97', N'15 bộ châu Âu (3 - 4 bữa ăn Việt)'), ('SP111', 'TS52', N'11 chương trình'), ('SP111', 'TS05', N'1760 - 2100 W'), ('SP111', 'TS65', N'43 dB'),
  ('SP112', 'TS50', N'Máy rửa chén độc lập'), ('SP112', 'TS97', N'14 bộ châu Âu (3 - 4 bữa ăn Việt)'), ('SP112', 'TS52', N'10 chương trình'), ('SP112', 'TS05', N'1600 - 1800 W'), ('SP112', 'TS65', N'41 dB'),
  ('SP113', 'TS50', N'Máy rửa chén độc lập'), ('SP113', 'TS97', N'15 bộ châu Âu (4 - 5 bữa ăn Việt)'), ('SP113', 'TS52', N'8 chương trình'), ('SP113', 'TS05', N'1760 - 2100 W'), ('SP113', 'TS65', N'47 dB'),
  ('SP114', 'TS50', N'Máy rửa chén độc lập'), ('SP114', 'TS97', N'10 bộ châu Âu (3 - 4 bữa ăn Việt)'), ('SP114', 'TS52', N'7 chương trình'), ('SP114', 'TS05', N'1380 - 1620 W'), ('SP114', 'TS65', N'48 dB'),
  ('SP115', 'TS50', N'Máy rửa chén độc lập'), ('SP115', 'TS97', N'15 bộ châu Âu (khoảng 4 bữa ăn Việt)'), ('SP115', 'TS52', N'8 chương trình'), ('SP115', 'TS05', N'1760 - 2100 W'), ('SP115', 'TS65', N'49 dB'),
  ('SP116', 'TS50', N'Máy rửa chén độc lập'), ('SP116', 'TS97', N'12 - 13 bộ châu Âu (3 - 4 bữa ăn Việt)'), ('SP116', 'TS52', N'12 chương trình'), ('SP116', 'TS65', N'49 dB'),
  ('SP117', 'TS86', N'55 inch'), ('SP117', 'TS87', N'4K (Ultra HD)'), ('SP117', 'TS89', N'Mini LED'), ('SP117', 'TS88', N'Tizen'), ('SP117', 'TS90', N'Tấm nền Mini LED, đèn nền Mini LED'), ('SP117', 'TS91', N'2026'),
  ('SP118', 'TS86', N'65 inch'), ('SP118', 'TS87', N'4K (Ultra HD)'), ('SP118', 'TS89', N'QNED'), ('SP118', 'TS88', N'webOS 26'), ('SP118', 'TS90', N'Đèn nền Mini LED'), ('SP118', 'TS91', N'2026'),
  ('SP119', 'TS86', N'55 inch'), ('SP119', 'TS87', N'4K (Ultra HD)'), ('SP119', 'TS89', N'LED'), ('SP119', 'TS88', N'Google TV'), ('SP119', 'TS90', N'Tấm nền LCD, đèn nền Direct LED'), ('SP119', 'TS91', N'2025'),
  ('SP120', 'TS86', N'55 inch'), ('SP120', 'TS87', N'4K (Ultra HD)'), ('SP120', 'TS89', N'Mini LED'), ('SP120', 'TS88', N'Tizen'), ('SP120', 'TS90', N'Đèn nền Mini LED'), ('SP120', 'TS91', N'2026'),
  ('SP121', 'TS86', N'55 inch'), ('SP121', 'TS87', N'4K (Ultra HD)'), ('SP121', 'TS89', N'QNED'), ('SP121', 'TS88', N'webOS 26'), ('SP121', 'TS90', N'Đèn nền Mini LED'), ('SP121', 'TS91', N'2026'),
  ('SP122', 'TS86', N'55 inch'), ('SP122', 'TS87', N'4K (Ultra HD)'), ('SP122', 'TS89', N'QLED'), ('SP122', 'TS88', N'Google TV'), ('SP122', 'TS90', N'Tấm nền HVA, đèn nền Direct LED'), ('SP122', 'TS91', N'2026'),
  ('SP123', 'TS86', N'55 inch'), ('SP123', 'TS87', N'4K (Ultra HD)'), ('SP123', 'TS89', N'LED'), ('SP123', 'TS88', N'Google TV'), ('SP123', 'TS90', N'Tấm nền VA LCD, đèn nền Direct LED'), ('SP123', 'TS91', N'2022'),
  ('SP124', 'TS86', N'65 inch'), ('SP124', 'TS87', N'4K (Ultra HD)'), ('SP124', 'TS89', N'LED'), ('SP124', 'TS88', N'VIDAA U9'), ('SP124', 'TS90', N'Tấm nền IPS LCD, đèn nền Direct LED'), ('SP124', 'TS91', N'2025');

-- Thành phần bảo hành riêng của máy lọc nước và tivi
INSERT INTO ThanhPhan (MaTP, TenTP) VALUES
  ('TP04', N'Lõi lọc RO'),
  ('TP05', N'Bình áp'),
  ('TP06', N'Hệ thống nóng lạnh'),
  ('TP07', N'Điều khiển từ xa');

-- Bảo hành theo trang sản phẩm. Lõi RO ghi "Không bảo hành" thì không có dòng TP04.
INSERT INTO ChinhSachBaoHanh (MaSP, MaTP, SoThang, DieuKien) VALUES
  ('SP101', 'TP01', 36, N'Phần điện. Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP101', 'TP04', 3, N'Lỗi do nhà sản xuất'),
  ('SP101', 'TP05', 18, N'Lỗi do nhà sản xuất'),
  ('SP101', 'TP06', 36, N'Lỗi do nhà sản xuất'),
  ('SP102', 'TP01', 36, N'Phần điện. Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP102', 'TP05', 12, N'Lỗi do nhà sản xuất'),
  ('SP102', 'TP06', 36, N'Lỗi do nhà sản xuất'),
  ('SP103', 'TP01', 36, N'Phần điện. Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP103', 'TP05', 24, N'Lỗi do nhà sản xuất'),
  ('SP103', 'TP06', 60, N'Block làm lạnh. Lỗi do nhà sản xuất'),
  ('SP104', 'TP01', 36, N'Phần điện. Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP104', 'TP04', 3, N'Lỗi do nhà sản xuất'),
  ('SP104', 'TP05', 12, N'Lỗi do nhà sản xuất'),
  ('SP104', 'TP06', 24, N'Bình nóng 24 tháng; riêng Block làm lạnh 60 tháng'),
  ('SP105', 'TP01', 24, N'Phần điện. Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP105', 'TP05', 24, N'Lỗi do nhà sản xuất'),
  ('SP106', 'TP01', 24, N'Phần điện. Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP106', 'TP05', 12, N'Lỗi do nhà sản xuất'),
  ('SP106', 'TP06', 24, N'Lỗi do nhà sản xuất'),
  ('SP107', 'TP01', 36, N'Phần điện. Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP107', 'TP04', 12, N'Lỗi do nhà sản xuất'),
  ('SP107', 'TP05', 12, N'Lỗi do nhà sản xuất'),
  ('SP107', 'TP06', 60, N'Lỗi do nhà sản xuất'),
  ('SP108', 'TP01', 36, N'Phần điện. Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP108', 'TP04', 3, N'Lỗi do nhà sản xuất'),
  ('SP108', 'TP05', 12, N'Lỗi do nhà sản xuất'),
  ('SP108', 'TP06', 24, N'Bình nóng 24 tháng; riêng Block làm lạnh 60 tháng'),
  ('SP109', 'TP01', 36, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP110', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP111', 'TP01', 36, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP112', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP113', 'TP01', 36, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP114', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP115', 'TP01', 36, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP116', 'TP01', 48, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP117', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP117', 'TP07', 12, N'Lỗi do nhà sản xuất'),
  ('SP118', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP118', 'TP07', 12, N'Lỗi do nhà sản xuất'),
  ('SP119', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP119', 'TP07', 12, N'Lỗi do nhà sản xuất'),
  ('SP120', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP120', 'TP07', 12, N'Lỗi do nhà sản xuất'),
  ('SP121', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP121', 'TP07', 12, N'Lỗi do nhà sản xuất'),
  ('SP122', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP122', 'TP07', 12, N'Lỗi do nhà sản xuất'),
  ('SP123', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP123', 'TP07', 12, N'Lỗi do nhà sản xuất'),
  ('SP124', 'TP01', 24, N'Lỗi kỹ thuật do nhà sản xuất, sử dụng đúng hướng dẫn'),
  ('SP124', 'TP07', 3, N'Lỗi do nhà sản xuất');
GO

/* ===================== 10. PHIẾU GIAO HÀNG VÀ PHIẾU BẢO HÀNH CHO CÁC ĐƠN ĐÃ GIAO =====================
   Quy trình: đơn được giao qua shipper (GiaoHang), khách trả tiền COD lúc nhận hàng (ThanhToanDonHang),
   mỗi sản phẩm giao xong có một phiếu bảo hành (PhieuBaoHanh) gồm các dòng theo thành phần (ChiTietBaoHanh).
   Ngày giao = ngày thanh toán = ngày bắt đầu bảo hành. Khối này chạy lại nhiều lần cũng không tạo trùng. */

-- Ngày giao / ngày bắt đầu bảo hành lệch với ngày thanh toán thì chỉnh cho khớp
UPDATE g SET NgayGiao = t.NgayThanhToan
FROM GiaoHang g
JOIN DonHang d ON d.MaDH = g.MaDH AND d.TrangThai = N'Đã giao'
JOIN ThanhToanDonHang t ON t.MaDH = g.MaDH AND t.TrangThai = N'Đã thanh toán'
WHERE g.NgayGiao IS NULL OR CAST(g.NgayGiao AS DATE) <> CAST(t.NgayThanhToan AS DATE);

UPDATE p SET NgayBD = CAST(t.NgayThanhToan AS DATE)
FROM PhieuBaoHanh p
JOIN ThanhToanDonHang t ON t.MaDH = p.MaDH AND t.TrangThai = N'Đã thanh toán'
WHERE CAST(p.NgayBD AS DATE) <> CAST(t.NgayThanhToan AS DATE);

UPDATE c SET NgayKT = DATEADD(MONTH, cs.SoThang, p.NgayBD)
FROM ChiTietBaoHanh c
JOIN PhieuBaoHanh p ON p.MaPBH = c.MaPBH
JOIN ChinhSachBaoHanh cs ON cs.MaSP = p.MaSP AND cs.MaTP = c.MaTP
WHERE CAST(c.NgayKT AS DATE) <> CAST(DATEADD(MONTH, cs.SoThang, p.NgayBD) AS DATE);

-- Phiếu giao hàng (đơn vị vận chuyển: Shipper) cho đơn đang giao / đã giao chưa có phiếu
INSERT INTO GiaoHang (MaDH, DonViVanChuyen, NgayGiao, TrangThai)
SELECT d.MaDH, N'Shipper',
       CASE WHEN d.TrangThai = N'Đã giao' THEN t.NgayThanhToan END,
       CASE WHEN d.TrangThai = N'Đã giao' THEN N'Đã giao' ELSE N'Đang giao' END
FROM DonHang d
LEFT JOIN ThanhToanDonHang t ON t.MaDH = d.MaDH
WHERE d.TrangThai IN (N'Đã giao', N'Đang giao')
  AND NOT EXISTS (SELECT 1 FROM GiaoHang g WHERE g.MaDH = d.MaDH)
ORDER BY d.NgayDat, d.MaDH;

-- Phiếu bảo hành: mỗi đơn vị sản phẩm đã giao một phiếu (mã PBHxxxx nối tiếp)
;WITH So AS (SELECT TOP (100) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n FROM sys.all_objects),
Can AS (
    SELECT c.MaDH, c.MaSP, CAST(t.NgayThanhToan AS DATE) AS NgayBD, d.NgayDat, s.n
    FROM ChiTietDonHang c
    JOIN DonHang d ON d.MaDH = c.MaDH AND d.TrangThai = N'Đã giao'
    JOIN ThanhToanDonHang t ON t.MaDH = c.MaDH AND t.TrangThai = N'Đã thanh toán'
    JOIN So s ON s.n <= c.SoLuong - (SELECT COUNT(*) FROM PhieuBaoHanh p WHERE p.MaDH = c.MaDH AND p.MaSP = c.MaSP)
)
INSERT INTO PhieuBaoHanh (MaPBH, MaSP, MaDH, NgayBD)
SELECT 'PBH' + RIGHT('0000' + CAST((SELECT ISNULL(MAX(TRY_CAST(SUBSTRING(MaPBH, 4, 20) AS INT)), 0) FROM PhieuBaoHanh)
                                   + ROW_NUMBER() OVER (ORDER BY NgayDat, MaDH, MaSP, n) AS VARCHAR(10)), 4),
       MaSP, MaDH, NgayBD
FROM Can;

-- Chi tiết bảo hành: mỗi thành phần trong chính sách bảo hành của sản phẩm một dòng, NgayKT = NgayBD + SoThang
INSERT INTO ChiTietBaoHanh (MaCTBH, MaPBH, MaTP, NgayKT)
SELECT 'CT' + RIGHT('0000' + CAST((SELECT ISNULL(MAX(TRY_CAST(SUBSTRING(MaCTBH, 3, 20) AS INT)), 0) FROM ChiTietBaoHanh)
                                  + ROW_NUMBER() OVER (ORDER BY p.MaPBH, cs.MaTP) AS VARCHAR(10)), 4),
       p.MaPBH, cs.MaTP, DATEADD(MONTH, cs.SoThang, p.NgayBD)
FROM PhieuBaoHanh p
JOIN ChinhSachBaoHanh cs ON cs.MaSP = p.MaSP
WHERE NOT EXISTS (SELECT 1 FROM ChiTietBaoHanh c WHERE c.MaPBH = p.MaPBH AND c.MaTP = cs.MaTP);
GO

/* ===================== KIỂM TRA NHANH (chạy xong sẽ thấy kết quả ở tab Results) ===================== */
-- 1) Tổng số sản phẩm (phải là 124)
SELECT COUNT(*) AS TongSanPham FROM SanPham;

-- 2) Số sản phẩm theo danh mục
SELECT dm.TenDM AS DanhMuc, COUNT(*) AS SoSanPham
FROM SanPham sp JOIN NhomSanPham n ON n.MaNhom = sp.MaNhom JOIN DanhMuc dm ON dm.MaDM = n.MaDM
GROUP BY dm.TenDM ORDER BY dm.TenDM;

-- 3) Số sản phẩm theo nước sản xuất
SELECT nsx.TenNSX AS NuocSanXuat, COUNT(*) AS SoSanPham
FROM SanPham sp JOIN NuocSanXuat nsx ON nsx.MaNSX = sp.MaNSX
GROUP BY nsx.TenNSX ORDER BY SoSanPham DESC;

-- 4) Danh sách 124 sản phẩm: nhóm, thương hiệu, nước sản xuất, giá, bảo hành toàn máy
SELECT sp.MaSP, sp.TenSP, n.TenNhom, th.TenTH AS ThuongHieu, nsx.TenNSX AS NuocSanXuat, sp.GiaBan, sp.SoLuongTon,
       cs.SoThang AS BaoHanhThang, sp.HinhAnh
FROM SanPham sp
JOIN NhomSanPham n   ON n.MaNhom = sp.MaNhom
JOIN ThuongHieu th   ON th.MaTH = sp.MaTH
JOIN NuocSanXuat nsx ON nsx.MaNSX = sp.MaNSX
LEFT JOIN ChinhSachBaoHanh cs ON cs.MaSP = sp.MaSP AND cs.MaTP = 'TP01'
ORDER BY sp.MaSP;
GO
