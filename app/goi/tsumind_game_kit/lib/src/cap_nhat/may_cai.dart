import 'dart:async';

import 'package:flutter/services.dart';

/// Giai đoạn của phiên cài bản mới tại máy.
enum PhaCai { roi, dangCho, daGui, xong, loi }

/// Cầu nối tới phần cài đặt của hệ điều hành (Android: PackageInstaller; Windows: bộ cài Inno Setup). Tách thành giao diện để test thay bằng bản giả.
abstract interface class MayCai {
  /// Vân tay SHA-256 (hex thường) của các chứng thư đang ký gói app.
  Future<List<String>> chuKyGoi();

  /// ABI của máy trong số ABI game phát hành (`arm64-v8a`, `armeabi-v7a`), hoặc `null`.
  Future<String?> abi();

  Future<bool> duocCaiGoi();
  Future<void> moCaiDatNguon();

  /// Xin quyền thông báo (Android 13+) để có đường dự phòng mở lại app sau cập nhật. Không ném lỗi.
  Future<void> xinThongBao();

  /// Tải [url] vào bộ nhớ đệm của app, dừng khi vượt [byte], kiểm SHA-256. Ném [PlatformException] khi sai.
  Future<void> tai({required String url, required int byte, required String sha256});

  /// (đã tải, tổng) byte.
  Future<(int, int)> tienDo();

  /// Ghi gói đã tải vào phiên cài và `commit` khi app đang ở trước mặt.
  Future<void> cai();
  Future<(PhaCai, String?)> trangThai();
  Future<void> huy();
  Future<void> moTrang(String url);
  Future<void> chiaSe(String vanBan);
}

class MayCaiAndroid implements MayCai {
  const MayCaiAndroid();
  static const _kenh = MethodChannel('tsumind_game_kit/cap_nhat');

  @override
  Future<List<String>> chuKyGoi() async => await _kenh.invokeListMethod<String>('chuKy') ?? const [];
  @override
  Future<String?> abi() => _kenh.invokeMethod<String>('abi');
  @override
  Future<bool> duocCaiGoi() async => await _kenh.invokeMethod<bool>('duocCai') ?? false;
  @override
  Future<void> moCaiDatNguon() => _kenh.invokeMethod<void>('moCaiDatNguon');
  @override
  Future<void> xinThongBao() => _kenh.invokeMethod<void>('xinThongBao').catchError((Object _) {});
  @override
  Future<void> tai({required String url, required int byte, required String sha256}) =>
      _kenh.invokeMethod<void>('tai', {'url': url, 'byte': byte, 'sha256': sha256});
  @override
  Future<(int, int)> tienDo() async {
    final l = await _kenh.invokeListMethod<int>('tienDo') ?? const [0, 0];
    return (l[0], l[1]);
  }

  @override
  Future<void> cai() => _kenh.invokeMethod<void>('cai');
  @override
  Future<(PhaCai, String?)> trangThai() async {
    final m = await _kenh.invokeMapMethod<String, Object?>('trangThai') ?? const {};
    return (PhaCai.values.firstWhere((p) => p.name == m['pha'], orElse: () => PhaCai.roi), m['ma'] as String?);
  }

  @override
  Future<void> huy() => _kenh.invokeMethod<void>('huy');
  @override
  Future<void> moTrang(String url) => _kenh.invokeMethod<void>('moTrang', {'url': url});
  @override
  Future<void> chiaSe(String vanBan) => _kenh.invokeMethod<void>('chiaSe', {'van_ban': vanBan});
}
