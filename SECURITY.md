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
- App Android (`app/`, ADR-0002 game-kit): KHÔNG khai báo quyền `INTERNET` (CI `android.yml` kiểm), APK phát hành chỉ ký ngoại
  tuyến bằng khoá của chủ dự án (`docs/PHAT_HANH.md` của game-kit).
- Không tải tài nguyên từ máy chủ ngoài (CDN, phông web, analytics); mọi tệp đi kèm repo.
- Repo còn `web/`: CSP nghiêm trong `web/_headers`. Bản máy tính Tauri (nếu có): CSP ở `src-tauri/tauri.conf.json`. Cả hai: không
  `unsafe-eval`, không nới CSP để chữa lỗi.
- Bí mật không bao giờ vào repo. Org gói Free nên repo private KHÔNG có secret scanning / push protection phía
  GitHub: lớp chặn là hook `.githooks/pre-commit` + CI (gitleaks binary ghim sha256, không chấp nhận `gitleaks:allow`).
- Phụ thuộc npm (nếu có) ghim bằng lockfile, cài bằng `npm ci`; `npm audit` trước phát hành.
