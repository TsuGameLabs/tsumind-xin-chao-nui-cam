import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Hàm di trú dữ liệu từ phiên bản `tu` lên `tu + 1`.
typedef DiTru = Map<String, Object?> Function(Map<String, Object?> duLieu);

/// Nơi đọc/ghi thô (tách để test không cần nền tảng).
abstract class NoiLuu {
  String? doc(String khoa);
  Future<void> ghi(String khoa, String giaTri);
  Future<void> xoa(String khoa);

  /// Mọi giá trị đã lưu (để xuất dữ liệu cho người dùng, I6). Mặc định rỗng.
  Map<String, String> tatCa() => const {};

  /// Xong khi mọi lượt ghi đã gọi trước đó đã xuống máy. Không ném lỗi.
  Future<void> choGhi() async {}
}

class NoiLuuSharedPreferences implements NoiLuu {
  NoiLuuSharedPreferences(this._p);
  final SharedPreferences _p;
  final _dangGhi = <Future<void>>{};

  Future<void> _theoDoi(Future<bool> f) {
    late final Future<void> g;
    g = f.then<void>((_) {}, onError: (Object _) {}).whenComplete(() => _dangGhi.remove(g));
    _dangGhi.add(g);
    return f;
  }

  @override
  Future<void> choGhi() => Future.wait(_dangGhi.toList());

  static Future<NoiLuuSharedPreferences> mo() async => NoiLuuSharedPreferences(await SharedPreferences.getInstance());

  @override
  String? doc(String khoa) => _p.getString(khoa);
  @override
  Future<void> ghi(String khoa, String giaTri) => _theoDoi(_p.setString(khoa, giaTri));
  @override
  Future<void> xoa(String khoa) => _theoDoi(_p.remove(khoa));
  @override
  Map<String, String> tatCa() => {
    for (final k in _p.getKeys())
      if (_p.get(k) is String) k: _p.getString(k)!,
  };
}

class NoiLuuBoNho implements NoiLuu {
  final Map<String, String> du = {};
  @override
  String? doc(String khoa) => du[khoa];
  @override
  Future<void> ghi(String khoa, String giaTri) async => du[khoa] = giaTri;
  @override
  Future<void> xoa(String khoa) async => du.remove(khoa);
  @override
  Map<String, String> tatCa() => Map.of(du);
  @override
  Future<void> choGhi() async {}
}

/// Kho lưu có phiên bản + di trú (thay `taoKhoLuu` của khung web cũ). Dữ liệu D0, chỉ trên thiết bị.
///
/// Mỗi game một [tienTo] (vd. `lat-manh-ghep`). Dữ liệu hỏng hoặc từ phiên bản mới hơn app không làm app sập:
/// trả về [macDinh] và giữ bản hỏng ở khoá `<tienTo>.hong` để không mất dữ liệu người chơi.
class KhoLuu {
  KhoLuu({required this.noi, required this.tienTo, required this.phienBan, this.diTru = const {}, this.macDinh = const {}})
      : assert(phienBan >= 1);

  final NoiLuu noi;
  final String tienTo;
  final int phienBan;

  /// `diTru[n]` nâng dữ liệu từ phiên bản n lên n + 1.
  final Map<int, DiTru> diTru;
  final Map<String, Object?> macDinh;

  String get _khoa => '$tienTo.du-lieu';

  Map<String, Object?> doc() {
    final tho = noi.doc(_khoa);
    if (tho == null) return Map.of(macDinh);
    try {
      final goc = jsonDecode(tho);
      if (goc is! Map<String, Object?>) throw const FormatException('không phải đối tượng');
      final v0 = goc['v'];
      final du0 = goc['du'];
      if (v0 is! int || du0 is! Map<String, Object?>) throw const FormatException('thiếu v/du');
      if (v0 > phienBan) throw FormatException('phiên bản $v0 mới hơn app ($phienBan)');
      var v = v0;
      var du = du0;
      while (v < phienBan) {
        final f = diTru[v];
        if (f == null) throw FormatException('thiếu di trú từ $v');
        du = f(Map.of(du));
        v++;
      }
      return {...macDinh, ...du};
    } on FormatException {
      noi.ghi('$tienTo.hong', tho);
      return Map.of(macDinh);
    }
  }

  Future<void> ghi(Map<String, Object?> du) => noi.ghi(_khoa, jsonEncode({'v': phienBan, 'du': du}));

  Future<void> xoaHet() => noi.xoa(_khoa);
}
