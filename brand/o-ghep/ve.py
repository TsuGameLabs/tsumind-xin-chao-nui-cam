#!/usr/bin/env python3
"""Ảnh nét (không nền, không chữ) của 7 biểu tượng cho ô trên bàn - tự vẽ, sinh SVG rồi chụp bằng Chromium headless.

Dùng: python3 brand/o-ghep/ve.py  -> brand/o-ghep/o-<cấp>.svg + app/assets/o-ghep/o-<cấp>.webp (256 px, nền trong suốt).
Nền đĩa màu do app tự vẽ. bong-<cấp>.webp là bóng hình một màu cho ô chưa khám phá.
"""
import glob, math, os, subprocess, tempfile
from PIL import Image

DAY = os.path.dirname(os.path.abspath(__file__))
BONG = (0x77, 0x95, 0x93)  # đọc được trên đĩa khoá của cả chế độ Sáng và Tối
RA = os.path.join(DAY, '..', '..', 'app', 'assets', 'o-ghep')


def lua():
    """Ba bông lúa trĩu hạt, bó bằng dây."""
    kq = []
    for goc, dai, mau in ((-26, 1.0, '#F2B01E'), (26, 1.0, '#F2B01E'), (0, 1.04, '#FFCB3D')):
        hat = []
        for i in range(6):
            y = 112 - i * 17 * dai
            for s in (-1, 1):
                hat.append(f'<ellipse cx="{128 + s * 13}" cy="{y}" rx="9.5" ry="15" transform="rotate({s * 28} {128 + s * 13} {y})" fill="{mau}" stroke="#9A5B00" stroke-width="3"/>')
        dinh = 112 - 6 * 17 * dai + 6
        hat.append(f'<ellipse cx="128" cy="{dinh}" rx="9" ry="16" fill="{mau}" stroke="#9A5B00" stroke-width="3"/>')
        kq.append(f'<g transform="rotate({goc} 128 214)"><path d="M128 226V60" stroke="#6E8B1F" stroke-width="8" stroke-linecap="round"/>{"".join(hat)}</g>')
    la = '<path d="M120 206C84 196 56 170 44 136c34 6 66 30 80 62z" fill="#7DA62A" stroke="#4C6B12" stroke-width="3"/><path d="M136 206c36-10 64-36 76-70-34 6-66 30-80 62z" fill="#8FB935" stroke="#4C6B12" stroke-width="3"/>'
    return ('<g transform="translate(8 16) scale(.94)">' + la + ''.join(kq) +
            '<path d="M104 192q24 12 48 0v16q-24 12-48 0z" fill="#C2412D" stroke="#7E2114" stroke-width="3"/></g>')


def ca_na():
    """Hũ rượu cà na với ba trái cà na."""
    trai = lambda x, y, g: (f'<g transform="rotate({g} {x} {y})"><ellipse cx="{x}" cy="{y}" rx="22" ry="31" fill="#8DA32C" stroke="#4E5E10" stroke-width="4"/>'
                            f'<ellipse cx="{x - 7}" cy="{y - 10}" rx="5" ry="10" fill="#D3E07A"/></g>')
    return ('<path d="M96 62h64v22c30 14 44 40 44 72 0 46-22 68-76 68s-76-22-76-68c0-32 14-58 44-72z" fill="#A9552B" stroke="#5E2A10" stroke-width="5"/>'
            '<path d="M70 126c8-20 22-30 38-36" stroke="#E09A66" stroke-width="9" stroke-linecap="round" fill="none"/>'
            '<path d="M84 44q44-26 88 0l-8 32q-36 12-72 0z" fill="#D8362A" stroke="#7E1A12" stroke-width="5"/>'
            '<path d="M88 80q40 14 80 0" stroke="#F6D27A" stroke-width="8" fill="none" stroke-linecap="round"/>'
            '<path d="M150 150c18-30 42-36 64-30-4 22-26 38-56 38z" fill="#5E8E2B" stroke="#355A12" stroke-width="4"/>'
            + trai(120, 184, -28) + trai(186, 182, 24) + trai(152, 202, 4))


def mang():
    """Búp măng nhiều lớp bẹ và lá tre."""
    return ('<path d="M196 214c4-54 14-96 30-132" stroke="#5B8F2E" stroke-width="9" fill="none" stroke-linecap="round"/>'
            '<path d="M214 118c-30-4-46-18-54-40 26 0 48 12 58 32zM222 92c0-26 8-42 24-54 6 24 0 44-18 60z" fill="#79B63B" stroke="#3C6A17" stroke-width="4" stroke-linejoin="round"/>'
            '<path d="M110 20c44 44 76 112 76 198q-74 22-148 0C38 134 68 64 110 20z" fill="#E8C77C" stroke="#6B4A17" stroke-width="5" stroke-linejoin="round"/>'
            '<path d="M110 20c26 26 46 60 60 100-34 2-64 22-88 60-12-54 0-112 28-160z" fill="#A8743A" stroke="#6B4A17" stroke-width="4" stroke-linejoin="round"/>'
            '<path d="M172 124c10 28 14 60 14 94q-38 11-76 11c8-46 28-82 62-105z" fill="#C08B48" stroke="#6B4A17" stroke-width="4" stroke-linejoin="round"/>'
            '<path d="M54 118c-12 32-16 66-16 100q36 11 72 11c-6-46-24-84-56-111z" fill="#D6A65E" stroke="#6B4A17" stroke-width="4" stroke-linejoin="round"/>'
            '<path d="M110 20c-4 16-2 30 6 44" stroke="#7DB540" stroke-width="10" stroke-linecap="round" fill="none"/>')


