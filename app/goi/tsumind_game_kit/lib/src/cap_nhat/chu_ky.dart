import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart' show DartEd25519;

/// Tệp ký hoặc bản kê hỏng, sai chữ ký, hết hạn hay không đúng đối tượng. App bỏ qua tệp đó, không khoá vì nó.
class LoiBanKe implements Exception {
  const LoiBanKe(this.thongBao);
  final String thongBao;
  @override
  String toString() => 'LoiBanKe: $thongBao';
}

Uint8List giaiBase64Url(String s) {
  try {
    return base64Url.decode(base64Url.normalize(s));
  } on FormatException {
    throw const LoiBanKe('base64url hỏng');
  }
}

Object? giaiJson(List<int> b) {
  try {
    return jsonDecode(utf8.decode(b));
  } on FormatException {
    throw const LoiBanKe('JSON hỏng');
  }
}

Map<String, Object?> doiTuong(Object? v) => v is Map<String, Object?> ? v : throw const LoiBanKe('không phải object');

/// Kiểm chữ ký tách `base64url(header)..base64url(chữ ký)` (APP_INTEGRITY 2.1) của [noiDung] bằng khoá trong [khoa]
/// (`kid` → khoá công khai Ed25519 dạng base64url). Kiểm TRƯỚC khi đọc nội dung. Khoá rỗng ⇒ đóng an toàn (từ chối).
Future<void> kiemChuKyEd25519(Uint8List noiDung, String chuKy, Map<String, String> khoa) async {
  final phan = chuKy.trim().split('.');
  if (chuKy.length > 1024 || phan.length != 3 || phan[1].isNotEmpty) throw const LoiBanKe('chữ ký sai khuôn');
  final dau = doiTuong(giaiJson(giaiBase64Url(phan[0])));
  final k = khoa[dau['kid']];
  if (dau.length != 2 || dau['alg'] != 'EdDSA' || k == null || k.isEmpty) throw const LoiBanKe('khoá hoặc thuật toán lạ');
  final than = base64Url.encode(noiDung).replaceAll('=', '');
  final ky = giaiBase64Url(phan[2]);
  final dung =
      ky.length == 64 &&
      await DartEd25519().verify(
        ascii.encode('${phan[0]}.$than'),
        signature: Signature(ky, publicKey: SimplePublicKey(giaiBase64Url(k), type: KeyPairType.ed25519)),
      );
  if (!dung) throw const LoiBanKe('chữ ký sai');
}
