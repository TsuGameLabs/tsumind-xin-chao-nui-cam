import 'dart:typed_data';

import 'chu_ky.dart';
import 'phien_ban.dart';

/// Khoá công khai ký bản kê, ghim lúc dựng (`kid` → Ed25519 base64url). Nguồn: tệp `versions-jwks.json` cạnh bản kê (`nguon.dart`).
/// Khoá có xoay: thêm `kid` mới vào đây, không thay thế cứng một khoá.
const khoaBanKe = {'tsu-versions-2026b': '6WL-wocmhJK_ULIwy9UUcedAKT5jJZ3tEIliytVk4q0'};

/// Bản kê đã qua kiểm chữ ký và hạn dùng (APP_INTEGRITY 2.1).
class BanKe {
  const BanKe._(this.phatHanh, this._sanPham);

  static const toiDaByte = 256 * 1024;
  static const _songToiDa = Duration(days: 7);
  static const _lechDongHo = Duration(hours: 1);

  final DateTime phatHanh;
  final Map<String, Object?> _sanPham;

  /// Ném [LoiBanKe] khi có gì sai: chữ ký, định dạng, hết hạn, thời gian vô lý.
  static Future<BanKe> kiem(Uint8List noiDung, String chuKy, {required DateTime bayGio, Map<String, String> khoa = khoaBanKe}) async {
    if (noiDung.length > toiDaByte) throw const LoiBanKe('bản kê quá lớn');
    await kiemChuKyEd25519(noiDung, chuKy, khoa);
    final m = doiTuong(giaiJson(noiDung));
    final iat = m['issued_at'], exp = m['expires_at'];
    if (m['v'] != 1 || iat is! int || exp is! int) throw const LoiBanKe('định dạng không hỗ trợ');
    final ra = _gio(iat), het = _gio(exp);
    if (het.difference(ra) > _songToiDa || !het.isAfter(bayGio) || ra.isAfter(bayGio.add(_lechDongHo))) {
      throw const LoiBanKe('bản kê hết hạn hoặc sai thời gian');
    }
    return BanKe._(ra, doiTuong(m['products']));
  }

  /// Bản `latest` của [sanPham] trên [kenh] và [nenTang]; có `platforms.<nền tảng>` thì chỉ xét mục đó (2.1.1). `null` khi không có.
  PhienBan? moiNhat({required String sanPham, required String kenh, required String nenTang}) => _ban('latest', sanPham, kenh, nenTang);

  /// Bản thấp nhất còn được dùng (`min`, tuỳ chọn, cạnh `latest`); `null` khi bản kê không có.
  PhienBan? toiThieu({required String sanPham, required String kenh, required String nenTang}) => _ban('min', sanPham, kenh, nenTang);

  PhienBan? _ban(String truong, String sanPham, String kenh, String nenTang) {
    final c = _tai(_tai(_tai(_sanPham, sanPham), 'channels'), kenh);
    if (c == null) return null;
    final p = _tai(_tai(c, 'platforms'), nenTang);
    final v = (p ?? c)[truong];
    return PhienBan.thu(v is String ? v : null);
  }

  static Map<String, Object?>? _tai(Map<String, Object?>? m, String k) {
    final v = m?[k];
    return v is Map<String, Object?> ? v : null;
  }

  static DateTime _gio(int s) {
    if (s < 0 || s > 4102444800) throw const LoiBanKe('thời gian ngoài miền');
    return DateTime.fromMillisecondsSinceEpoch(s * 1000, isUtc: true);
  }
}
