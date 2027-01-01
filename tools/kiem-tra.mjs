#!/usr/bin/env node
// Cổng kiểm của một repo game TsuMIND (org GitHub TsuGameLabs) - chạy trước mỗi commit (hook) và trước phát hành.
// Không phụ thuộc gói ngoài. Thoát mã 1 nếu có lỗi.
//  1. Mọi tham chiếu cục bộ trong *.html của web/ trỏ tới tệp có thật (game chạy độc lập, không dựa host cũ).
//  2. Không còn đường dẫn tuyệt đối của host cũ (/games/, /css/, /js/, /-assets/) trong mã chạy.
//  3. Không tải tài nguyên từ máy chủ ngoài (CDN, analytics...) và không gọi http://localhost.
//  4. Mọi *.json trong web/ hợp lệ; web/_headers có Content-Security-Policy, không 'unsafe-inline' / unsafe-eval;
//     HTML không có <script> / <style> / style="" / on*="" nội tuyến, mã nguồn JS không chèn style="" qua chuỗi HTML.
//  5. Tệp văn bản dùng LF; không có tệp bí mật (.env, *.pem, *.key...) bị đưa vào repo.
//  6. gitleaks quét bí mật (bắt buộc với --day-du; bỏ qua có cảnh báo nếu máy chưa cài).
//  7. Nhận diện TsuMIND: <head>, chân trang, token (+ data-theme / data-platform), bộ favicon / og-image / manifest.
//  8. Không còn dấu vết hệ thống cũ (tên miền, tên hệ thống, giao diện kiosk).
//  9. App Flutter: `phienBan` ở app/lib/main.dart khớp `version` ở app/pubspec.yaml; ô nhập không khai kiểu làm Android tắt Telex/VNI.
// Repo chỉ còn app (ADR-0003 game-kit mục 4.4: không có web/, có app/pubspec.yaml): bỏ nhóm kiểm web 1-4 và 7; 5, 6, 8, 9 giữ nguyên.
// Dùng: node tools/kiem-tra.mjs [--day-du]
// TỆP ĐỒNG BỘ TỪ TsuGameLabs/tsumind-game-kit (khung/) - sửa ở game-kit rồi chạy dong-bo-khung.
import { execFileSync, spawnSync } from 'node:child_process'
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs'
import { dirname, extname, join, relative, resolve } from 'node:path'

const dayDu = process.argv.includes('--day-du')
const GOC = process.cwd()
const WEB = join(GOC, 'web')
const loi = []
const canhBao = []
const BO_QUA = new Set(['node_modules', '.git', 'dist', 'coverage'])
const VAN_BAN = new Set(['.html', '.js', '.mjs', '.cjs', '.ts', '.tsx', '.css', '.json', '.md', '.svg', '.txt', '.yml', '.yaml', '.sh', ''])
// Tên miền được phép xuất hiện trong mã chạy (không phải tải tài nguyên): không gian tên XML/SVG, JSON-LD (schema.org).
const MIEN_CHO_PHEP = /^https?:\/\/(www\.)?(w3|schema)\.org\b/

function duyet (thuMuc, kq = []) {
  if (!existsSync(thuMuc)) return kq
  for (const ten of readdirSync(thuMuc)) {
    if (BO_QUA.has(ten)) continue
    const p = join(thuMuc, ten)
    statSync(p).isDirectory() ? duyet(p, kq) : kq.push(p)
  }
  return kq
}

const tepRepo = (() => {
  try { return execFileSync('git', ['ls-files', '-co', '--exclude-standard', '-z'], { encoding: 'utf8' }).split('\0').filter(Boolean).map(f => join(GOC, f)) } catch { return duyet(GOC) }
})()
const tepWeb = tepRepo.filter(f => f.startsWith(WEB + '/') && existsSync(f))
const r = f => relative(GOC, f)

const coWeb = existsSync(WEB)
const chiApp = !coWeb && existsSync(join(GOC, 'app', 'pubspec.yaml'))
if (!coWeb && !chiApp) loi.push('thiếu thư mục web/ (gốc phục vụ của trò chơi) hoặc app/pubspec.yaml (app Flutter)')

