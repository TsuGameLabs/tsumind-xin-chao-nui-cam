// Ảnh chụp app cho trang giới thiệu (Phase G2) - KHÔNG phải test CI (nằm ngoài test/).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';
import 'package:xin_chao_nui_cam/giao_dien/hieu_ung_ghep.dart';
import 'package:xin_chao_nui_cam/giao_dien/o_bieu_tuong.dart';
import 'package:xin_chao_nui_cam/giao_dien/ket_qua.dart';
import 'package:xin_chao_nui_cam/giao_dien/man_choi.dart';
import 'package:xin_chao_nui_cam/giao_dien/man_phu.dart';
import 'package:xin_chao_nui_cam/giao_dien/tuy_chon.dart';
import 'package:xin_chao_nui_cam/loi/van_ghep.dart';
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
    final n = noi();
    TuyChon.cua(n).kham(5);
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: n, manDau: (_) => const ManChinh()));
    await t.pumpAndSettle();
    await choAnh(t);
    await chup(t, ('anh/1-man-chinh.png'));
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
    await chup(t, ('anh/2-dang-ghep.png'));
  });

  testWidgets('3-bo-suu-tap', (t) async {
    manHinh(t);
    final n = noi();
    TuyChon.cua(n).kham(5);
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: n, manDau: (_) => const ManBoSuuTap()));
    await t.pumpAndSettle();
    await choAnh(t);
    await chup(t, ('anh/3-bo-suu-tap.png'));
  });

  // Ảnh rà soát (không đưa lên trang): Tối, kết quả, kỷ lục, cỡ chữ 2,0, máy tính bảng ngang.
  Future<void> raSoat(WidgetTester t, String ten, Widget man, {bool toi = false, Size co = const Size(1080, 2340), double dpr = 2.625, double chu = 1, Future<void> Function()? lam, bool vanDo = false}) async {
    t.view.physicalSize = co;
    t.view.devicePixelRatio = dpr;
    t.view.padding = FakeViewPadding(top: 24 * dpr, bottom: 24 * dpr);
    t.platformDispatcher.textScaleFactorTestValue = chu;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final n = noi();
    CaiDat(n, thongTinGame.id).cheDoSang = toi ? CheDoSang.toi : CheDoSang.sang;
    TuyChon.cua(n).kham(4);
    if (vanDo) {
      final v = VanGhep(hatGiong: 11);
      for (final c in [0, 1, 2, 3, 4, 0, 2]) {
        v.tha(c);
      }
      TuyChon.cua(n).luuVan(v);
    }
    await SoKyLuc(n, thongTinGame.id).ghi(0, KetQuaLuot(diem: 1234, sao: 1, giay: 0, luot: 4, ngay: DateTime(2026, 12, 27)));
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: n, manDau: (_) => man));
    await t.pumpAndSettle();
    await lam?.call();
    await choAnh(t);
    await chup(t, ('anh/ra-soat/$ten.png'));
  }

  // Hiệu ứng ghép ra cấp 2-7 (hàng) ở bốn thời điểm (cột).
  testWidgets('rs hieu ung', (t) => raSoat(t, 'hieu-ung', Material(
        color: const Color(0xFF1F4B4B),
        child: Column(children: [
          for (var c = 2; c <= capToiDa; c++)
            Expanded(child: Row(children: [
              for (final u in const [0.12, 0.35, 0.6, 0.85])
                Expanded(child: Center(child: SizedBox.square(dimension: 46, child: Stack(clipBehavior: Clip.none, children: [
                  OBieuTuong(cap: c),
                  Positioned.fill(left: c == capToiDa ? -46 : -23, top: c == capToiDa ? -46 : -23, right: c == capToiDa ? -46 : -23, bottom: c == capToiDa ? -46 : -23, child: CustomPaint(painter: HieuUngGhep(u, c))),
                ])))),
            ])),
        ]),
      )));
  testWidgets('rs chinh toi', (t) => raSoat(t, 'chinh-toi', const ManChinh(), toi: true));
  testWidgets('rs chinh do dang', (t) => raSoat(t, 'chinh-do-dang', const ManChinh(), vanDo: true));
  testWidgets('rs chinh chu lon', (t) => raSoat(t, 'chinh-chu-2', const ManChinh(), co: const Size(750, 1334), dpr: 2, chu: 2));
  testWidgets('rs chinh ngang', (t) => raSoat(t, 'chinh-ngang', const ManChinh(), co: const Size(1280, 800), dpr: 1));
  testWidgets('rs choi toi', (t) => raSoat(t, 'choi-toi', const ManChoi(hatGiong: 11), toi: true, lam: () => thaNhieu(t)));
  testWidgets('rs choi nho', (t) => raSoat(t, 'choi-nho', const ManChoi(hatGiong: 11), co: const Size(750, 1334), dpr: 2, chu: 1.3, lam: () => thaNhieu(t)));
  testWidgets('rs choi ngang', (t) => raSoat(t, 'choi-ngang', const ManChoi(hatGiong: 11), co: const Size(1280, 800), dpr: 1, lam: () => thaNhieu(t)));
  testWidgets('rs suu tap toi', (t) => raSoat(t, 'suu-tap-toi', const ManBoSuuTap(), toi: true));
  testWidgets('rs ky luc', (t) => raSoat(t, 'ky-luc', const ManKyLuc()));
  testWidgets('rs huong dan toi', (t) => raSoat(t, 'huong-dan-toi', const ManChinh(), toi: true, lam: () async {
        await t.tap(find.text('Cách chơi'));
        await t.pumpAndSettle();
      }));
  testWidgets('rs ket qua', (t) => raSoat(t, 'ket-qua', Builder(builder: (c) => TextButton(onPressed: () => moKetQuaNui(c, diem: 2310, capCaoNhat: 7, soDiLac: 2, sao: 1, kyLucMoi: true), child: const Text('mở'))), lam: () async {
        await t.tap(find.text('mở'));
        await t.pumpAndSettle();
      }));
}

/// Chụp có bóng đổ thật (flutter test mặc định vẽ bóng thành khối đen).
Future<void> chup(WidgetTester t, String tep) async {
  debugDisableShadows = false;
  void veLai(RenderObject o) {
    o.markNeedsPaint();
    o.visitChildren(veLai);
  }

  veLai(t.binding.renderViews.first);
  await t.pump();
  await expectLater(find.byType(UngDungGame), matchesGoldenFile(tep));
  debugDisableShadows = true;
}

Future<void> thaNhieu(WidgetTester t) async {
  for (final c in [0, 1, 2, 3, 4, 0, 2, 4, 1, 3, 2, 0, 4, 1, 3, 2, 0, 4]) {
    await t.tap(find.byKey(ValueKey('cot-$c')));
    for (var k = 0; k < 40; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }
}
