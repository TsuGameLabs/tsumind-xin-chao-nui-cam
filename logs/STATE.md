# STATE.md - Trạng thái project

> Agent đọc file này ở đầu mỗi phiên và cập nhật ở cuối mỗi phiên.
> Quy trình: `.standards/docs/AGENT_PROTOCOL.md`.

## Hàng đợi task (làm từ trên xuống)

> Kế hoạch chung của mảng game (CSP, deploy, danh mục, token): `../tsudev-game-kit/logs/handover/20261112-01_ban-giao-hoan-thien-mang-tro-choi.md`.

- [ ] Chốt tên miền (đề xuất `https://xin-chao-nui-cam.tsudev.com`), tạo Pages project, deploy `web/`; cập nhật canonical / og:url nếu khác.
- [ ] Đưa game vào trang danh mục sản phẩm ở tsudev.com (cần phiên repo `tsudev`).
- [ ] Chuyển màu cứng trong CSS của game sang token tsudev (`DESIGN_SYSTEM.md`).
- [ ] Tách `<script>` nội tuyến khỏi `web/index.html` rồi bỏ `'unsafe-inline'` khỏi `script-src` trong `web/_headers`.

## Đang thực hiện

| Task | Agent | Bắt đầu |
| --- | --- | --- |

## Đã hoàn thành (mới nhất trên cùng)

- 12/11/2026 - Dựng repo độc lập trong hệ sinh thái tsudev, chuẩn hoá theo bộ quy ước tsudev v3.5.0 (xem `CHANGELOG.md`).

## Quyết định quan trọng

> Quyết định kiến trúc lớn thì viết ADR riêng theo `docs/templates/ADR.md` và chỉ
> ghi một dòng tham chiếu ở đây.

- 12/11/2026 - Game thuộc hệ sinh thái tsudev, repo private ở org `TsuGameLabs`; hạng C, dữ liệu D0; nơi khác tích hợp
  bằng liên kết. Khung dùng chung đồng bộ một chiều từ `TsuGameLabs/tsudev-game-kit`.

## Sự cố bảo mật

> Ghi theo `.standards/docs/SECURITY_BASELINE.md` mục 9. Để trống nếu chưa có.

- (chưa có)
