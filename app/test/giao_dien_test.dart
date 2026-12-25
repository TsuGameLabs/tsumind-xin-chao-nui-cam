import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';
import 'package:xin_chao_nui_cam/giao_dien/man_choi.dart';
import 'package:xin_chao_nui_cam/giao_dien/man_phu.dart';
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
    expect(find.text('Xin Chào Núi Cấm'), findsOneWidget);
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
}
