namespace DienTuGiaDung.Models;

// Nội dung các trang chính sách của cửa hàng (dữ liệu tĩnh của tầng Model).
public static class ChinhSachCuaHang
{
    public static readonly Dictionary<string, (string Ten, string[] Doan)> DanhSach = new()
    {
        ["bao-hanh"] = ("Chính sách bảo hành", new[] {
            "Sản phẩm được bảo hành chính hãng theo thời gian ghi trên trang sản phẩm. Một số thành phần quan trọng (máy nén, động cơ) có thời hạn bảo hành dài hơn toàn bộ máy.",
            "Mỗi sản phẩm được giao có một phiếu bảo hành, tạo khi đơn hàng được giao; phiếu ghi hạn bảo hành của từng thành phần. Bạn tra cứu hạn bảo hành và tình trạng sửa chữa bằng mã phiếu bảo hành ở mục Bảo hành.",
            "Bảo hành áp dụng cho lỗi từ nhà sản xuất. Hư hỏng do rơi vỡ, vào nước, tự ý sửa chữa hoặc dùng sai hướng dẫn không thuộc phạm vi bảo hành.",
            "Sản phẩm hết hạn bảo hành vẫn được sửa chữa, chi phí được báo trước khi thực hiện." }),
        ["van-chuyen"] = ("Chính sách vận chuyển", new[] {
            "Giao hàng tận nơi trên toàn quốc thông qua đơn vị vận chuyển (shipper).",
            "Thời gian giao thường từ 1 đến 5 ngày tùy khu vực.",
            "Bạn theo dõi đơn vị vận chuyển và trạng thái giao hàng trong mục Đơn hàng của tôi." }),
        ["thanh-toan"] = ("Hướng dẫn thanh toán", new[] {
            "Thanh toán khi nhận hàng (COD): trả tiền mặt cho người giao hàng của đơn vị vận chuyển sau khi kiểm tra sản phẩm.",
            "Trạng thái thanh toán của từng đơn hiển thị rõ trong mục Đơn hàng của tôi." }),
        ["bao-mat"] = ("Chính sách bảo mật", new[] {
            "Cửa hàng chỉ thu thập thông tin cần thiết để xử lý đơn hàng: họ tên, số điện thoại, email và địa chỉ giao hàng.",
            "Thông tin của bạn không được chia sẻ cho bên thứ ba, trừ đơn vị vận chuyển để giao hàng.",
            "Bạn có thể xem và cập nhật thông tin cá nhân bất cứ lúc nào trong mục Hồ sơ." }),
    };

}
