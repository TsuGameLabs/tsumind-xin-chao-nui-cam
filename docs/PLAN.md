# PLAN.md - tsumind-xin-chao-nui-cam

> Kế hoạch theo Phase (`.standards/docs/AGENT_PROTOCOL.md` mục 4.2). Phase TM7 (đổi tên TsuDEV → TsuMIND) đã xong ở
> PR `chore(brand): đổi tên TsuDEV → TsuMIND (TM7)`; phần dưới là phần chờ, làm ngay khi điều kiện đạt.

## Phase TM7b - Phần chờ của TM7 (làm ngay khi điều kiện đạt, không chờ phiếu mới)

- [x] **B9 bật tên miền mới** (01/12/2026, phiếu game-kit TM7H: canonical/og/og-image sang `tsumind.com`, đã deploy) - mở khoá khi `curl -sI https://xin-chao-nui-cam.tsumind.com` trả `200` VÀ game-kit đã đặt
      `danh-muc.json` `mien.hien_hanh = "tsumind.com"` (TM7b game-kit). Việc: chạy lại `chuan-hoa-tsumind.py xin-chao-nui-cam`
      (canonical / og:url / og:image), README mục Tên miền, gỡ các dòng `tsudev\.com` khỏi `allowlist-legacy.txt`,
      deploy Pages. Pages project `tsudev-xin-chao-nui-cam` giữ tên (hạ tầng, D-07); `xin-chao-nui-cam.tsudev.com` còn 301 tới TM11.
- [x] **B7 CI kiểm tên nghiêm** - bước `NAMING_LEGACY=full NAMING_STRICT=1 .standards/scripts/check-naming.sh` thêm ở
      `khung/.github/workflows/standards.yml` của game-kit rồi đồng bộ về (không sửa tại đây). Repo này đã thoát 0 khi TM7 xong.
      - Xong 01/12/2026: game-kit #13 thêm bước nghiêm vào `khung/` CI, đồng bộ về repo này ở #9.
- [ ] **Email `@tsumind.com`** - mở khoá khi TM10 báo xong; repo hiện không có địa chỉ email riêng.

## Phase G5 - App Android, bỏ chơi trên trình duyệt (ADR-0002 game-kit, chủ dự án 25/12/2026)

Nguồn: TsuGameLabs/tsumind-game-kit `docs/adr/0002-tro-choi-la-app-android-truoc-bo-choi-tren-trinh-duyet.md`. Thứ tự toàn mảng: G1 Lật Mảnh Ghép → G2 trang giới thiệu 6 game → G3 Nối Hình → G4 Chú Chim → G5 Xin Chào Núi Cấm → G6 Luyện Gõ Phím.

- [x] (rà 29/12/2026: `minSdk` 24, `applicationId` đúng, lõi `app/lib/loi/` không import Flutter) Thư mục `app/`: Flutter 3.50.3, `applicationId` `com.tsumind.xinchaonuicam`, lõi luật chơi Dart thuần ở `app/lib/loi/` (không import
      Flutter) + test đơn vị phủ mọi luật; giao diện: widget Flutter + hoạt ảnh ẩn ngầm (ghép ô theo lượt); khung chung qua gói `tsumind_game_kit` chép một chiều vào `app/goi/` (`tools/dong-bo-goi-flutter.mjs` của game-kit; repo riêng tư nên CI không kéo git dependency được).
- [ ] Giữ luật ghép ô cùng cấp, chuỗi biểu tượng Núi Cấm, đồ hoạ tươi sáng cho trẻ em, âm thanh nhẹ.
- [ ] Đủ màn: mở đầu, chọn cấp/chặng, hướng dẫn lần đầu, tạm dừng/tiếp tục (tự dừng khi rời app), kết quả + sao, kỷ lục, cài đặt âm thanh/rung,
      giới thiệu + quyền riêng tư; toàn bộ tiếng Việt.
- [ ] (rà 29/12/2026: quyền và kích thước ĐẠT, CI kiểm ở mọi PR; còn khởi động lạnh và khung hình, cần máy thật) Không quyền `INTERNET`; APK mỗi ABI tải ≤ 10 MiB (thô ≤ 20 MiB); khởi động lạnh ≤ 2 giây; 60 khung hình/giây không khung > 32 ms (ADR-0002 mục 3.3).
- [x] (rà 29/12/2026: CI Android đạt ở PR 1.1.0, mọi action ghim SHA) Workflow CI `android.yml`: phân tích, test, dựng APK tách ABI + AAB ở mọi PR, kiểm quyền và kích thước; action ghim SHA.
- [x] Gỡ `web/` (26/12/2026, ADR-0003 game-kit mục 4.4 sửa 26/12/2026 - chưa có người chơi thật nên không chờ APK đầu tiên): trang giới thiệu ở `game.tsumind.com/xin-chao-nui-cam/`, giữ trong lịch sử git.
- [ ] Cổng phát hành (ADR-0002 mục 3.4): chơi thử trên máy thật/giả lập, ảnh chụp app thật, `app-integrity.json` `platforms: ["android"]`,
      ghi ngày đạt cổng vào `docs/ARCHITECTURE.md`. Khoá ký phát hành: chỉ chủ dự án (Environment duyệt tay).

## Phase G8 - Giao diện riêng, bản 1.1.0 (phiếu game-kit BG-0043, chủ dự án 27/12/2026)

Lỗi thấy ở bản 1.0.0 (P1 nặng nhất):

| Mức | Lỗi | Xử lý |
| --- | --- | --- |
| P1 | Chữ in sẵn trong ảnh ô không đọc được ở cỡ ô trên bàn | Hình không chữ cho ô, tranh gốc chỉ ở bộ sưu tập |
| P1 | Chế độ Tối: màu nhấn đậm trên nền tối, dưới 4,5:1 | Sửa ở gói chung |
| P1 | Cỡ chữ 2,0 trên 4,7 inch: hộp thoại tràn | Sửa ở gói chung |
| P2 | Biểu tượng thanh trạng thái trắng trên nền sáng | Sửa ở gói chung |
| P2 | Mở đầu trống, chung khuôn với 4 game kia; ô khoá là đĩa xám | Đường lên núi, bóng hình |

- [x] Dựng giao diện mới + test: 5 cỡ màn x 3 cỡ chữ, vùng chạm, nhãn trợ năng, màn thấp, giảm chuyển động (29/12/2026).
- [x] Chạy bản release trên giả lập Android 7.0 (khoảng 170 lượt thả, không lỗi) và mở được trên Android 16 (29/12/2026).
- [ ] Chủ dự án xem ảnh trước/sau (PR #23) rồi mới gộp.
- [x] Chạy bản phát hành trên giả lập Android 7.0: thao tác ngẫu nhiên, 0 lỗi (29/12/2026).
- [ ] Máy thật (chủ dự án): khởi động lạnh ≤ 2 giây, 60 khung hình/giây, TalkBack. Giả lập máy LM không đo được: thiếu RAM, riêng
      ứng dụng Cài đặt đã mất 3,6-4,9 giây.
- [ ] Sau khi gộp: ảnh mới lên `game.tsumind.com`, chủ dự án ký + đăng 1.1.0.
