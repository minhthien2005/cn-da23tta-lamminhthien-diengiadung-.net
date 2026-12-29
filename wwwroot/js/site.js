// Giỏ hàng lưu trong Session phía máy chủ (Models/GioHang.cs, Controllers/GioHangController.cs).
// Trình duyệt chỉ gửi form POST tới /GioHang/Them; file này gửi form đó ở chế độ nền (fetch) để không phải tải lại trang
// và cập nhật số trên biểu tượng giỏ hàng. Tắt JavaScript thì form vẫn chạy bình thường (tải lại trang).
const DGDM = (() => {
    let timer;
    function toast(msg) {
        const t = document.getElementById('toast');
        if (!t) return;
        t.textContent = msg;
        t.classList.add('show');
        clearTimeout(timer);
        timer = setTimeout(() => t.classList.remove('show'), 2400);
    }

    function datSoGioHang(n) {
        const el = document.getElementById('cart-count');
        if (!el) return;
        el.textContent = n;
        el.hidden = !n;
    }

    // "Thêm vào giỏ": gửi nền, máy chủ trả JSON { ok, thongBao, soLuong } hoặc { dangNhap } khi chưa đăng nhập.
    // "Mua ngay" (nút có name="muaNgay"): để form gửi bình thường, máy chủ chuyển thẳng tới trang Đặt hàng.
    async function guiGioHang(form, nut) {
        const du = new FormData(form);
        if (nut && nut.name) du.append(nut.name, nut.value);
        try {
            const res = await fetch(form.action, { method: 'POST', body: du, headers: { 'X-Requested-With': 'fetch' } });
            if (!res.ok) throw new Error(res.status);
            const kq = await res.json();
            if (kq.dangNhap) { location.href = kq.dangNhap; return; }
            toast(kq.thongBao);
            if (typeof kq.soLuong === 'number') datSoGioHang(kq.soLuong);
        } catch {
            form.submit();   // lỗi mạng / phiên hết hạn: gửi form kiểu thường
        }
    }

    // Trang Đặt hàng: chọn địa chỉ đã lưu thì điền sẵn người nhận, SĐT, địa chỉ.
    function initCheckout() {
        const saved = document.getElementById('saved');
        if (!saved) return;
        saved.addEventListener('change', () => {
            const o = saved.selectedOptions[0];
            if (!o || !o.value) return;
            document.getElementById('tenNguoiNhan').value = o.dataset.ten;
            document.getElementById('sdtNhan').value = o.dataset.sdt;
            document.getElementById('diaChi').value = o.dataset.dc;
        });
        // Lần đầu vào trang (chưa chọn gì): chọn sẵn địa chỉ đã lưu đầu tiên.
        if (saved.options.length > 1 && !saved.value) { saved.selectedIndex = 1; saved.dispatchEvent(new Event('change')); }
    }

    document.addEventListener('click', e => {
        // Nút con mắt: hiện / ẩn mật khẩu của ô bên cạnh
        const eye = e.target.closest('[data-eye]');
        if (eye) {
            const inp = eye.parentElement.querySelector('input');
            const hien = inp.type === 'password';
            inp.type = hien ? 'text' : 'password';
            eye.setAttribute('aria-label', hien ? 'Ẩn mật khẩu' : 'Hiện mật khẩu');
            eye.querySelector('.ic').style.setProperty('--ic', `url('/icons/${hien ? 'eye-off' : 'eye'}.svg')`);
        }
        // Nút −/+ số lượng ở trang chi tiết sản phẩm
        const q = e.target.closest('[data-qty]');
        if (q) {
            const input = document.getElementById('qty');
            const max = parseInt(input.max) || 99;
            input.value = Math.min(max, Math.max(1, (parseInt(input.value) || 1) + parseInt(q.dataset.qty)));
        }
        document.querySelectorAll('details.user-menu[open], details.dd[open]').forEach(d => { if (!d.contains(e.target)) d.removeAttribute('open'); });
        const t = e.target.closest('[data-toast]');
        if (t) toast(t.dataset.toast);

        // Nút "Quay lại": về trang trước nếu người dùng đến từ trong site, nếu không thì về trang dự phòng
        const back = e.target.closest('[data-back]');
        if (back) {
            let noiBo = false;
            try { noiBo = !!document.referrer && new URL(document.referrer).origin === location.origin; } catch { }
            if (noiBo && history.length > 1) history.back(); else location.href = back.dataset.fallback || '/';
        }
        // Menu trên điện thoại
        const mb = e.target.closest('[data-menu]');
        if (mb) {
            const open = document.getElementById('topbar').classList.toggle('open');
            mb.setAttribute('aria-expanded', open);
        }
        // Hiện / ẩn mật khẩu
        const sp = e.target.closest('[data-showpw]');
        if (sp) sp.closest('form').querySelectorAll('input[type=password],input[data-pw]').forEach(i => {
            i.type = sp.checked ? 'text' : 'password'; i.dataset.pw = '1';
        });
        if (e.target.closest('#to-top')) window.scrollTo({ top: 0, behavior: 'smooth' });
        // Liên kết gọi điện: trên điện thoại thì gọi luôn; trên máy tính (không gọi được) thì chép số và báo cho người dùng
        const tel = e.target.closest('a[href^="tel:"]');
        if (tel && !matchMedia('(pointer:coarse)').matches) {
            e.preventDefault();
            const so = tel.getAttribute('href').slice(4);
            const hien = so.replace(/^(\d{4})(\d{3})(\d+)$/, '$1 $2 $3');
            const bao = () => toast('Hotline ' + hien + ' — đã chép số, bạn gọi bằng điện thoại hoặc dán vào Zalo nhé.');
            if (navigator.clipboard) navigator.clipboard.writeText(so).then(bao, () => toast('Hotline: ' + hien)); else toast('Hotline: ' + hien);
        }
        // Menu quản trị trên màn hình nhỏ: mở / đóng
        if (e.target.closest('[data-side]')) { const ad = document.getElementById('admin'); if (ad) ad.classList.toggle('menu-open'); }
    });
    document.addEventListener('keydown', e => {
        if (e.key === 'Escape') { const ad = document.getElementById('admin'); if (ad) ad.classList.remove('menu-open'); }
        // Ô số lượng trong giỏ hàng: Enter thì gửi số đã nhập (không kích hoạt nút − đứng trước)
        if (e.key === 'Enter' && e.target.matches('form[data-tu-gui] input[type=number]')) {
            e.preventDefault();
            e.target.form.requestSubmit();
        }
    });

    // Menu quản trị: nhớ nhóm nào đang thu gọn, luôn mở nhóm chứa trang hiện tại, cuộn tới mục đang chọn
    function initSide() {
        const nav = document.querySelector('.side nav');
        if (!nav) return;
        nav.querySelectorAll('details.grp').forEach(d => {
            const key = 'dgdm_grp_' + d.dataset.k;
            try { if (localStorage.getItem(key) === '0' && !d.querySelector('a.on')) d.open = false; } catch { }
            d.addEventListener('toggle', () => { try { localStorage.setItem(key, d.open ? '1' : '0'); } catch { } });
        });
        const on = nav.querySelector('a.on');
        if (on) on.scrollIntoView({ block: 'nearest' });
    }
    window.addEventListener('scroll', () => {
        const t = document.getElementById('to-top');
        if (t) t.hidden = window.scrollY < 400;
    }, { passive: true });
    // Ô số lượng trong giỏ hàng: đổi số xong (rời ô) thì tự cập nhật
    document.addEventListener('change', e => {
        if (e.target.matches('form[data-tu-gui] input[type=number]')) e.target.form.requestSubmit();
    });
    document.addEventListener('submit', e => {
        const f = e.target;
        const m = f.dataset && f.dataset.confirm;
        if (m && !confirm(m)) { e.preventDefault(); return; }
        // Cập nhật đơn sang "Đã hủy": hỏi lại trước khi gửi.
        const huy = f.querySelector && f.querySelector('select[data-huy-xac-nhan]');
        if (huy && huy.value === 'Đã hủy' && !confirm(huy.dataset.huyXacNhan)) { e.preventDefault(); return; }
        if (f.matches('form[data-gio-hang]') && !(e.submitter && e.submitter.name === 'muaNgay')) {
            e.preventDefault();
            guiGioHang(f, e.submitter);
        }
    });
    document.addEventListener('DOMContentLoaded', () => {
        // Dọn giỏ hàng kiểu cũ (localStorage: dgdm_cart, dgdm_cart_<mã>) nếu còn sót trong trình duyệt
        try { Object.keys(localStorage).filter(k => k.startsWith('dgdm_cart')).forEach(k => localStorage.removeItem(k)); } catch { }
        initSide();
        const t = document.getElementById('toast');
        if (t && t.dataset.init) toast(t.dataset.init);
    });

    return { initCheckout, toast };
})();
