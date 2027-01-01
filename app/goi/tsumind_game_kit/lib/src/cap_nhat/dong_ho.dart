import 'dart:ffi';

import 'package:ffi/ffi.dart';

import '../nen_tang.dart';

/// Thời gian từ lúc máy khởi động, TÍNH CẢ lúc máy ngủ và không đổi khi chỉnh giờ máy (APP_INTEGRITY 2.2.3). Chỉ dùng để đo khoảng.
/// Linux/Android: `CLOCK_BOOTTIME`; Windows: `GetTickCount64`. Không đọc được thì dùng [Stopwatch] (không tính lúc ngủ).
Duration dongHoMay() => _doc();

final Duration Function() _doc = _chon();

Duration Function() _chon() {
  try {
    final d = laWindows ? _windows() : _boottime();
    if (d() > Duration.zero) return d;
  } on Object {
    // Rơi xuống đồng hồ dự phòng.
  }
  final s = Stopwatch()..start();
  return () => s.elapsed;
}

Duration Function() _windows() {
  final f = DynamicLibrary.open('kernel32.dll').lookupFunction<Uint64 Function(), int Function()>('GetTickCount64');
  return () => Duration(milliseconds: f());
}

final class _Timespec extends Struct {
  @Long()
  external int giay;
  @Long()
  external int nano;
}

const _clockBoottime = 7;

Duration Function() _boottime() {
  final f = DynamicLibrary.process().lookupFunction<Int Function(Int, Pointer<_Timespec>), int Function(int, Pointer<_Timespec>)>('clock_gettime');
  return () => using((a) {
    final t = a<_Timespec>();
    if (f(_clockBoottime, t) != 0) throw StateError('clock_gettime');
    return Duration(seconds: t.ref.giay, microseconds: t.ref.nano ~/ 1000);
  });
}
