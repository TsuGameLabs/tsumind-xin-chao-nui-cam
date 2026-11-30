<img src="web/shared/logo-mark-128.webp" alt="TsuDEV" width="48" height="59" />

# Xin Chào Núi Cấm

Trò chơi khám phá vùng Núi Cấm (An Giang): ghép các ô cùng cấp trên lưới để nâng dần lên các biểu tượng của Núi Cấm. Phù hợp trẻ em, đồ hoạ tươi sáng, âm thanh nhẹ nhàng.

Một sản phẩm của [TsuDEV](https://tsudev.com).

- **Hạng sản phẩm**: C - ngoại tuyến (`AUTH_AND_ACCOUNT.md` mục 1): mở ra là chơi, không tài khoản, không máy chủ.
- **Thể loại**: Trò chơi khám phá
- **Tên miền dự kiến**: `https://xin-chao-nui-cam.tsudev.com` (chưa trỏ DNS - xem `logs/STATE.md`)
- **Repo**: `TsuGameLabs/tsumind-xin-chao-nui-cam` (private) - danh mục chung ở `TsuGameLabs/tsumind-game-kit`.

## Chạy trong 5 phút

Yêu cầu: Node >= 22, `gitleaks` (hook pre-commit bắt buộc), bash.

```bash
npm run prepare       # bật hook .githooks/pre-commit (một lần sau khi clone)
npm run dev           # http://127.0.0.1:4100/ - áp đúng CSP của web/_headers
npm run kiem-tra      # cổng kiểm game: tham chiếu, CSP, nhận diện tsudev, tài sản bắt buộc, gitleaks
npm run check-standards   # cổng kiểm quy ước tsudev
```

## Cấu trúc

```
web/                 gốc phục vụ - deploy thẳng thư mục này (Cloudflare Pages)
web/_headers         CSP + tiêu đề bảo mật
web/shared/          token tsudev, chân trang tsudev, style chung game (đồng bộ từ tsudev-game-kit - đừng sửa tại đây)
docs/                tài liệu riêng của repo
logs/                STATE.md, LOCKS.md, handover/ - phối hợp giữa các phiên
.standards/          bản sao CHỈ-ĐỌC bộ quy ước tsudev
tools/, .githooks/   công cụ + hook (đồng bộ từ tsudev-game-kit)
```

## Phát hành

Pages project riêng cho game; deploy `web/` từ đúng `origin/main` sau khi `npm run kiem-tra` và
`npm run check-standards` đạt. Phiên bản và CHANGELOG theo `.standards/docs/VERSIONING.md`.

Bảo mật: `SECURITY.md`. Ghi công: `NOTICE.md`. Giấy phép: `LICENSE`.
