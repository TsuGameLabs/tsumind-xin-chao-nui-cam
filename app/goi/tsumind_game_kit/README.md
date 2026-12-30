# tsumind_game_kit

Khung dùng chung cho app trò chơi TsuMIND (Flutter 3.50.3), theo
[ADR-0002](../../docs/adr/0002-tro-choi-la-app-android-truoc-bo-choi-tren-trinh-duyet.md). Sửa giao diện chung ở đây một lần,
mọi game nhận khi nâng thẻ.

| Thành phần | Tệp | Việc |
| --- | --- | --- |
| `taoChuDe`, `TokenTsuMind` | `lib/src/chu_de.dart` | Chủ đề Material 3 Sáng/Tối theo token `DESIGN_SYSTEM.md`, màu nhấn riêng từng game |
| `KhoLuu`, `NoiLuu` | `lib/src/kho_luu.dart` | Lưu JSON có phiên bản + di trú; dữ liệu hỏng không làm app sập (giữ bản hỏng ở `<id>.hong`) |
| `CaiDat`, `PhanHoi` | `lib/src/cai_dat.dart` | Âm thanh, rung, giảm chuyển động, Sáng/Tối/Theo máy; phản hồi chạm |
| `AmThanh`, `Tieng` | `lib/src/am_thanh.dart`, `android/` | Bảy tiếng ngắn trong `assets/am/` phát bằng `SoundPool`; sinh lại bằng `python3 tools/sinh-am-thanh.py`. Máy không phát được thì game vẫn chạy, chỉ không có tiếng |
| `SoKyLuc`, `KetQuaLuot` | `lib/src/ky_luc.dart` | Kỷ lục theo cấp, sao 0-3, mở khoá cấp kế khi cấp trước có sao |
| `chayGame`, `UngDungGame`, `DichVuGame`, `TuTamDung` | `lib/src/ung_dung.dart` | Khởi động app, khoá hướng, cung cấp dịch vụ xuống cây widget, tự tạm dừng khi rời app |
| `ManMoDau`, `ManCaiDat`, `ManGioiThieu`, `moHuongDan`, `moTamDung`, `moKetQua`, `HangSao`, `OSoLieu` | `lib/src/man_hinh.dart` | Các màn và hộp thoại chung |

## Dùng trong repo game

Repo game riêng tư nên CI không kéo được gói qua git từ repo này. Gói được **chép một chiều** vào `app/goi/tsumind_game_kit/`
của từng repo game (giống khung web), kèm `NGUON.txt` ghi commit nguồn:

```bash
node tools/dong-bo-goi-flutter.mjs --check    # lệch thì thoát 1
node tools/dong-bo-goi-flutter.mjs --apply    # rồi commit ở TỪNG repo game
```

```yaml
# app/pubspec.yaml của repo game
dependencies:
  tsumind_game_kit:
    path: goi/tsumind_game_kit
```

KHÔNG sửa bản sao trong repo game.

## Phát triển

```bash
cd goi/tsumind_game_kit
flutter pub get && flutter analyze --fatal-infos && flutter test
```

Đổi gói: tăng `version` trong `pubspec.yaml`, ghi `CHANGELOG.md` của repo, gộp PR, rồi `--apply` và mở PR ở từng repo game.
