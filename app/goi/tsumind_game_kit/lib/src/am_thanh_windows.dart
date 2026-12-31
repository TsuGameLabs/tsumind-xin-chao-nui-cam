import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';

/// Đổi cao độ một tệp WAV PCM bằng cách đổi tần số lấy mẫu ở phần đầu (giữ nguyên mẫu âm thanh). Trả bản sao.
Uint8List doiNhipWav(Uint8List wav, double nhip) {
  final ra = Uint8List.fromList(wav);
  final b = ByteData.sublistView(ra);
  if (ra.length < 44 || b.getUint32(0) != 0x52494646 || b.getUint32(12) != 0x666d7420) throw const FormatException('không phải WAV');
  final tanSo = (b.getUint32(24, Endian.little) * nhip).round();
  b.setUint32(24, tanSo, Endian.little);
  b.setUint32(28, tanSo * b.getUint16(32, Endian.little), Endian.little);
  return ra;
}

typedef _PlaySoundC = Int32 Function(Pointer<Uint8>, IntPtr, Uint32);
typedef _PlaySoundD = int Function(Pointer<Uint8>, int, int);

/// Phát tiếng ngắn bằng `PlaySoundW` của Windows. Mỗi lần một tiếng: tiếng mới cắt tiếng cũ.
class AmThanhWindows {
  AmThanhWindows._(this._phat);

  static AmThanhWindows? _mot;

  /// `null` khi không chạy trên Windows thật (vd. test giao diện).
  static AmThanhWindows? get mot => !Platform.isWindows
      ? null
      : _mot ??= AmThanhWindows._(
          DynamicLibrary.open('${Platform.environment['SystemRoot'] ?? r'C:\Windows'}\\System32\\winmm.dll').lookupFunction<_PlaySoundC, _PlaySoundD>('PlaySoundW'),
        );

  static const _async = 0x1, _khongMacDinh = 0x2, _boNho = 0x4;

  final _PlaySoundD _phat;
  final _goc = <String, Uint8List>{};

  /// PlaySound đọc bộ nhớ này trong lúc phát nên KHÔNG giải phóng; số ô có hạn (số tiếng x số nhịp dùng trong game).
  final _o = <(String, double), Pointer<Uint8>>{};

  Future<void> nap(List<String> ten) async {
    for (final t in ten) {
      final d = await rootBundle.load('packages/tsumind_game_kit/assets/am/$t.wav');
      _goc[t] = Uint8List.sublistView(d);
    }
  }

  void phat(String ten, double nhip) {
    final g = _goc[ten];
    if (g == null) return;
    final p = _o.putIfAbsent((ten, nhip), () {
      final w = doiNhipWav(g, nhip);
      final o = malloc<Uint8>(w.length);
      o.asTypedList(w.length).setAll(0, w);
      return o;
    });
    _phat(p, 0, _async | _khongMacDinh | _boNho);
  }
}
