import 'dart:typed_data';

import 'chu_ky.dart';
import 'phien_ban.dart';

/// Khoá công khai của "khoá updater" riêng game, ghim lúc dựng: `--dart-define=TSU_UPDATER_KEY=<kid>:<base64url>`.
/// Để trống (chưa tạo khoá) ⇒ đóng an toàn: chỉ hiện "Tải thủ công", KHÔNG BAO GIỜ bỏ qua chữ ký (APP_INTEGRITY 2.7.1).
const khoaCapNhatGhim = String.fromEnvironment('TSU_UPDATER_KEY');

Map<String, String> docKhoaCapNhat(String s) {
  final i = s.indexOf(':');
  return i <= 0 || i == s.length - 1 ? const {} : {s.substring(0, i): s.substring(i + 1)};
}

/// Mô tả gói đã qua kiểm: chữ ký bằng khoá updater, đúng sản phẩm/nền tảng/ABI, đúng bản `latest`, mới hơn bản đang chạy.
class MoTaGoi {
  const MoTaGoi._(this.phienBan, this.tep, this.byte, this.sha256);

  final PhienBan phienBan;
  final String tep;
  final int byte;
  final String sha256;

  static const toiDaByte = 16 * 1024;
  /// Trần gói Windows: bộ cài đã nén, bằng giới hạn một tệp của site (25 MiB, ADR-0003).
  static const tranGoiWindows = 25 * 1024 * 1024;
  static const tranGoi = 20 * 1024 * 1024; // APK THÔ mỗi ABI, bằng TRAN_THO trong android.yml (ADR-0002 mục 3.3); 10 MiB là trần đã nén

  /// Tên tệp cài đúng khuôn của site `game.tsumind.com/tai/` (ADR-0003, ADR-0004).
  static String tenTep(String id, String phienBan, String abi, {String nenTang = 'android'}) =>
      nenTang == 'windows' ? 'tsumind-${id}_${phienBan}_windows-$abi-setup.exe' : 'tsumind-$id-$phienBan-$abi.apk';

  static Future<MoTaGoi> kiem(
    Uint8List noiDung,
    String chuKy, {
    required Map<String, String> khoa,
    required String sanPham,
    required String abi,
    required PhienBan moiNhat,
    required PhienBan dangChay,
    String nenTang = 'android',
  }) async {
    if (noiDung.length > toiDaByte) throw const LoiBanKe('mô tả gói quá lớn');
    await kiemChuKyEd25519(noiDung, chuKy, khoa);
    final m = doiTuong(giaiJson(noiDung));
    final v = PhienBan.thu(m['version'] is String ? m['version'] as String : null);
    final byte = m['size'], sha = m['sha256'], tep = m['asset'];
    if (m['v'] != 1 || m['product'] != sanPham || m['platform'] != nenTang || m['arch'] != abi) {
      throw const LoiBanKe('mô tả gói không đúng sản phẩm hoặc máy');
    }
    // Chặn phát lại mô tả hợp lệ của bản CŨ đặt dưới thư mục bản mới (tấn công hạ cấp dù chữ ký đúng).
    if (v == null || v != moiNhat || v.compareTo(dangChay) <= 0) throw const LoiBanKe('mô tả gói không phải bản mới');
    if (byte is! int || byte <= 0 || byte > (nenTang == 'windows' ? tranGoiWindows : tranGoi)) throw const LoiBanKe('dung lượng gói sai');
    if (sha is! String || !RegExp(r'^[0-9a-f]{64}$').hasMatch(sha)) throw const LoiBanKe('SHA-256 sai khuôn');
    if (tep != tenTep(sanPham, v.chu, abi, nenTang: nenTang)) throw const LoiBanKe('tên gói sai khuôn');
    return MoTaGoi._(v, tep as String, byte, sha);
  }
}