// 1 + 2 + 3
for (const f of tepWeb) {
  const duoi = extname(f).toLowerCase()
  if (!['.html', '.js', '.mjs', '.css'].includes(duoi)) continue
  const nd = readFileSync(f, 'utf8')
  const laBanBuild = /[\\/]assets[\\/][^\\/]+-[A-Za-z0-9_-]{8}\.(js|css)$/.test(f)
  for (const m of nd.matchAll(/["'(`]\/(games|css|js|-assets)\/[^"'`)\s]*/g)) loi.push(`${r(f)}: đường dẫn host cũ ${m[0].slice(1)}`)
  // Chỉ thẻ / lệnh thật sự NẠP tài nguyên mới tính là tải ngoài; <a href>, canonical, og:* chỉ là khai báo URL.
  const napNgoai = duoi === '.html'
    ? [...nd.matchAll(/<(?:script|img|iframe|source|video|audio|track|embed)\b[^>]*\ssrc=["'](https?:[^"']+)/gi),
        ...nd.matchAll(/<link\b(?=[^>]*\brel=["'](?:stylesheet|icon|shortcut icon|apple-touch-icon|preload|modulepreload|manifest|prefetch)["'])[^>]*\shref=["'](https?:[^"']+)/gi)]
    : duoi === '.css'
      ? [...nd.matchAll(/url\(\s*["']?(https?:[^"')\s]+)/gi), ...nd.matchAll(/@import\s+["'](https?:[^"']+)/gi)]
      : [...nd.matchAll(/(?:import\s*\(?|fetch\s*\(|importScripts\s*\(|new\s+(?:Worker|WebSocket|EventSource)\s*\()\s*["'`](https?:[^"'`]+)/g)]
  for (const m of napNgoai) {
    const url = m[1]
    if (/^https?:\/\/(localhost|127\.0\.0\.1)/.test(url)) loi.push(`${r(f)}: gọi máy dev ${url}`)
    else loi.push(`${r(f)}: tải tài nguyên ngoài ${url}`)
  }
  // Bản build: thư viện (vd react-router 7) dùng `new URL(..., 'http://localhost')` làm URL gốc để phân tích đường dẫn,
  // không gọi mạng. Chỉ bắt khi có cổng/đường dẫn (dấu hiệu gọi máy dev thật); mã nguồn thì bắt mọi dạng.
  for (const m of nd.matchAll(/https?:\/\/(localhost|127\.0\.0\.1)[^\s"'`)<>\\]*/g)) {
    if (laBanBuild && /^http:\/\/localhost$/.test(m[0])) continue
    loi.push(`${r(f)}: gọi máy dev ${m[0]}`)
  }
  if (!laBanBuild) {
    for (const m of nd.matchAll(/https?:\/\/[^\s"'`)<>\\]+/g)) {
      if (MIEN_CHO_PHEP.test(m[0]) || /^https:\/\/([a-z0-9-]+\.)?(tsumind|tsudev)\.com(\/|$)/.test(m[0]) || /^https?:\/\/(localhost|127\.0\.0\.1)/.test(m[0])) continue // TMNC-EXCEPTION: tên miền cũ hợp lệ tới TM11
      canhBao.push(`${r(f)}: có URL ngoài ${m[0]}`)
    }
  }
  // CSP không có 'unsafe-inline': mọi kiểu / mã nội tuyến bị trình duyệt chặn (el.style.x = ... qua CSSOM thì được phép).
  if (duoi === '.html') {
    const ma = nd.replace(/<!--[\s\S]*?-->/g, '')
    const dong = i => ma.slice(0, i).split('\n').length
    for (const m of ma.matchAll(/<script\b([^>]*)>/gi)) if (!/\ssrc=/i.test(m[1]) && !/type=["']application\/(ld\+)?json["']/i.test(m[1])) loi.push(`${r(f)}:${dong(m.index)}: <script> nội tuyến - tách ra tệp .js`)
    for (const m of ma.matchAll(/<style\b/gi)) loi.push(`${r(f)}:${dong(m.index)}: <style> nội tuyến - chuyển vào tệp .css`)
    for (const m of ma.matchAll(/<[a-z][^>]*?\sstyle=["']/gi)) loi.push(`${r(f)}:${dong(m.index)}: thuộc tính style="" - dùng lớp CSS`)
    for (const m of ma.matchAll(/<[a-z][^>]*?\son[a-z]+=["']/gi)) loi.push(`${r(f)}:${dong(m.index)}: trình xử lý sự kiện on*="" nội tuyến - dùng addEventListener`)
  } else if (['.js', '.mjs'].includes(duoi) && !laBanBuild) {
    for (const m of nd.matchAll(/style=\\?["']/g)) loi.push(`${r(f)}:${nd.slice(0, m.index).split('\n').length}: chuỗi HTML có style="" - dùng lớp CSS`)
  }
  if (duoi === '.html') {
    for (const m of nd.matchAll(/\s(?:src|href)=["']([^"'#]+)["']/g)) {
      const ref = m[1].split('?')[0]
      if (/^(data:|blob:|mailto:|tel:|javascript:|https?:|\/\/)/.test(ref) || ref === '' || ref.startsWith('{')) continue
      const dich = ref.startsWith('/') ? join(WEB, ref) : resolve(dirname(f), ref)
      if (!existsSync(dich)) loi.push(`${r(f)}: tham chiếu không tồn tại ${m[1]}`)
    }
  }
}

// 4
for (const f of tepWeb.filter(f => f.endsWith('.json'))) {
  try { JSON.parse(readFileSync(f, 'utf8')) } catch (e) { loi.push(`${r(f)}: JSON hỏng (${e.message})`) }
}
const headers = join(WEB, '_headers')
if (!coWeb) { /* repo chỉ còn app: không có CSP web để kiểm */ } else if (!existsSync(headers) || !/Content-Security-Policy:/.test(readFileSync(headers, 'utf8'))) loi.push('web/_headers thiếu Content-Security-Policy')
else if (/^\s*Content-Security-Policy:.*unsafe-eval/m.test(readFileSync(headers, 'utf8'))) loi.push('web/_headers: CSP không được có unsafe-eval')
else if (/^\s*Content-Security-Policy:.*unsafe-inline/m.test(readFileSync(headers, 'utf8'))) loi.push("web/_headers: CSP không được có 'unsafe-inline' (tách mã / kiểu nội tuyến ra tệp)")

// 5
for (const f of tepRepo) {
  const ten = f.split('/').pop()
  if (/^\.env(\..*)?$/.test(ten) && ten !== '.env.example') loi.push(`${r(f)}: tệp môi trường không được commit`)
  if (/\.(pem|key|p12|pfx|jks|keystore)$/i.test(ten)) loi.push(`${r(f)}: tệp khoá/chứng chỉ không được commit`)
  if (!existsSync(f) || !VAN_BAN.has(extname(f).toLowerCase()) || ten.endsWith('.bat') || statSync(f).size > 2_000_000) continue
  if (readFileSync(f).includes(13)) loi.push(`${r(f)}: có ký tự CR (dùng LF)`)
}

// 7. Nhận diện TsuMIND (ECOSYSTEM_IDENTITY.md mục 2.2, 4; BRAND_ASSETS.md mục 12)
const trangChu = join(WEB, 'index.html')
if (existsSync(trangChu)) {
  const h = readFileSync(trangChu, 'utf8')
  const can = [
    [/<title>[^<]*\| TsuMIND<\/title>/, 'tiêu đề dạng "{Tên} | TsuMIND"'],
    [/<meta name="description" content="[^"]{20,}"/, 'meta description'],
    [/<meta name="theme-color"/, 'meta theme-color'],
    [/<link rel="canonical" href="https:\/\//, 'link canonical https'],
    [/<meta property="og:site_name" content="TsuMIND"/, 'og:site_name = TsuMIND'],
    [/<meta property="og:image" content="https:\/\/[^"]+\/og-image\.png"/, 'og:image tuyệt đối'],
    [/<meta name="twitter:card" content="summary_large_image"/, 'twitter:card'],
    [/<link rel="manifest"/, 'manifest'],
    [/shared\/tokens\.css/, 'token TsuMIND (shared/tokens.css)'],
    [/shared\/tsumind-chan-trang\.js/, 'chân trang TsuMIND (shared/tsumind-chan-trang.js)'],
    [/<html[^>]*lang="vi"/, '<html lang="vi">'],
    // DESIGN_SYSTEM.md mục 7: thiếu data-theme thì mọi token màu (--primary, --ui-primary...) rỗng.
    [/<html[^>]*data-theme="(light|dark)"/, '<html data-theme="light|dark"> (token màu TsuMIND)'],
    [/<body[^>]*data-platform="web"/, '<body data-platform="web">']
  ]
  for (const [mau, ten] of can) if (!mau.test(h)) loi.push(`web/index.html: thiếu ${ten}`)
}
for (const t of !coWeb ? [] : ['favicon.ico', 'favicon-96x96.png', 'apple-touch-icon.png', 'og-image.png', 'site.webmanifest',
  'android-chrome-192x192.png', 'android-chrome-512x512.png', 'android-chrome-maskable-192x192.png', 'android-chrome-maskable-512x512.png']) {
  if (!existsSync(join(WEB, t))) loi.push(`web/${t}: thiếu tài sản bắt buộc (node tools/sinh-thuong-hieu.mjs ở tsumind-game-kit)`)
}
// 8. Game TsuMIND tách hẳn khỏi hệ thống cũ: không để dấu vết quay lại (tên miền, tên hệ thống, giao diện kiosk).
const CAM = /\bubnd\b|xanuicam|[uủỷ]y ban nh[aâ]n d[aâ]n|\bkiosk\b|d[iị]ch v[uụ] c[oô]ng|h[aà]nh ch[ií]nh c[oô]ng/i
for (const f of tepRepo) {
  const rr = r(f)
  if (!existsSync(f) || /(^|\/)(\.standards|node_modules)\//.test(rr) || /package-lock\.json$/.test(rr) || rr === 'tools/kiem-tra.mjs') continue
  if (!VAN_BAN.has(extname(f).toLowerCase()) || statSync(f).size > 5_000_000) continue
  const dong = readFileSync(f, 'utf8').split('\n')
  dong.forEach((d, i) => { if (CAM.test(d)) loi.push(`${rr}:${i + 1}: dấu vết hệ thống cũ "${d.match(CAM)[0]}"`) })
}

// 9
const pubspec = join(GOC, 'app', 'pubspec.yaml')
const mainDart = join(GOC, 'app', 'lib', 'main.dart')
if (existsSync(pubspec) && existsSync(mainDart)) {
  const ban = readFileSync(pubspec, 'utf8').match(/^version:\s*([^\s+]+)/m)?.[1]
  const hien = readFileSync(mainDart, 'utf8').match(/\bphienBan:\s*'([^']+)'/)?.[1]
  if (hien && hien !== ban) loi.push(`app/lib/main.dart: phienBan '${hien}' khác version ${ban} ở app/pubspec.yaml`)
}
// Android: hai khai báo này thành TYPE_TEXT_VARIATION_VISIBLE_PASSWORD, Laban Key / Gboard / Samsung tắt bộ gõ tiếng Việt.
// Ô thật sự không cần tiếng Việt (mã, khoá) ghi `// khong-go-dau: <lý do>` cùng dòng.
for (const f of tepRepo.filter(f => /^app\/lib\/.*\.dart$/.test(r(f)) && existsSync(f))) {
  readFileSync(f, 'utf8').split('\n').forEach((d, i) => {
    if (/^\s*\/\//.test(d) || /\/\/ khong-go-dau: \S/.test(d)) return
    const m = d.match(/enableSuggestions:\s*false|TextInputType\.visiblePassword/)
    if (m) loi.push(`${r(f)}:${i + 1}: ${m[0]} làm bàn phím Android tắt Telex/VNI - dùng autocorrect: false`)
  })
}

// 6
const coGitleaks = spawnSync('gitleaks', ['version'], { encoding: 'utf8' }).status === 0
if (coGitleaks) {
  // Lịch sử commit + thay đổi chưa commit (kể cả đã stage). Không quét node_modules.
  const coCommit = spawnSync('git', ['rev-parse', '--verify', '-q', 'HEAD'], { encoding: 'utf8' }).status === 0
  // 'dir web' bắt cả tệp chưa track (repo mới, trước lần git add đầu tiên).
  const luot = [...(coWeb ? [['dir', WEB]] : []), ['git', '--pre-commit', '--staged'], ['git', '--pre-commit']]
  if (coCommit) luot.push(['git'])
  for (const thamSo of luot) {
    const dich = thamSo[0] === 'dir' ? [] : [GOC]
    const kq = spawnSync('gitleaks', [...thamSo, '--ignore-gitleaks-allow', '--no-banner', '--redact', '-v', ...dich], { encoding: 'utf8' })
    if (kq.status !== 0) { loi.push(`gitleaks (${thamSo.join(' ')}) phát hiện bí mật:\n` + (kq.stdout || kq.stderr).split('\n').slice(0, 30).join('\n')); break }
  }
} else (dayDu ? loi : canhBao).push('chưa cài gitleaks - không quét được bí mật')

for (const c of [...new Set(canhBao)].slice(0, 20)) console.warn('CẢNH BÁO  ' + c)
if (loi.length) {
  for (const l of [...new Set(loi)]) console.error('LỖI  ' + l)
  console.error(`\nkiem-tra: ${loi.length} lỗi`)
  process.exit(1)
}
console.log(`kiem-tra: đạt (${chiApp ? 'repo chỉ còn app, bỏ nhóm kiểm web' : `${tepWeb.length} tệp web`}, ${canhBao.length} cảnh báo)`)
