import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'am_thanh.dart';
import 'kho_luu.dart';

enum CheDoSang { theoMay, sang, toi }

/// Cài đặt chung mọi game: âm thanh, rung, giảm chuyển động, chế độ sáng/tối, đã xem hướng dẫn.
class CaiDat extends ChangeNotifier {
  CaiDat(NoiLuu noi, String tienTo) : _kho = KhoLuu(noi: noi, tienTo: '$tienTo.cai-dat', phienBan: 1) {
    final d = _kho.doc();
    _amThanh = d['am_thanh'] as bool? ?? true;
    _rung = d['rung'] as bool? ?? true;
    _giamChuyenDong = d['giam_chuyen_dong'] as bool? ?? false;
    _daXemHuongDan = d['da_xem_huong_dan'] as bool? ?? false;
    final s = d['che_do_sang'];
    _cheDoSang = CheDoSang.values.firstWhere((e) => e.name == s, orElse: () => CheDoSang.theoMay);
  }

  final KhoLuu _kho;
  late bool _amThanh, _rung, _giamChuyenDong, _daXemHuongDan;
  late CheDoSang _cheDoSang;

  bool get amThanh => _amThanh;
  bool get rung => _rung;
  bool get giamChuyenDong => _giamChuyenDong;
  bool get daXemHuongDan => _daXemHuongDan;
  CheDoSang get cheDoSang => _cheDoSang;

  set amThanh(bool v) => _dat(() => _amThanh = v);
  set rung(bool v) => _dat(() => _rung = v);
  set giamChuyenDong(bool v) => _dat(() => _giamChuyenDong = v);
  set daXemHuongDan(bool v) => _dat(() => _daXemHuongDan = v);
  set cheDoSang(CheDoSang v) => _dat(() => _cheDoSang = v);

  void _dat(VoidCallback f) {
    f();
    _kho.ghi({
      'am_thanh': _amThanh,
      'rung': _rung,
      'giam_chuyen_dong': _giamChuyenDong,
      'da_xem_huong_dan': _daXemHuongDan,
      'che_do_sang': _cheDoSang.name,
    });
    notifyListeners();
  }

  /// Thời lượng hoạt ảnh theo cài đặt + "giảm chuyển động" của hệ điều hành.
  Duration thoiLuong(Duration goc, {bool heThongGiam = false}) =>
      (_giamChuyenDong || heThongGiam) ? Duration.zero : goc;
}

/// Phản hồi rung và âm thanh, tôn trọng cài đặt.
class PhanHoi {
  const PhanHoi(this.caiDat);
  final CaiDat caiDat;

  /// Thang ngũ cung: chuỗi đúng liên tiếp nghe lên cao dần.
  static const _bac = [0, 2, 4, 7, 9, 12];

  void tieng(Tieng t, {int nuaCung = 0}) {
    if (caiDat.amThanh) AmThanh.phat(t, nuaCung: nuaCung);
  }

  void cham() {
    if (caiDat.rung) HapticFeedback.selectionClick();
    tieng(Tieng.cham);
  }

  /// [chuoi]: số lần đúng liên tiếp (1 là lần đầu), càng dài tiếng càng cao.
  void dung([int chuoi = 1]) {
    if (caiDat.rung) HapticFeedback.lightImpact();
    tieng(Tieng.dung, nuaCung: _bac[(chuoi - 1).clamp(0, _bac.length - 1)]);
  }

  void sai() {
    if (caiDat.rung) HapticFeedback.mediumImpact();
    tieng(Tieng.sai);
  }

  void thang() {
    if (caiDat.rung) HapticFeedback.heavyImpact();
    tieng(Tieng.thang);
  }
}
