# PHIẾU YÊU CẦU 20261113-04 - Logo / favicon / icon riêng cho Xin Chào Núi Cấm

- **Từ**: tsudev-80 (phiên 50 repo `tsudev-org/tsudev`), 13/11/2026
- **Gửi**: phiên làm việc của repo `tsudev-xin-chao-nui-cam`
- **Trạng thái**: ĐÓNG - PR feat/logo-rieng (16/11/2026); bước 6 (tsudev đổi SOURCES sang URL) làm sau deploy
- **Chủ dự án yêu cầu** (13/11/2026): mỗi trò chơi có biểu tượng / logo / favicon RIÊNG thay con cú dùng chung,
  định dạng hiện đại tối ưu cho mọi thiết bị, xoá nền nếu giữ được độ sắc nét, và đặt ảnh vào chỗ hợp kiến trúc để
  sau này thay dễ dàng.

## 1. Logo gốc

- Tệp: `~/projects/tsudev/packages/brand/source/eco/game-xin-chao-nui-cam.png` (bản gốc chủ dự án giao, cũng ở
  `C:\Users\devng\Downloads\logo-xin-chao-nui-cam.png`). SHA-256: `59d6372b1980c7941f77fa061ccd1f363006203b88bf9cb7c57e205a995d855a`.
- Mô tả: nền xanh ngọc đậm #0B4C52, núi + cây thông nét TRẮNG, chữ "XIN CHAO NUI CAM" bên dưới.
- tsudev.com ĐÃ dùng logo này trên `/apps#tro-choi` (PR tsudev-org/tsudev#245): ô biểu tượng 128px WebP
  `https://tsudev.com/eco/game-xin-chao-nui-cam.webp` - chỉ phần BIỂU TƯỢNG (bỏ chữ, không đọc được ở 48px), nền đặc bo góc 22%.
  Dùng làm tham chiếu cho favicon để hai nơi nhất quán.

## 2. Việc cần làm

1. **Đặt nguồn ở MỘT chỗ trong repo**: `brand/nguon/logo-goc.png` (bản gốc, không sửa) + tệp mô tả cách sinh (vùng
   cắt biểu tượng, màu nền). Mọi tài sản khác SINH từ đây bằng script, có `--check` trong CI (khuôn
   `tsudev-game-kit/tools/sinh-thuong-hieu.mjs`; xem phiếu 20261113-04 ở `tsudev-game-kit` - kit cần nhận nguồn
   RIÊNG theo game thay vì một con cú chung). Thay logo sau này = thay MỘT tệp + chạy lại script.
2. **Xoá nền**: GIỮ nền đặc cho favicon/icon app (nét trắng mất trên nền sáng); bản trong suốt chỉ dùng trên nền tối của chính game.
   Kỹ thuật đã kiểm ở tsudev: flood fill từ mép theo màu nền (trung vị 4 góc) + làm mềm biên + khử nhân màu nền;
   rào hình thái học nếu có khe tối/sáng nối nền với lòng logo (logo tsudev từng bị thủng mặt cú vì khe đó -
   `tsudev/packages/brand/README.md`). Kiểm bằng mắt trên nền Sáng VÀ Tối trước khi chốt.
3. **Định dạng hiện đại** (mỗi thứ một việc, đừng thay hết bằng một định dạng):
   - `favicon.svg` (vector - sắc ở mọi cỡ, hỗ trợ chế độ tối bằng `@media (prefers-color-scheme)` bên trong SVG)
     nếu vector hoá biểu tượng sạch (vtracer/potrace, kiểm sai khác bằng mắt ở 16/32px); KHÔNG nhúng PNG vào SVG.
   - `favicon.ico` nhiều lớp 16/32/48 (trình duyệt cũ, Windows), `apple-touch-icon.png` 180 nền ĐẶC,
     `android-chrome-192/512` + `maskable` (vùng an toàn 80%), `site.webmanifest`.
   - Ảnh trong trang (đầu trang, màn chờ): `<picture>` AVIF → WebP → PNG, có `width/height` chống nhảy bố cục.
   - `og-image.png` 1200x630 (mạng xã hội chưa đọc AVIF/WebP ổn định) - bản ĐỦ CHỮ.
4. **Icon bản cài máy tính** (nếu repo có Tauri/gói): `src-tauri/icons/` sinh từ cùng nguồn (32, 128, 128@2x, .ico,
   .icns) - đừng để bản cài vẫn mang con cú.
5. Deploy website game; nghiệm thu: `curl -sI https://xin-chao-nui-cam.tsudev.com/favicon.ico` 200 và SHA-256 khớp bản sinh,
   mở trang ở chế độ Sáng + Tối, tab trình duyệt hiện logo mới.
6. **Báo lại tsudev**: URL logo trên website game (vd `https://xin-chao-nui-cam.tsudev.com/brand/mark.png`) ⇒ tsudev đổi dòng
   `SOURCES` trong `packages/brand/build-eco-icons.js` sang URL đó và xoá tệp nguồn của mình (nguồn sự thật về lại
   repo game). Ghi kết quả vào mục 3 phiếu này, đổi trạng thái ĐÓNG.

## 3. Kết quả (phiên repo game điền)

- 16/11/2026 (phiên projects-f2): nguồn đặt ở `brand/nguon/logo-goc.png` (bản gốc, SHA-256 khớp tệp tsudev) +
  `brand/nguon/mo-ta.json` (vùng biểu tượng = vùng tsudev đang dùng). Sinh bằng
  `node tsudev-game-kit/tools/sinh-thuong-hieu.mjs xin-chao-nui-cam` (kit PR #5): favicon.ico 7 lớp, PNG 16/32/96, apple-touch
  nền đặc, android-chrome + maskable, og-image đủ chữ, manifest màu nền logo, `brand/mark-512.png|128.webp|128.avif`.
  Giữ nền đặc (không xoá nền) - kiểm bằng mắt trên nền Sáng + Tối. favicon.svg chưa làm (không có công cụ vector hoá).
