// Lõi dùng chung cho game TsuMIND theo ADR-0001 (web trước, sẵn sàng đóng gói): nền tảng, lưu trữ có phiên bản,
// vòng lặp bước cố định, đầu vào hợp nhất (bàn phím / chạm / tay cầm), mở khoá âm thanh, tự tạm dừng.
// Mô-đun ES thuần, không phụ thuộc, chạy được trong trình duyệt, PWA, Tauri, Capacitor và Node (để kiểm thử).
// Dùng: <script type="module" src="shared/game.js"> rồi `import { ... } from './shared/tsumind-game-core.js'`.
// TỆP ĐỒNG BỘ TỪ TsuGameLabs/tsumind-game-kit (khung/) - sửa ở game-kit rồi chạy dong-bo-khung.

/** @typedef {'tauri' | 'capacitor' | 'pwa' | 'web'} KieuNenTang */
/** @typedef {{ kieu: KieuNenTang, dataPlatform: 'web' | 'desktop' | 'mobile', cam: boolean }} NenTang */

/**
 * Nhận biết môi trường đang chạy. `dataPlatform` theo DESIGN_SYSTEM.md (web / desktop / mobile).
 * @param {any} [w] đối tượng window (truyền vào khi kiểm thử)
 * @returns {NenTang}
 */
export function nhanBietNenTang (w = globalThis) {
  const cam = !!(w.matchMedia && w.matchMedia('(pointer: coarse)').matches)
  if (w.__TAURI_INTERNALS__ || w.__TAURI__) return { kieu: 'tauri', dataPlatform: 'desktop', cam }
  if (w.Capacitor && typeof w.Capacitor.isNativePlatform === 'function' && w.Capacitor.isNativePlatform()) {
    return { kieu: 'capacitor', dataPlatform: 'mobile', cam }
  }
  const doc = w.matchMedia && (w.matchMedia('(display-mode: standalone)').matches ||
    w.matchMedia('(display-mode: fullscreen)').matches)
  if (doc || (w.navigator && w.navigator.standalone === true)) return { kieu: 'pwa', dataPlatform: 'web', cam }
  return { kieu: 'web', dataPlatform: 'web', cam }
}

/**
 * Đặt `data-platform` trên <body> theo nền tảng thật (HTML tĩnh luôn ghi "web" cho cổng kiểm).
 * @param {NenTang} [nt]
 * @param {any} [doc]
 */
export function apNenTang (nt = nhanBietNenTang(), doc = globalThis.document) {
  if (doc && doc.body) {
    doc.body.setAttribute('data-platform', nt.dataPlatform)
    doc.body.setAttribute('data-runtime', nt.kieu)
  }
  return nt
}

// ---------------------------------------------------------------------------------------------------------------
// Lưu trữ có phiên bản
// ---------------------------------------------------------------------------------------------------------------

/** @returns {{ getItem(k: string): string | null, setItem(k: string, v: string): void, removeItem(k: string): void }} */
function khoBoNho () {
  const m = new Map()
  return { getItem: k => (m.has(k) ? m.get(k) : null), setItem: (k, v) => { m.set(k, String(v)) }, removeItem: k => { m.delete(k) } }
}

/** localStorage nếu dùng được (chế độ riêng tư / bị chặn thì ném lỗi), nếu không thì bộ nhớ tạm. */
function khoMacDinh () {
  try {
    const ls = globalThis.localStorage
    const thu = '__tsumind_thu__'
    ls.setItem(thu, '1')
    ls.removeItem(thu)
    return ls
  } catch { return khoBoNho() }
}

const sao = v => (typeof structuredClone === 'function' ? structuredClone(v) : JSON.parse(JSON.stringify(v)))

/**
 * Kho lưu tiến độ có phiên bản và di trú. Dữ liệu được bọc `{ v, data, luc }`.
 * - Dữ liệu hỏng (JSON lỗi): chép sang `<khoa>.hong` để điều tra, trả về mặc định.
 * - Phiên bản cũ hơn: chạy lần lượt `diTru[v]` (v -> v+1) tới `phienBan`.
 * - Phiên bản MỚI hơn (người chơi quay về bản cũ): không ghi đè, trả mặc định ở chế độ chỉ đọc.
 * @template T
 * @param {{ khoa: string, phienBan: number, macDinh: T, diTru?: Record<number, (d: any) => any>,
 *   kho?: { getItem(k: string): string | null, setItem(k: string, v: string): void, removeItem(k: string): void },
 *   gio?: () => number }} cfg
 */
