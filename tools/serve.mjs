#!/usr/bin/env node
// Máy chủ tĩnh cho phát triển - KHÔNG phụ thuộc gói ngoài.
// - Chỉ nghe 127.0.0.1 (không lộ ra mạng LAN).
// - Áp đúng tiêu đề bảo mật trong web/_headers (khối "/*") để lỗi CSP lộ ra ngay ở máy dev.
// - Chặn path traversal, tệp ẩn (.git, .env...) và liệt kê thư mục.
// Dùng: node tools/serve.mjs [thu-muc=web] [cong=4100]
// TỆP ĐỒNG BỘ TỪ TsuGameLabs/tsumind-game-kit (khung/) - sửa ở game-kit rồi chạy dong-bo-khung.
import { createServer } from 'node:http'
import { createReadStream, existsSync, readFileSync, statSync } from 'node:fs'
import { extname, join, normalize, resolve, sep } from 'node:path'

const goc = resolve(process.argv[2] || 'web')
const cong = Number(process.argv[3] || process.env.PORT || 4100)

const KIEU = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8', '.json': 'application/json; charset=utf-8', '.svg': 'image/svg+xml',
  '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.gif': 'image/gif',
  '.ico': 'image/x-icon', '.webm': 'video/webm', '.mp4': 'video/mp4', '.wav': 'audio/wav', '.mp3': 'audio/mpeg',
  '.ogg': 'audio/ogg', '.woff2': 'font/woff2', '.woff': 'font/woff', '.txt': 'text/plain; charset=utf-8',
  '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json'
}

function docHeaders () {
  const tep = join(goc, '_headers')
  const kq = {}
  if (!existsSync(tep)) return kq
  let trongKhoi = false
  for (const dong of readFileSync(tep, 'utf8').split(/\r?\n/)) {
    if (!dong.trim() || dong.trim().startsWith('#')) continue
    if (!/^\s/.test(dong)) { trongKhoi = dong.trim() === '/*'; continue }
    if (!trongKhoi) continue
    const i = dong.indexOf(':')
    if (i > 0) kq[dong.slice(0, i).trim()] = dong.slice(i + 1).trim()
  }
  return kq
}

const tieuDeBaoMat = docHeaders()

createServer((req, res) => {
  const gui = (ma, noiDung) => { res.writeHead(ma, { 'Content-Type': 'text/plain; charset=utf-8', ...tieuDeBaoMat }); res.end(noiDung) }
  if (req.method !== 'GET' && req.method !== 'HEAD') return gui(405, 'Method Not Allowed')
  let duongDan
  try { duongDan = decodeURIComponent(new URL(req.url, 'http://x').pathname) } catch { return gui(400, 'Bad Request') }
  if (duongDan.includes('\0') || duongDan.split('/').some(p => p.startsWith('.') && p !== '')) return gui(404, 'Not Found')
  let tep = normalize(join(goc, duongDan))
  if (tep !== goc && !tep.startsWith(goc + sep)) return gui(403, 'Forbidden')
  try {
    if (existsSync(tep) && statSync(tep).isDirectory()) tep = join(tep, 'index.html')
    if (!existsSync(tep) || !statSync(tep).isFile() || tep.endsWith(sep + '_headers')) return gui(404, 'Not Found')
  } catch { return gui(404, 'Not Found') }
  res.writeHead(200, {
    'Content-Type': KIEU[extname(tep).toLowerCase()] || 'application/octet-stream',
    'Cache-Control': 'no-store',
    ...tieuDeBaoMat
  })
  if (req.method === 'HEAD') return res.end()
  createReadStream(tep).pipe(res)
}).listen(cong, '127.0.0.1', () => {
  console.log(`Phục vụ ${goc} tại http://127.0.0.1:${cong}/ (CSP từ _headers: ${tieuDeBaoMat['Content-Security-Policy'] ? 'có' : 'KHÔNG'})`)
})
