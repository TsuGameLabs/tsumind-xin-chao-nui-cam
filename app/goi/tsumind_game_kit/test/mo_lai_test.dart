import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Giữ các điểm bắt buộc của luồng tự mở lại sau cập nhật (APP_INTEGRITY 2.7.2). Phần này là mã Android thuần nên test ở đây chỉ
/// kiểm mã nguồn và manifest, không thay cho lượt thử trên máy ghi ở `update_gate.relaunch.device_check` của từng game.
void main() {
  // Chạy được cả từ thư mục gói lẫn từ app của game (CI game: `flutter test goi/tsumind_game_kit/test/...`).
  final goc = ['', 'goi/tsumind_game_kit/'].map((t) => '${t}android/src/main').firstWhere((t) => File('$t/java/com/tsumind/gamekit/CapNhat.java').existsSync());
  String doc(String t) => File('$goc/$t').readAsStringSync();
  String java(String t) => doc('java/com/tsumind/gamekit/$t.java');

  test('manifest khai bộ nhận MY_PACKAGE_REPLACED và activity trung chuyển', () {
    final m = doc('AndroidManifest.xml');
    expect(m, contains('SauCapNhatReceiver'));
    expect(m, contains('android.intent.action.MY_PACKAGE_REPLACED'));
    expect(m, contains('TrungChuyenActivity'));
    expect(m, contains('android.permission.POST_NOTIFICATIONS'));
  });

  test('cài xong: activity trung chuyển mở lại app', () {
    final s = java('TrungChuyenActivity');
    final xong = s.substring(s.indexOf('STATUS_SUCCESS'));
    expect(xong, contains('getLaunchIntentForPackage'));
    expect(xong, contains('startActivity'));
  });

  test('đường dự phòng: chỉ báo khi chính app vừa cập nhật, không startActivity từ bộ nhận', () {
    final s = java('SauCapNhatReceiver');
    expect(s, contains('if (!co || !chinhMinhCai(c) || !vuaXong(c)) return;'));
    expect(s, contains('PendingIntent.getActivity'));
    expect(s, isNot(contains('.startActivity(')));
  });

  test('API 34+: PendingIntent kết quả cài cho phép mở màn xác nhận', () {
    expect(java('CapNhat'), contains('MODE_BACKGROUND_ACTIVITY_START_ALLOWED'));
  });

  test('kết quả cài mở ở task riêng, không kéo màn xác nhận đã huỷ lên trước', () {
    expect(java('CapNhat'), contains('FLAG_ACTIVITY_MULTIPLE_TASK'));
  });
}