export function taoKhoLuu (cfg) {
  const { khoa, phienBan, macDinh, diTru = {}, kho = khoMacDinh(), gio = Date.now } = cfg
  if (!khoa || !Number.isInteger(phienBan) || phienBan < 1) throw new TypeError('taoKhoLuu: cần khoa và phienBan nguyên >= 1')
  let chiDoc = false

  /** @returns {T} */
  function doc () {
    chiDoc = false
    let tho
    try { tho = kho.getItem(khoa) } catch { return sao(macDinh) }
    if (tho == null) return sao(macDinh)
    let goi
    try {
      goi = JSON.parse(tho)
      if (!goi || typeof goi !== 'object' || !Number.isInteger(goi.v)) throw new Error('sai khuôn')
    } catch {
      try { kho.setItem(khoa + '.hong', tho) } catch {}
      return sao(macDinh)
    }
    if (goi.v > phienBan) { chiDoc = true; return sao(macDinh) }
    let d = goi.data
    for (let v = goi.v; v < phienBan; v++) {
      const f = diTru[v]
      if (typeof f !== 'function') throw new Error(`taoKhoLuu(${khoa}): thiếu diTru[${v}] để lên v${v + 1}`)
      d = f(d)
    }
    return { ...sao(macDinh), ...d }
  }

  /** @param {T} data @returns {boolean} đã ghi được hay không */
  function ghi (data) {
    if (chiDoc) return false
    try {
      kho.setItem(khoa, JSON.stringify({ v: phienBan, data, luc: gio() }))
      return true
    } catch { return false } // hết hạn mức / bị chặn: game vẫn chạy tiếp
  }

  function xoa () { try { kho.removeItem(khoa) } catch {} chiDoc = false }

  return { doc, ghi, xoa, get chiDoc () { return chiDoc } }
}

// ---------------------------------------------------------------------------------------------------------------
// Vòng lặp bước thời gian cố định
// ---------------------------------------------------------------------------------------------------------------

/**
 * Vòng lặp "fix your timestep": `capNhat(buoc)` chạy đúng nhịp `buoc` giây bất kể tần số màn hình (60/120/144 Hz),
 * `ve(alpha)` nhận hệ số nội suy 0..1 giữa hai trạng thái. Khung hình quá dài (tab ngủ, máy giật) bị chặn ở
 * `khungToiDa` để không "đuổi" hàng trăm bước một lúc.
 * @param {{ capNhat: (buoc: number) => void, ve?: (alpha: number) => void, buoc?: number, khungToiDa?: number,
 *   raf?: (cb: (t: number) => void) => any, huyRaf?: (id: any) => void }} cfg
 */
export function taoVongLap (cfg) {
  const buoc = cfg.buoc ?? 1 / 60
  const khungToiDa = cfg.khungToiDa ?? 0.25
  const raf = cfg.raf ?? (cb => globalThis.requestAnimationFrame(cb))
  const huyRaf = cfg.huyRaf ?? (id => globalThis.cancelAnimationFrame(id))
  let id = null
  let truoc = null
  let tichLuy = 0
  let chay = false

  function khung (t) {
    if (!chay) return
    const giay = truoc == null ? 0 : Math.min((t - truoc) / 1000, khungToiDa)
    truoc = t
    tichLuy += giay
    while (tichLuy >= buoc) { cfg.capNhat(buoc); tichLuy -= buoc }
    if (cfg.ve) cfg.ve(tichLuy / buoc)
    id = raf(khung)
  }

  return {
    batDau () { if (chay) return; chay = true; truoc = null; tichLuy = 0; id = raf(khung) },
    dung () { chay = false; if (id != null) huyRaf(id); id = null },
    get dangChay () { return chay }
  }
}

/**
 * Tự gọi `tamDung()` khi tab ẩn / cửa sổ mất focus và `tiepTuc()` khi quay lại (chỉ nếu chính nó đã tạm dừng).
 * @param {{ tamDung: () => void, tiepTuc?: () => void, w?: any, doc?: any }} cfg
 * @returns {() => void} hàm gỡ
 */
export function tuTamDung (cfg) {
  const w = cfg.w ?? globalThis
  const doc = cfg.doc ?? globalThis.document
  let doMinh = false
  const an = () => { if (!doMinh) { doMinh = true; cfg.tamDung() } }
  const hien = () => { if (doMinh && !doc.hidden) { doMinh = false; if (cfg.tiepTuc) cfg.tiepTuc() } }
  const doi = () => (doc.hidden ? an() : hien())
  doc.addEventListener('visibilitychange', doi)
  w.addEventListener('blur', an)
  w.addEventListener('focus', hien)
  return () => {
    doc.removeEventListener('visibilitychange', doi)
    w.removeEventListener('blur', an)
    w.removeEventListener('focus', hien)
  }
}

