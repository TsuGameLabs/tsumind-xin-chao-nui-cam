import 'package:tsumind_game_kit/tsumind_game_kit.dart';

import '../loi/van_ghep.dart';

/// Tuỳ chọn riêng của Xin Chào Núi Cấm: cấp biểu tượng cao nhất đã khám phá (bộ sưu tập) và ván đang chơi dở.
class TuyChon {
  TuyChon._(this._kho, this._khoVan) {
    _capDaKham = _kho.doc()['cap_da_kham'] as int? ?? 1;
  }

  static final _bo = Expando<TuyChon>();

  static TuyChon cua(NoiLuu noi) => _bo[noi] ??= TuyChon._(
        KhoLuu(noi: noi, tienTo: 'xin-chao-nui-cam.tuy-chon', phienBan: 1),
        KhoLuu(noi: noi, tienTo: 'xin-chao-nui-cam.van', phienBan: 1),
      );

  final KhoLuu _kho, _khoVan;
  late int _capDaKham;

  /// Ván đang chơi dở, null nếu không có.
  VanGhep? vanDo() => VanGhep.tuMap(_khoVan.doc());

  /// Lưu sau mỗi nước đi: máy tắt app giữa chừng cũng không mất ván.
  void luuVan(VanGhep v) => v.het ? xoaVan() : _khoVan.ghi(v.thanhMap());

  void xoaVan() => _khoVan.xoaHet();

  int get capDaKham => _capDaKham;

  /// Ghi nhận cấp vừa đạt; trả về true nếu là khám phá mới.
  bool kham(int cap) {
    if (cap <= _capDaKham) return false;
    _capDaKham = cap;
    _kho.ghi({'cap_da_kham': cap});
    return true;
  }
}
