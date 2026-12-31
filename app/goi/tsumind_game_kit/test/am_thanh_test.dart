import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsumind_game_kit/src/am_thanh_windows.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final da = <(Tieng, double)>[];
  setUp(() {
    da.clear();
    AmThanh.theoDoi = (t, n) => da.add((t, n));
  });
  tearDown(() => AmThanh.theoDoi = null);

  test('mỗi tiếng có đúng một tệp', () {
    final tep = Directory('assets/am').listSync().map((f) => f.uri.pathSegments.last).toSet();
    expect(tep, {for (final t in Tieng.values) '${t.name}.wav'});
  });

  test('chuỗi đúng càng dài tiếng càng cao, tối đa một quãng tám', () {
    final p = PhanHoi(CaiDat(NoiLuuBoNho(), 'thu'));
    for (final n in [1, 2, 3, 6, 50]) {
      p.dung(n);
    }
    final nhip = [for (final d in da) d.$2];
    expect(nhip.first, 1);
    expect(nhip[1], greaterThan(nhip[0]));
    expect(nhip[2], greaterThan(nhip[1]));
    expect(nhip.last, 2);
  });

  test('Windows: đổi cao độ bằng tần số lấy mẫu, mẫu âm thanh giữ nguyên, mọi tệp đều đọc được', () {
    for (final t in Tieng.values) {
      final goc = File('assets/am/${t.name}.wav').readAsBytesSync();
      final cao = doiNhipWav(goc, 2);
      int o(List<int> w, int vt) => ByteData.sublistView(Uint8List.fromList(w)).getUint32(vt, Endian.little);
      expect(o(cao, 24), o(goc, 24) * 2);
      expect(o(cao, 28), o(goc, 28) * 2);
      expect(cao.sublist(44), goc.sublist(44));
    }
    expect(() => doiNhipWav(Uint8List(100), 1), throwsFormatException);
  });

  test('tắt âm thanh thì không phát gì', () {
    final p = PhanHoi(CaiDat(NoiLuuBoNho(), 'thu')..amThanh = false);
    p
      ..cham()
      ..dung()
      ..sai()
      ..thang();
    expect(da, isEmpty);
  });
}
