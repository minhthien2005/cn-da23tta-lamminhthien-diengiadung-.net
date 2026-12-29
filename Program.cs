using Microsoft.AspNetCore.Authentication.Cookies;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllersWithViews();
builder.Services.AddHttpContextAccessor();

// Tầng Model (Repository): Controller nhận qua constructor, không tự viết SQL.
builder.Services.AddScoped<DienTuGiaDung.Models.SanPhamRepository>();
builder.Services.AddScoped<DienTuGiaDung.Models.DonHangRepository>();
builder.Services.AddScoped<DienTuGiaDung.Models.TaiKhoanRepository>();
builder.Services.AddScoped<DienTuGiaDung.Models.BaoCaoRepository>();
builder.Services.AddScoped<DienTuGiaDung.Models.BangRepository>();
builder.Services.AddScoped<DienTuGiaDung.Models.GioHangSession>();

// Session lưu giỏ hàng phía máy chủ. Mỗi trình duyệt chỉ giữ cookie định danh phiên (.DGDM.Session),
// dữ liệu giỏ hàng nằm trong bộ nhớ máy chủ nên nhiều người dùng cùng lúc không đụng nhau.
builder.Services.AddDistributedMemoryCache();
builder.Services.AddSession(o =>
{
    o.Cookie.Name = ".DGDM.Session";
    o.Cookie.HttpOnly = true;                 // JavaScript không đọc được cookie
    o.Cookie.IsEssential = true;              // cần cho chức năng giỏ hàng
    o.Cookie.SameSite = SameSiteMode.Lax;
    o.Cookie.SecurePolicy = CookieSecurePolicy.SameAsRequest;
    o.IdleTimeout = TimeSpan.FromHours(2);    // không thao tác 2 giờ thì phiên (và giỏ hàng) hết hạn
});

builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(o =>
    {
        o.Cookie.Name = ".DGDM.Auth";             // cookie đăng nhập (chứa mã, tên, email, vai trò đã mã hóa)
        o.Cookie.HttpOnly = true;
        o.Cookie.SameSite = SameSiteMode.Lax;
        o.LoginPath = "/TaiKhoan/DangNhap";
        o.AccessDeniedPath = "/TaiKhoan/TuChoi";
        o.ExpireTimeSpan = TimeSpan.FromHours(8);
        o.SlidingExpiration = true;
    });

var app = builder.Build();
DienTuGiaDung.Models.AnhWeb.WebRoot = app.Environment.WebRootPath;   // dùng để tìm ảnh sản phẩm / banner

// Kết nối CSDL SQL Server: chuỗi kết nối nằm trong appsettings.json -> ConnectionStrings:DienGiaDung
// Tự dò SQL Server trên máy (., localhost, .\SQLEXPRESS, LocalDB, tên máy) và tự tạo CSDL nếu chưa có.
var chuoiCauHinh = builder.Configuration.GetConnectionString("DienGiaDung")
    ?? "Server=localhost;Database=DienGiaDung;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=True";
DienTuGiaDung.Models.Db.ChuoiKetNoi = DienTuGiaDung.Models.TuKetNoi.ChuanBi(chuoiCauHinh, app.Environment.ContentRootPath);
DienTuGiaDung.Models.Db.Http = app.Services.GetRequiredService<IHttpContextAccessor>();

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Loi");
    app.UseHsts();
    app.UseHttpsRedirection();   // chỉ ép HTTPS khi triển khai thật; lúc chạy thử trong mạng nội bộ (điện thoại) dùng http
}
app.UseStatusCodePagesWithReExecute("/Home/Loi", "?ma={0}");   // 404, 403... đều về trang lỗi thân thiện

app.UseStaticFiles();
app.UseRouting();
app.UseAuthentication();
app.UseAuthorization();
app.UseSession();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

app.Run();
