// Chân trang hệ sinh thái tsudev (ECOSYSTEM_IDENTITY.md mục 4) cho mọi trang game.
// Nối về tsudev.com, dòng bản quyền, Điều khoản + Chính sách riêng tư dùng chung, menu Sản phẩm khác.
// Trang cuộn được: chân trang nằm cuối trang. Trang game toàn màn hình (không cuộn tới được): thu thành dải nhỏ
// nổi ở góc dưới để không che vùng chơi.
// TỆP ĐỒNG BỘ TỪ TsuGameLabs/tsumind-game-kit (khung/) - sửa ở game-kit rồi chạy dong-bo-khung.
(function () {
  'use strict'
  if (document.querySelector('.tsudev-chan-trang')) return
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
  chan.className = 'tsudev-chan-trang'
  chan.setAttribute('data-theme', 'dark')
  chan.setAttribute('role', 'contentinfo')

  var hieu = lienKet('https://tsudev.com', '', 'tsudev-chan-trang__hieu')
  hieu.setAttribute('aria-label', 'TsuDEV - trang chủ hệ sinh thái')
  var anh = document.createElement('img')
  anh.src = new URL('logo-mark-64.webp', goc).href
  anh.alt = ''
  anh.width = 16
  anh.height = 20
  anh.decoding = 'async'
  var chu = document.createElement('span')
  chu.className = 'tsudev-chan-trang__chu'
  chu.innerHTML = '<span class="tsu">tsu</span><span class="dev">dev</span>'
  hieu.appendChild(anh)
  hieu.appendChild(chu)

  var dong = document.createElement('span')
  dong.className = 'tsudev-chan-trang__ban-quyen'
  dong.textContent = '© ' + nam + ' TsuDEV'

  var menu = document.createElement('nav')
  menu.setAttribute('aria-label', 'Liên kết hệ sinh thái TsuDEV')
  menu.appendChild(lienKet('https://tsudev.com/apps', 'Sản phẩm khác'))
  menu.appendChild(lienKet('https://tsudev.com/terms', 'Điều khoản'))
  menu.appendChild(lienKet('https://tsudev.com/privacy', 'Riêng tư'))

  chan.appendChild(hieu)
  chan.appendChild(dong)
  chan.appendChild(menu)

  var gan = function () {
    document.body.appendChild(chan)
    var se = document.scrollingElement || document.documentElement
    var khongCuon = se.scrollHeight <= window.innerHeight + 2 ||
      /hidden|clip/.test(getComputedStyle(document.body).overflowY + getComputedStyle(document.documentElement).overflowY)
    if (khongCuon && chan.getBoundingClientRect().top >= window.innerHeight - 4) chan.classList.add('tsudev-chan-trang--noi')
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', gan)
  else gan()
})()