// ---------------------------------------------------------------------------------------------------------------
// Âm thanh
// ---------------------------------------------------------------------------------------------------------------

/**
 * Trình duyệt chỉ cho phát âm thanh sau thao tác đầu tiên của người chơi. Gọi `resume()` ở lần chạm / phím đầu.
 * @param {{ resume: () => any, state?: string }} ctx AudioContext
 * @param {any} [dich] nơi nghe sự kiện (mặc định window)
 * @returns {() => void} hàm gỡ
 */
export function moKhoaAmThanh (ctx, dich = globalThis) {
  const loai = ['pointerdown', 'keydown', 'touchend']
  const mo = () => {
    if (ctx.state === 'running') return go()
    Promise.resolve(ctx.resume()).then(() => { if (ctx.state === 'running') go() }, () => {})
  }
  const go = () => { for (const l of loai) dich.removeEventListener(l, mo, true) }
  for (const l of loai) dich.addEventListener(l, mo, true)
  return go
}

// ---------------------------------------------------------------------------------------------------------------
// Đầu vào hợp nhất
// ---------------------------------------------------------------------------------------------------------------

/**
 * Gán hành động cho phím (`KeyboardEvent.code`), chạm/chuột (`'cham'`) và nút tay cầm (`'tay:<số>'`, chuẩn
 * "standard mapping": 0 = A, 12-15 = lên/xuống/trái/phải). Gọi `capNhat()` MỘT lần mỗi bước của vòng lặp,
 * rồi đọc `giu(hd)` (đang giữ) và `vuaNhan(hd)` (mới nhấn ở bước này).
 * @param {Record<string, string[]>} banDo vd { nhay: ['Space', 'ArrowUp', 'cham', 'tay:0'] }
 * @param {{ dich?: any, layTayCam?: () => any[] }} [tuy]
 */
export function taoDauVao (banDo, tuy = {}) {
  const dich = tuy.dich ?? globalThis
  const layTayCam = tuy.layTayCam ?? (() => (globalThis.navigator && globalThis.navigator.getGamepads ? Array.from(globalThis.navigator.getGamepads()) : []))
  const phim = new Set()
  let cham = 0
  /** @type {Set<string>} */ let truoc = new Set()
  /** @type {Set<string>} */ let nay = new Set()
  const phimGan = new Set(Object.values(banDo).flat().filter(n => n !== 'cham' && !n.startsWith('tay:')))

  const laNhap = t => !!t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName || ''))
  const xuong = e => {
    if (laNhap(e.target)) return
    if (phimGan.has(e.code)) { phim.add(e.code); if (e.preventDefault) e.preventDefault() }
  }
  const len = e => { phim.delete(e.code) }
  const chamXuong = () => { cham++ }
  const chamLen = () => { cham = Math.max(0, cham - 1) }
  const mat = () => { phim.clear(); cham = 0 }

  dich.addEventListener('keydown', xuong)
  dich.addEventListener('keyup', len)
  dich.addEventListener('pointerdown', chamXuong)
  dich.addEventListener('pointerup', chamLen)
  dich.addEventListener('pointercancel', chamLen)
  dich.addEventListener('blur', mat)

  function nguon (ten) {
    if (ten === 'cham') return cham > 0
    if (ten.startsWith('tay:')) {
      const so = Number(ten.slice(4))
      for (const p of layTayCam()) if (p && p.connected !== false && p.buttons && p.buttons[so] && p.buttons[so].pressed) return true
      return false
    }
    return phim.has(ten)
  }

  return {
    capNhat () {
      truoc = nay
      nay = new Set()
      for (const [hd, ds] of Object.entries(banDo)) if (ds.some(nguon)) nay.add(hd)
    },
    giu: hd => nay.has(hd),
    vuaNhan: hd => nay.has(hd) && !truoc.has(hd),
    vuaNha: hd => !nay.has(hd) && truoc.has(hd),
    go () {
      dich.removeEventListener('keydown', xuong)
      dich.removeEventListener('keyup', len)
      dich.removeEventListener('pointerdown', chamXuong)
      dich.removeEventListener('pointerup', chamLen)
      dich.removeEventListener('pointercancel', chamLen)
      dich.removeEventListener('blur', mat)
    }
  }
}
