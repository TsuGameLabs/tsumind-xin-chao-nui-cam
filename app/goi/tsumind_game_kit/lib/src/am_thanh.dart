import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'am_thanh_windows.dart';

/// Các tiếng có trong `assets/am/`, sinh bằng `tools/sinh-am-thanh.py` của game-kit.
enum Tieng { cham, dung, sai, thang, nhat, canh, va }

/// Phát tiếng ngắn qua SoundPool của Android hoặc PlaySound của Windows. Nền tảng khác hoặc máy không phát được thì im lặng, không báo lỗi.
abstract final class AmThanh {
  static const _kenh = MethodChannel('tsumind_game_kit/am_thanh');

  /// Các tiếng đã yêu cầu phát, chỉ để test kiểm.
  @visibleForTesting
  static void Function(Tieng t, double nhip)? theoDoi;

  /// Nạp trước mọi tiếng khi mở app để lần phát đầu không trễ.
  static void nap() {
    final ten = [for (final t in Tieng.values) t.name];
    if (AmThanhWindows.mot case final w?) {
      unawaited(w.nap(ten).catchError((Object _) {}));
    } else {
      _goi('nap', ten);
    }
  }

  /// [nuaCung]: nâng cao độ, 0 tới 12 nửa cung.
  static void phat(Tieng t, {int nuaCung = 0}) {
    final nhip = pow(2, nuaCung.clamp(0, 12) / 12).toDouble();
    theoDoi?.call(t, nhip);
    if (AmThanhWindows.mot case final w?) return w.phat(t.name, nhip);
    _goi('phat', {'ten': t.name, 'nhip': nhip});
  }

  static void _goi(String ham, Object? ts) => unawaited(_kenh.invokeMethod<void>(ham, ts).catchError((Object _) {}));
}
