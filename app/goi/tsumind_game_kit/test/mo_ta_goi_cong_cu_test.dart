import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsumind_game_kit/src/cap_nhat/chu_ky.dart';
import 'package:tsumind_game_kit/src/cap_nhat/mo_ta_goi.dart';
import 'package:tsumind_game_kit/src/cap_nhat/phien_ban.dart';

/// Tệp do `tools/mo-ta-goi.mjs --ky` của tsumind-game-kit sinh thật (khoá thử đã bỏ, APK giả 2 byte): app phải đọc được đúng định dạng đó.
const _noiDung =
    '{"v":1,"product":"thu","platform":"android","arch":"arm64-v8a","version":"1.1.2","asset":"tsumind-thu-1.1.2-ar'
    'm64-v8a.apk","size":2,"sha256":"87428fc522803d31065e7bce3cf03fe475096631e5e07bbd7a0fde60c4cf25c7"}\n';
const _chuKy =
    'eyJhbGciOiJFZERTQSIsImtpZCI6InRodS11cGRhdGVyLTEifQ..G3iHTTymlXRtiS4u4vZxiOpleP1l661fSbfxEshT21dtHOje'
    'oNyam-rYiEbXHpaMKI5cFglTuMXczcRukuIDBg';
const _ghim = 'thu-updater-1:7WrtHf7iMV3pHSBXXsO7at8CZXX74-AjmAd1TmCBELk';

void main() {
  Future<MoTaGoi> kiem(String nd) => MoTaGoi.kiem(
    utf8.encode(nd),
    _chuKy,
    khoa: docKhoaCapNhat(_ghim),
    sanPham: 'thu',
    abi: 'arm64-v8a',
    moiNhat: PhienBan.thu('1.1.2')!,
    dangChay: PhienBan.thu('1.1.1')!,
  );

  test('app nhận mô tả gói ký bằng công cụ phát hành', () async {
    final m = await kiem(_noiDung);
    expect(m.tep, 'tsumind-thu-1.1.2-arm64-v8a.apk');
    expect(m.byte, 2);
  });

  test('sửa một ký tự của mô tả gói thì từ chối', () {
    expect(kiem(_noiDung.replaceFirst('"size":2', '"size":3')), throwsA(isA<LoiBanKe>()));
  });

  test('trần dung lượng chứa được APK thô thật (arm64 khoảng 18 MB)', () {
    expect(MoTaGoi.tranGoi, greaterThan(19 * 1000 * 1000));
  });
}