def cap_treo():
    """Hồ Thanh Long: cabin cáp treo trên mặt hồ."""
    return ('<path d="M10 60 246 26" stroke="#33454F" stroke-width="7" stroke-linecap="round"/>'
            '<path d="M20 176c26-40 52-56 74-56 24 0 34 26 62 26 22 0 40-22 78-12v60H20z" fill="#3E8E4B" stroke="#1F5A2B" stroke-width="4" stroke-linejoin="round"/>'
            '<path d="M14 180h228c-6 34-54 54-114 54S20 214 14 180z" fill="#3FB1D6" stroke="#1B6C8C" stroke-width="4"/>'
            '<path d="M48 200h54M126 212h62M150 194h48" stroke="#D9F4FC" stroke-width="7" stroke-linecap="round"/>'
            '<path d="M128 44v30" stroke="#33454F" stroke-width="8"/><circle cx="128" cy="43" r="10" fill="#33454F"/>'
            '<rect x="76" y="72" width="104" height="88" rx="22" fill="#E23B2E" stroke="#7E1A12" stroke-width="5"/>'
            '<rect x="88" y="86" width="36" height="38" rx="8" fill="#CDEFFA" stroke="#7E1A12" stroke-width="4"/><rect x="132" y="86" width="36" height="38" rx="8" fill="#CDEFFA" stroke="#7E1A12" stroke-width="4"/>'
            '<path d="M80 138h96" stroke="#FFD86B" stroke-width="7"/>')


def ca_chep():
    """Hồ Thủy Liêm: cá chép đỏ trắng trên vòng nước."""
    return ('<path d="M22 196q26-18 53 0t53 0 53 0 53 0v14q-26 18-53 0t-53 0-53 0-53 0z" fill="#4FC1E3" stroke="#1B6C8C" stroke-width="4"/>'
            '<path d="M196 104c14-34 32-48 50-50-4 26-6 40-6 54s6 30 8 50c-22-2-40-16-52-40z" fill="#FF8A3C" stroke="#8E2F0C" stroke-width="5" stroke-linejoin="round"/>'
            '<path d="M96 70c18-30 48-38 72-32-4 18-14 32-26 42z" fill="#FF8A3C" stroke="#8E2F0C" stroke-width="5" stroke-linejoin="round"/>'
            '<path d="M14 118c24-42 62-56 98-56 42 0 74 20 94 48-20 32-54 56-96 56-38 0-74-14-96-48z" fill="#FFF4E6" stroke="#8E2F0C" stroke-width="5" stroke-linejoin="round"/>'
            '<path d="M60 76c14 20 18 56 4 80-22-8-38-20-50-38 12-20 28-34 46-42z" fill="#F0522B"/>'
            '<path d="M112 62c36 0 62 14 80 34-22 18-52 20-74 4-12-10-14-26-6-38z" fill="#F0522B"/>'
            '<path d="M112 128c14 14 36 14 52 6-10 18-26 28-46 32z" fill="#F0522B"/>'
            '<path d="M86 126c4 22 20 34 40 38-2-18-14-34-30-42z" fill="#FF8A3C" stroke="#8E2F0C" stroke-width="4" stroke-linejoin="round"/>'
            '<circle cx="44" cy="108" r="10" fill="#fff"/><circle cx="43" cy="108" r="6" fill="#1B1B1B"/>'
            '<path d="M22 126q10 8 20 4" stroke="#8E2F0C" stroke-width="4" fill="none" stroke-linecap="round"/>')


