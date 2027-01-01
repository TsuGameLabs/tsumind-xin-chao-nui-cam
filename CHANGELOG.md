# Nhật ký thay đổi

Định dạng theo `.standards/docs/VERSIONING.md` mục 3.

## [Chưa phát hành]

## [1.2.1] - 02/01/2027

### Sửa

- Hình không còn khựng mỗi khi phát tiếng.
- Thả ô mượt hơn: chỉ vẽ lại những ô thay đổi.

## [1.2.0] - 02/01/2027

### Đổi
- Mục Quyền riêng tư ở màn Giới thiệu chỉ nói nơi lưu tiến độ và các kết nối mạng.
- Ô rơi có gia tốc, chạm đáy thì bẹp xuống rồi nảy nhẹ.
- Ghép lên mỗi cấp có hiệu ứng riêng: lá tre bay khi ra Măng, nước bắn và gợn sóng khi ra Rượu Cà Na hay hai hồ, cánh sen khi ra Chùa Phật Lớn, hào quang và mưa cánh sen khi ra Tượng Di Lặc.
- Ô biểu tượng có khối tròn, hứng sáng từ trên xuống.
- Bật giảm chuyển động thì bỏ hết các hiệu ứng này.

## [1.1.2] - 01/01/2027

### Đổi
- Có bản mới lúc ván vừa kết thúc thì màn "Cần cập nhật ứng dụng" chờ ghi xong kết quả. Ván đang chơi vẫn được tự lưu.

## [1.1.0] - 30/12/2026

### Thêm
- Ván đang chơi được tự lưu sau mỗi nước: thoát hay tắt app, lần sau bấm "Chơi tiếp" là về đúng bàn cũ.
- Chạm cột trong lúc ô còn đang ghép thì ô kế tiếp tự thả ngay sau đó, không mất lượt chạm.
- Bộ âm thanh riêng tự tổng hợp cho chạm, đúng, sai, thắng thay tiếng "tách" của hệ thống; tắt được trong Cài đặt.

### Đổi
- Giao diện riêng (phiếu BG-0043): màn mở đầu là đường lên Núi Cấm qua bảy biểu tượng; khu chơi dưới mái chùa ngói đỏ có ô tiếp theo,
  hai ô sau và ô giữ; chuỗi bảy biểu tượng cho biết ô nào ghép ra ô nào; phong cảnh ban ngày (Sáng) và đêm trăng (Tối).
- Ô trên bàn dùng hình tự vẽ không chữ (`brand/o-ghep/ve.py`), đọc được ở cỡ nhỏ; tranh gốc xem trong bộ sưu tập khi chạm vào.
- Ghép có nảy và hạt sáng, tắt khi bật giảm chuyển động. Biểu tượng chưa khám phá hiện bóng hình.
- Màn kết quả cho biết cần thêm bao nhiêu Tượng Di Lặc để được sao kế tiếp.

### Sửa
- Chế độ Tối: chữ và nút màu nhấn đạt tương phản 4,5:1. Cỡ chữ hệ thống 2,0 không còn tràn. Biểu tượng thanh trạng thái đọc được.

### Thêm
- App Android `app/` (Flutter 3.50.3, `com.tsumind.xinchaonuicam`, ADR-0002 game-kit Phase G5): giữ luật bản web (lưới 5x5, thả
  theo cột, gộp nhóm ≥ 2 ô cùng cấp liền kề tại ô vừa thả, chuỗi gộp, hàng đợi 3 ô 80/20, ô giữ, Tượng Di Lặc nằm lại trên bàn),
  7 biểu tượng Núi Cấm từ ảnh bản web, hoạt ảnh rơi/hút/nảy lên cấp, bộ sưu tập khám phá, kỷ lục, tự dừng khi rời app, không quyền
  mạng. Hoàn tác giới hạn 3 lần; sao theo số Tượng Di Lặc (1/4/7) - đặt theo mô phỏng 40 ván (ngẫu nhiên trung vị 2, tham lam 5).
  16 test (12 luật + 4 giao diện, có kiểm giao diện khớp lõi sau từng lần chạm). CI `android.yml`.

### Đổi
- Đổi tên TsuDEV → TsuMIND (TM7, 01/12/2026): khung `tsumind-*` (chân trang, lõi game, biểu tượng TsuMIND), `<head>` sinh bởi `chuan-hoa-tsumind.py` (tiêu đề `| TsuMIND`), README / giấy phép / `package.json` `@tsumind/*`, kiểm tên nghiêm thoát 0 (ngoại lệ ở `allowlist-legacy.txt`). Tên miền giữ `*.tsudev.com` tới khi `tsumind.com` trả 200 (`docs/PLAN.md` Phase TM7b).

### Sửa
- Nút header (Trò chơi mới, Lùi 1 bước...) đọc được: biến của `theme.css` cũ trỏ về token tsudev; `<html data-theme="light">`, `<body data-platform="web">` (12/11/2026).
- Lớp phủ bảng xếp hạng / lưu điểm phủ kín màn hình (bỏ `max-width` 720px của `shared/game-polish.css`) (12/11/2026).
- Cài đặt "Hiển thị hình nền toàn cảnh" / "Độ mờ nền" có tác dụng trở lại (quy tắc vẽ hình nền viết lại trong `game.css`) (12/11/2026).

### Bảo mật
- CSP bỏ `'unsafe-inline'` (script-src + style-src) (12/11/2026): script splash -> `web/splash-fallback.js`, `style=""` -> lớp CSS trong `game.css`; bỏ khối `<style>` và `preload` ảnh nền không còn nơi nào dùng.
- `kiem-tra` (khung): chặn `'unsafe-inline'` trong `_headers`, `<script>` / `<style>` / `style=""` / `on*=""` nội tuyến
  trong HTML và chuỗi `style=""` trong mã nguồn JS.

### Thêm
- Triển khai production https://xin-chao-nui-cam.tsudev.com (Cloudflare Pages `tsudev-xin-chao-nui-cam`) (12/11/2026).
- Repo độc lập trong hệ sinh thái tsudev (12/11/2026): bộ quy ước tsudev v3.5.0, nhận diện tsudev (siêu dữ liệu,
  chân trang, token, bộ favicon / og-image / manifest), CSP, cổng kiểm `kiem-tra` + CI + hook gitleaks.

### Sửa
- `kiem-tra`: trong bản build bỏ qua `http://localhost` trần (không cổng, không đường dẫn) - thư viện dùng làm URL gốc
  để phân tích đường dẫn, không gọi mạng; mã nguồn vẫn bắt mọi dạng (12/11/2026).
