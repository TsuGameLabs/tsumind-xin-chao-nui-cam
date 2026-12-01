// Chân trang hệ sinh thái TsuMIND (ECOSYSTEM_IDENTITY.md mục 4) cho mọi trang game.
// Nối về trang chủ hệ sinh thái, dòng bản quyền, Điều khoản + Chính sách riêng tư dùng chung, menu Sản phẩm khác.
// Trang cuộn được: chân trang nằm cuối trang. Trang game toàn màn hình (không cuộn tới được): thu thành dải nhỏ
// nổi ở góc dưới để không che vùng chơi.
// TỆP ĐỒNG BỘ TỪ TsuGameLabs/tsumind-game-kit (khung/) - sửa ở game-kit rồi chạy dong-bo-khung.
(function () {
  'use strict'
  // Tên miền hệ sinh thái - MỘT chỗ cấu hình (phiếu TM7 B9), phải khớp "mien.hien_hanh" trong danh-muc.json
  // (tests/mien.test.mjs). Đổi sang mien.dich khi https://<mien.dich> trả 200, rồi chạy dong-bo-khung.
  var MIEN_HE = 'tsudev.com' // TMNC-EXCEPTION: tên miền cũ còn phục vụ tới khi tsumind.com trả 200 (TM4/TM6)
  if (document.querySelector('.tsumind-chan-trang')) return
  var goc = (document.currentScript && document.currentScript.src) || location.href
  var nam = new Date().getFullYear()
  var lienKet = function (href, chu, lop) {
    var a = document.createElement('a')
    a.href = href
    a.target = '_blank'
    a.rel = 'noopener noreferrer'
    if (lop) a.className = lop
    a.textContent = chu
    return a
  }
  var chan = document.createElement('footer')
  chan.className = 'tsumind-chan-trang'
  chan.setAttribute('data-theme', 'dark')
  chan.setAttribute('role', 'contentinfo')

  var hieu = lienKet('https://' + MIEN_HE, '', 'tsumind-chan-trang__hieu')
  hieu.setAttribute('aria-label', 'TsuMIND - trang chủ hệ sinh thái')
  var anh = document.createElement('img')
  anh.src = new URL('tsumind-symbol-64.webp', goc).href
  anh.alt = ''
  anh.width = 18
  anh.height = 18
  anh.decoding = 'async'
  var chu = document.createElement('span')
  chu.className = 'tsumind-chan-trang__chu'
  chu.innerHTML = '<span class="tsu">Tsu</span><span class="mind">MIND</span>'
  hieu.appendChild(anh)
  hieu.appendChild(chu)

  var dong = document.createElement('span')
  dong.className = 'tsumind-chan-trang__ban-quyen'
  dong.textContent = '© ' + nam + ' TsuMIND'

  var menu = document.createElement('nav')
  menu.setAttribute('aria-label', 'Liên kết hệ sinh thái TsuMIND')
  menu.appendChild(lienKet('https://' + MIEN_HE + '/apps', 'Sản phẩm khác'))
  menu.appendChild(lienKet('https://' + MIEN_HE + '/terms', 'Điều khoản'))
  menu.appendChild(lienKet('https://' + MIEN_HE + '/privacy', 'Riêng tư'))

  chan.appendChild(hieu)
  chan.appendChild(dong)
  chan.appendChild(menu)

  var gan = function () {
    document.body.appendChild(chan)
    var se = document.scrollingElement || document.documentElement
    var khongCuon = se.scrollHeight <= window.innerHeight + 2 ||
      /hidden|clip/.test(getComputedStyle(document.body).overflowY + getComputedStyle(document.documentElement).overflowY)
    if (khongCuon && chan.getBoundingClientRect().top >= window.innerHeight - 4) chan.classList.add('tsumind-chan-trang--noi')
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', gan)
  else gan()
})()