def chua():
    """Chùa Phật Lớn: hai tầng mái ngói cong."""
    mai = lambda y, r, c: (f'<path d="M{128 - r} {y}q-14 2-20-10 {r * .55:.0f}-4 {r * .72:.0f}-{c}h{2 * (r + 20 - r * .72):.0f}q{r * .17:.0f} {c - 4} {r * .72:.0f} {c}-6 12-20 10z" '
                           'fill="#C8432B" stroke="#6E1C10" stroke-width="5" stroke-linejoin="round"/>')
    cot = ''.join(f'<rect x="{x}" y="164" width="12" height="46" fill="#B5442A" stroke="#6E1C10" stroke-width="3"/>' for x in (62, 92, 152, 182))
    return ('<path d="M128 14v20" stroke="#D99A1C" stroke-width="8" stroke-linecap="round"/><circle cx="128" cy="16" r="8" fill="#FFCB3D" stroke="#8A5A00" stroke-width="3"/>'
            '<rect x="82" y="84" width="92" height="36" fill="#FFE9BF" stroke="#6E1C10" stroke-width="4"/><path d="M106 88v30M128 88v30M150 88v30" stroke="#B5442A" stroke-width="7"/>'
            '<rect x="52" y="160" width="152" height="52" fill="#FFE9BF" stroke="#6E1C10" stroke-width="4"/>' + cot +
            '<path d="M112 212v-28q16-20 32 0v28z" fill="#7A2B18" stroke="#6E1C10" stroke-width="3"/>'
            '<path d="M36 92q24-6 48-58h88q24 52 48 58-6 14-24 10H60q-18 4-24-10z" fill="#C8432B" stroke="#6E1C10" stroke-width="5" stroke-linejoin="round"/>'
            '<path d="M8 166q30-8 56-50h128q26 42 56 50-6 16-28 10H36q-22 6-28-10z" fill="#D9532F" stroke="#6E1C10" stroke-width="5" stroke-linejoin="round"/>'
            '<path d="M96 40 80 92M128 40v52M160 40l16 52M86 122 64 168M128 122v46M170 122l22 46" stroke="#8E2A18" stroke-width="4" stroke-linecap="round"/>'
            '<path d="M30 212h196v12H30zM18 224h220v12H18z" fill="#C9C2B4" stroke="#6B6558" stroke-width="4" stroke-linejoin="round"/>')


def di_lac():
    """Tượng Di Lặc: tượng trắng ngồi cười trên đài sen."""
    sen = ''.join(f'<path d="M{x} 236q-26-14-18-42 26 8 18 42z" transform="rotate({g} {x} 236)" fill="#F29BB2" stroke="#9A3F5B" stroke-width="4" stroke-linejoin="round"/>'
                  for x, g in ((52, -34), (84, -16), (116, -4), (150, 12), (182, 26), (212, 44)))
    v = 'stroke="#6F675A" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"'
    return (f'<circle cx="128" cy="74" r="66" fill="#FFD75E" stroke="#D79A12" stroke-width="5"/>'
            f'<path d="M34 214c-8-34 10-58 34-70 8-22 28-34 60-34s52 12 60 34c24 12 42 36 34 70q-94 22-188 0z" fill="#F7F1E4" {v}/>'
            f'<path d="M96 116c-20 14-34 40-40 72M160 116c20 14 34 40 40 72" fill="none" {v}/>'
            f'<ellipse cx="128" cy="170" rx="48" ry="42" fill="#FFFBF1" {v}/><circle cx="128" cy="180" r="4" fill="#6F675A"/>'
            f'<path d="M40 208c22-22 54-22 88-6 34-16 66-16 88 6-24 22-62 22-88 10-26 12-64 12-88-10z" fill="#F7F1E4" {v}/>'
            f'<path d="M84 74c-14-2-18 26-4 34M172 74c14-2 18 26 4 34" fill="#F7F1E4" {v}/>'
            f'<path d="M82 74c0-32 20-48 46-48s46 16 46 48-18 52-46 52-46-20-46-52z" fill="#FFFBF1" {v}/>'
            f'<path d="M98 70q9-9 18 0M140 70q9-9 18 0" fill="none" {v}/>'
            f'<path d="M104 90q24 10 48 0-4 22-24 22t-24-22z" fill="#C2412D" stroke="#6F675A" stroke-width="4" stroke-linejoin="round"/>'
            f'<circle cx="128" cy="44" r="4" fill="#C2412D"/>'
            '<path d="M92 126q36 30 72 0" fill="none" stroke="#A8662B" stroke-width="8" stroke-dasharray="1 11" stroke-linecap="round"/>' + sen)


def main():
    exe = sorted(glob.glob(os.path.expanduser('~/.cache/ms-playwright/chromium_headless_shell-*/*/*headless*shell*')))
    exe = [e for e in exe if os.access(e, os.X_OK) and os.path.isfile(e)][-1]
    os.makedirs(RA, exist_ok=True)
    for i, f in enumerate((lua, ca_na, mang, cap_treo, ca_chep, chua, di_lac), 1):
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="512" height="512">{f()}</svg>\n'
        tep = os.path.join(DAY, f'o-{i}.svg')
        open(tep, 'w').write(svg)
        with tempfile.TemporaryDirectory(dir=DAY) as t:
            h, p = os.path.join(t, 'a.html'), os.path.join(t, 'a.png')
            open(h, 'w').write(f'<body style="margin:0">{svg}')
            subprocess.run([exe, '--no-sandbox', '--default-background-color=00000000', '--window-size=512,512', f'--screenshot={p}', 'file://' + h], check=True, capture_output=True)
            anh = Image.open(p).convert('RGBA').resize((256, 256), Image.LANCZOS)
            anh.save(os.path.join(RA, f'o-{i}.webp'), quality=88, method=6)
            # Bóng hình xuất sẵn: nhuộm bằng bộ lọc màu lúc chạy để lại vệt mảnh ở mép ảnh (thấy trên Android 16).
            bong = Image.new('RGBA', anh.size, BONG + (0,))
            bong.putalpha(anh.getchannel('A'))
            bong.save(os.path.join(RA, f'bong-{i}.webp'), lossless=True, method=6)


if __name__ == '__main__':
    main()
