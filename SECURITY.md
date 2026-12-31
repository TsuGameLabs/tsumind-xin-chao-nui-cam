# Chính sách bảo mật

Repo này thuộc hệ sinh thái [TsuMIND](https://tsumind.com) và tuân theo chính sách chung tại
[`.standards/SECURITY.md`](.standards/SECURITY.md) cùng chuẩn
[`.standards/docs/SECURITY_BASELINE.md`](.standards/docs/SECURITY_BASELINE.md).

## Báo lỗ hổng

KHÔNG mở issue công khai. Báo riêng qua GitHub Security Advisory của repo (tab Security -> Report a vulnerability),
hoặc kênh nêu trong `.standards/SECURITY.md`. Kèm mô tả, bước tái hiện, phạm vi ảnh hưởng.

## Riêng các game TsuMIND

- Hạng C (ngoại tuyến): không máy chủ, không tài khoản, không thu dữ liệu cá nhân. Điểm / lịch sử chỉ lưu trên máy người
  chơi. Mức phân loại dữ liệu cao nhất: D0.
- App (`app/`, Flutter) chỉ dùng mạng để kiểm tra và tải bản cập nhật từ `tsumind.com` và `game.tsumind.com` (`network-egress.json`).
  Gói cập nhật chỉ được cài khi chữ ký mô tả gói, dung lượng và SHA-256 đều khớp. Bản phát hành ký ngoại tuyến bằng khoá của chủ
  dự án (`docs/PHAT_HANH.md` của game-kit). Bản Windows chưa có chữ ký Authenticode: đối chiếu SHA-256 trên trang tải.
- Không tải tài nguyên từ máy chủ ngoài (CDN, phông web, analytics); mọi tệp đi kèm repo.
- Repo còn `web/`: CSP nghiêm trong `web/_headers`. Bản máy tính Tauri (nếu có): CSP ở `src-tauri/tauri.conf.json`. Cả hai: không
  `unsafe-eval`, không nới CSP để chữa lỗi.
- Bí mật không bao giờ vào repo. Repo công khai: mọi thứ đã đẩy lên coi như đã lộ, phải thu hồi chứ không chỉ xoá. GitHub đã bật secret scanning
  và push protection; lớp chặn của mình là hook `.githooks/pre-commit` + CI (gitleaks binary ghim sha256, không chấp nhận `gitleaks:allow`).
- Phụ thuộc npm (nếu có) ghim bằng lockfile, cài bằng `npm ci`; `npm audit` trước phát hành.
