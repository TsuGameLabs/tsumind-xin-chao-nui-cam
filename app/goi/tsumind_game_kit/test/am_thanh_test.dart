import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
