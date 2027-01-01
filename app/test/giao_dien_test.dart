import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';
import 'package:xin_chao_nui_cam/giao_dien/man_choi.dart';
import 'package:xin_chao_nui_cam/giao_dien/man_phu.dart';
import 'package:xin_chao_nui_cam/giao_dien/tuy_chon.dart';
import 'package:xin_chao_nui_cam/loi/van_ghep.dart';
import 'package:xin_chao_nui_cam/main.dart';

NoiLuuBoNho noiDaXemHuongDan() {
  final n = NoiLuuBoNho();
  CaiDat(n, thongTinGame.id).daXemHuongDan = true;
  return n;
}

void main() {
  testWidgets('màn chính: tên game, nút chơi, nút phụ', (t) async {
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: noiDaXemHuongDan(), manDau: (_) => const ManChinh()));
    await t.pumpAndSettle();
    expect(find.textContaining('Núi Cấm', findRichText: true), findsOneWidget);
    expect(find.text('Chơi ngay'), findsOneWidget);
    expect(find.text('Bộ sưu tập'), findsOneWidget);
  });

  testWidgets('bộ sưu tập: 1 mở, 6 khoá', (t) async {
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: noiDaXemHuongDan(), manDau: (_) => const ManBoSuuTap()));
    await t.pumpAndSettle();
    expect(find.text('Lúa Núi Cấm'), findsOneWidget);
    expect(find.text('???'), findsNWidgets(6));
  });

  testWidgets('chơi tới đầy bàn: hộp kết quả, ghi kỷ lục', (t) async {
    // Tìm hạt giống mà chuỗi chạm cột 0,1,2,3,4,0,... làm đầy bàn sớm nhất (mô phỏng đúng lõi giao diện dùng).
    var hat = 0, it = 1 << 30;
    for (var h = 0; h < 300; h++) {
      final v = VanGhep(hatGiong: h);
      var i = 0;
      while (!v.het && i < it) {
        v.tha(i % kichThuoc);
        i++;
      }
      if (v.het && i < it) (hat, it) = (h, i);
    }
    final n = noiDaXemHuongDan();
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: n, manDau: (_) => ManChoi(hatGiong: hat)));
    await t.pumpAndSettle();
    final mau = VanGhep(hatGiong: hat);
    for (var i = 0; i < it; i++) {
      mau.tha(i % kichThuoc);
      await t.tap(find.byKey(ValueKey('cot-${i % kichThuoc}')), warnIfMissed: false);
      // Chuỗi khung diễn bằng Future.delayed: chờ đủ để chuỗi gộp dài nhất diễn xong.
      for (var k = 0; k < 70; k++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      final soO = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('o-')).evaluate().length;
      expect(soO, mau.ban.whereType<O>().length, reason: 'giao diện khớp lõi sau lần chạm $i');
    }
    await t.pumpAndSettle();
    expect(find.text('Đầy bàn rồi!'), findsOneWidget);
    expect(SoKyLuc(n, thongTinGame.id).tot(0), isNotNull);
    await t.widget<GiuVan>(find.byType(GiuVan)).ghi!();
    expect(SoKyLuc(n, thongTinGame.id).top(0).length, 1, reason: 'ghi trước khi khoá không ghi trùng kỷ lục');
  });

  testWidgets('thoát giữa ván: màn chính mời chơi tiếp, mở lại đúng bàn cũ; chơi lại thì bỏ ván cũ', (t) async {
    final n = noiDaXemHuongDan();
    Future<void> moApp() async {
      await t.pumpWidget(UngDungGame(key: UniqueKey(), thongTin: thongTinGame, noi: n, manDau: (_) => const ManChinh()));
      await t.pumpAndSettle();
    }

    await moApp();
    await t.tap(find.text('Chơi ngay'));
    await t.pumpAndSettle();
    for (final c in [0, 2, 4]) {
      await t.tap(find.byKey(ValueKey('cot-$c')));
      await t.pumpAndSettle();
    }
    final truoc = TuyChon.cua(n).vanDo()!;
    expect(truoc.ban.whereType<O>().length, 3);
    expect(t.widget<GiuVan>(find.byType(GiuVan)).ban, isFalse, reason: 'ván tự lưu nên không hoãn khoá cập nhật');
    // Tắt app đột ngột rồi mở lại.
    await moApp();
    await t.tap(find.textContaining('Chơi tiếp'));
    await t.pumpAndSettle();
    expect(find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('o-')), findsNWidgets(3));
    expect(TuyChon.cua(n).vanDo()!.maTran, truoc.maTran);
    await t.tap(find.byTooltip('Tạm dừng'));
    await t.pumpAndSettle();
    await t.tap(find.text('Chơi lại'));
    await t.pumpAndSettle();
    expect(TuyChon.cua(n).vanDo(), isNull);
  });

  testWidgets('giữ và hoàn tác cập nhật nhãn', (t) async {
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: noiDaXemHuongDan(), manDau: (_) => const ManChoi(hatGiong: 4)));
    await t.pumpAndSettle();
    expect(find.text('Hoàn tác (3)'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('cot-0')));
    await t.pumpAndSettle();
    await t.tap(find.text('Hoàn tác (3)'));
    await t.pumpAndSettle();
    expect(find.text('Hoàn tác (2)'), findsOneWidget);
    await t.tap(find.bySemanticsLabel(RegExp(r'^Ô giữ trống')));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'^Ô giữ: ')), findsOneWidget);
  });

  // Cổng ADR-0002 mục 3.3: 4,7 inch, máy tính bảng dọc/ngang, cỡ chữ hệ thống 1,3 và 2,0, Sáng/Tối.
  for (final (ten, co) in const [('4,7 inch', Size(375, 667)), ('nhỏ 320', Size(320, 568)), ('dài', Size(412, 915)), ('bảng dọc', Size(800, 1280)), ('bảng ngang', Size(1280, 800))]) {
    for (final chu in const [1.0, 1.3, 2.0]) {
      testWidgets('không tràn: $ten, chữ $chu', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = co;
        t.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        t.platformDispatcher.textScaleFactorTestValue = chu;
        t.platformDispatcher.platformBrightnessTestValue = chu == 1.3 ? Brightness.dark : Brightness.light;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);
        final n = noiDaXemHuongDan();
        await SoKyLuc(n, thongTinGame.id).ghi(0, KetQuaLuot(diem: 1234, sao: 2, giay: 0, luot: 7, ngay: DateTime(2026)));
        for (final man in const [ManChinh(), ManChoi(hatGiong: 11), ManBoSuuTap(), ManKyLuc()]) {
          await t.pumpWidget(UngDungGame(key: UniqueKey(), thongTin: thongTinGame, noi: n, manDau: (_) => man));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: '${man.runtimeType}');
          // Màn 320 dp nhỏ hơn mức hỗ trợ (4,7 inch): chỉ cần không tràn, cột bàn còn 45 dp.
          if (co.width >= 360) await expectLater(t, meetsGuideline(androidTapTargetGuideline));
          await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        }
      });
    }
  }

  testWidgets('giảm chuyển động: màn chính hiện đủ ngay, không chờ hoạt ảnh', (t) async {
    final n = noiDaXemHuongDan();
    CaiDat(n, thongTinGame.id).giamChuyenDong = true;
    await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: n, manDau: (_) => const ManChinh()));
    await t.pump();
    await t.pump();
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  for (final co in const [Size(384, 592), Size(375, 667)]) {
    testWidgets('màn thấp ${co.width}x${co.height}: mọi nút màn chính thấy ngay, không phải cuộn', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = co;
      t.view.padding = const FakeViewPadding(top: 24);
      addTearDown(t.view.reset);
      final n = noiDaXemHuongDan();
      await SoKyLuc(n, thongTinGame.id).ghi(0, KetQuaLuot(diem: 90, sao: 0, giay: 0, luot: 4, ngay: DateTime(2026)));
      await t.pumpWidget(UngDungGame(thongTin: thongTinGame, noi: n, manDau: (_) => const ManChinh()));
      await t.pumpAndSettle();
      expect(t.getRect(find.text('Cách chơi')).bottom, lessThanOrEqualTo(co.height));
    });
  }
}
