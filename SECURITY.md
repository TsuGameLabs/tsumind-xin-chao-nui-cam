# Chính sách bảo mật

Repo này thuộc hệ sinh thái [TsuMIND](https://tsudev.com) và tuân theo chính sách chung tại <!-- TMNC-EXCEPTION: tên miền cũ còn phục vụ tới khi tsumind.com trả 200 (TM4/TM6) -->
[`.standards/SECURITY.md`](.standards/SECURITY.md) cùng chuẩn
[`.standards/docs/SECURITY_BASELINE.md`](.standards/docs/SECURITY_BASELINE.md).

## Báo lỗ hổng

KHÔNG mở issue công khai. Báo riêng qua GitHub Security Advisory của repo (tab Security -> Report a vulnerability),
hoặc kênh nêu trong `.standards/SECURITY.md`. Kèm mô tả, bước tái hiện, phạm vi ảnh hưởng.

## Riêng các game TsuMIND

- Webapp TĨNH, hạng C (ngoại tuyến): không máy chủ, không tài khoản, không thu dữ liệu cá nhân. Điểm / lịch sử chỉ ở
  `localStorage` của người chơi. Mức phân loại dữ liệu cao nhất: D0.
- Không tải tài nguyên từ máy chủ ngoài (CDN, phông web, analytics); mọi tệp đi kèm repo.
- CSP nghiêm trong `web/_headers`: không `unsafe-eval`, không nới CSP để chữa lỗi.
- Bí mật không bao giờ vào repo. Org gói Free nên repo private KHÔNG có secret scanning / push protection phía
  GitHub: lớp chặn là hook `.githooks/pre-commit` + CI (gitleaks binary ghim sha256, không chấp nhận `gitleaks:allow`).
- Phụ thuộc npm (nếu có) ghim bằng lockfile, cài bằng `npm ci`; `npm audit` trước phát hành.
