// Ảnh chụp app cho trang giới thiệu (Phase G2) - KHÔNG phải test CI (nằm ngoài test/).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';
import 'package:xin_chao_nui_cam/giao_dien/man_choi.dart';
import 'package:xin_chao_nui_cam/giao_dien/man_phu.dart';
import 'package:xin_chao_nui_cam/giao_dien/tuy_chon.dart';
import 'package:xin_chao_nui_cam/main.dart';

import 'phong_chup.dart';

void main() {
  setUpAll(napPhong);

  NoiLuuBoNho noi() {
    final n = NoiLuuBoNho();
    CaiDat(n, thongTinGame.id).daXemHuongDan = true;
    return n;
  }

  void manHinh(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.625;
    addTearDown(t.view.reset);
  }

  testWidgets('1-man-chinh', (t) async {
    manHinh(t);
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: noi(), manDau: (_) => const ManChinh()));
    await t.pumpAndSettle();
    await choAnh(t);
    await expectLater(find.byType(UngDungGame), matchesGoldenFile('anh/1-man-chinh.png'));
  });

  testWidgets('2-dang-ghep', (t) async {
    manHinh(t);
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: noi(), manDau: (_) => const ManChoi(hatGiong: 11)));
    await t.pumpAndSettle();
    for (final c in [0, 1, 2, 3, 4, 0, 2, 4, 1, 3, 2, 0, 4, 1, 3, 2, 0, 4]) {
      await t.tap(find.byKey(ValueKey('cot-$c')));
      for (var k = 0; k < 40; k++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }
    await choAnh(t);
    await expectLater(find.byType(UngDungGame), matchesGoldenFile('anh/2-dang-ghep.png'));
  });

  testWidgets('3-bo-suu-tap', (t) async {
    manHinh(t);
    final n = noi();
    TuyChon.cua(n).kham(5);
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: n, manDau: (_) => const ManBoSuuTap()));
    await t.pumpAndSettle();
    await choAnh(t);
    await expectLater(find.byType(UngDungGame), matchesGoldenFile('anh/3-bo-suu-tap.png'));
  });
}
