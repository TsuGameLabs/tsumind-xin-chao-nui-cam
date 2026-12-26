<img src="app/assets/logo.png" alt="Xin Chào Núi Cấm" width="48" height="48" />

# Xin Chào Núi Cấm

Trò chơi khám phá vùng Núi Cấm (An Giang): ghép các ô cùng cấp trên lưới để nâng dần lên các biểu tượng của Núi Cấm. Phù hợp trẻ em, đồ hoạ tươi sáng, âm thanh nhẹ nhàng.

Một sản phẩm của [TsuMIND](https://tsudev.com) (thương hiệu trò chơi: TsuGameLabs). <!-- TMNC-EXCEPTION: tên miền cũ còn phục vụ tới khi tsumind.com trả 200 (TM4/TM6) -->

- **Hạng sản phẩm**: C - ngoại tuyến (`AUTH_AND_ACCOUNT.md` mục 1): mở ra là chơi, không tài khoản, không máy chủ.
- **Thể loại**: Trò chơi khám phá
- **Trang giới thiệu**: https://game.tsumind.com/xin-chao-nui-cam/ (dựng từ `TsuGameLabs/tsumind-game-kit`, ADR-0003). Tên miền cũ
  `xin-chao-nui-cam.tsumind.com` / `xin-chao-nui-cam.tsudev.com` chuyển hướng 301 về đó (26/12/2026). <!-- TMNC-EXCEPTION: tên miền cũ đang chuyển hướng (D-07) -->
- **Tải app**: https://github.com/TsuGameLabs/tsumind-xin-chao-nui-cam-releases/releases/latest (APK ký, kèm `SHA256SUMS.txt`)
- **Repo**: `TsuGameLabs/tsumind-xin-chao-nui-cam` (private) - danh mục chung ở `TsuGameLabs/tsumind-game-kit`.

## App Android (ADR-0002 game-kit: app cài đặt, Android trước)

Từ 25/12/2026 trò chơi phát hành bằng **app Android** (`app/`, Flutter 3.50.3, `com.tsumind.xinchaonuicam`); bản chơi trên
trình duyệt (`web/`) đã gỡ 26/12/2026 (ADR-0003 game-kit mục 4.4), còn trong lịch sử git. App không có quyền mạng, không quảng cáo, không thu thập dữ liệu.

```bash
cd app
flutter pub get
flutter analyze --fatal-infos && flutter test          # luật ghép + giao diện
flutter run                                            # máy thật / giả lập Android 7.0+
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64
```

| Phần | Nơi |
| --- | --- |
| Luật ghép Dart thuần (không Flutter) | `app/lib/loi/van_ghep.dart` - lưới 5x5, gộp nhóm ≥ 2 cùng cấp, chuỗi, giữ, hoàn tác; trả về từng khung để diễn hoạt ảnh |
| Giao diện | `app/lib/giao_dien/` - màn chơi (ô rơi, hút về đích, nảy lên cấp), bộ sưu tập 7 biểu tượng, kỷ lục |
| Ảnh biểu tượng | `app/assets/bieu-tuong/cap-1..7.webp` - thu từ `web/assets/level-*.webp` (384 px, tổng ~200 KB) |
| Khung chung (chép từ game-kit, KHÔNG sửa) | `app/goi/tsumind_game_kit/` |
| CI | `.github/workflows/android.yml` - phân tích, test, APK tách ABI + AAB, kiểm quyền, tải ≤ 10 MiB |

## Cổng kiểm

Yêu cầu: Node >= 22, `gitleaks` (hook pre-commit bắt buộc), bash.

```bash
npm run prepare           # bật hook .githooks/pre-commit (một lần sau khi clone)
npm run kiem-tra          # cổng kiểm khung: LF, tệp bí mật, gitleaks, dấu vết hệ thống cũ (repo chỉ còn app)
npm run check-standards   # cổng kiểm quy ước TsuMIND
```

## Cấu trúc

```
app/                 app Android Flutter (luật chơi, giao diện, test, tool/chup_anh_test.dart)
app/goi/             gói tsumind_game_kit chép từ game-kit (đừng sửa tại đây)
brand/nguon/         logo gốc của game
docs/                tài liệu riêng của repo
logs/                STATE.md, LOCKS.md, handover/ - phối hợp giữa các phiên
.standards/          bản sao CHỈ-ĐỌC bộ quy ước TsuMIND
tools/, .githooks/   công cụ + hook (đồng bộ từ tsumind-game-kit)
```

## Phát hành

CI (`.github/workflows/android.yml`) dựng APK tách ABI trên mỗi lượt `main`; chủ dự án ký ngoại tuyến và đăng lên
`TsuGameLabs/tsumind-xin-chao-nui-cam-releases` bằng `tools/ky-phat-hanh-apk.sh` của game-kit (`docs/PHAT_HANH.md` ở đó). Dấu vân tay
chứng chỉ ký (SHA-256): `5D:AB:11:2E:7E:A8:3B:B4:AD:B3:2D:EA:AC:8C:09:1D:ED:D9:69:7F:C8:CB:89:72:2A:EF:9C:39:E8:7D:1A:D5`.
Phiên bản và CHANGELOG theo `.standards/docs/VERSIONING.md`.

Bảo mật: `SECURITY.md`. Ghi công: `NOTICE.md`. Giấy phép: `LICENSE`.
