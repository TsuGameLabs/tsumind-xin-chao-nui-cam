import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

const _tt = ThongTinGame(id: 'thu', ten: 'Thử', moTa: '', phienBan: '1', logo: '', cachChoi: [('Bước', 'Nội dung', Icons.touch_app)]);

void main() {
  Object? kq;
  Future<void> dung(WidgetTester t, Future<Object?> Function(BuildContext) mo) async {
    kq = null;
    await t.pumpWidget(UngDungGame(thongTin: _tt, noi: NoiLuuBoNho(), manDau: (c) => TextButton(onPressed: () async => kq = await mo(c), child: const Text('mở'))));
    await t.tap(find.text('mở'));
    await t.pumpAndSettle();
  }

  const windows = TargetPlatformVariant(<TargetPlatform>{TargetPlatform.windows});
  Future<Object?> ketQua(BuildContext c) => moKetQua(c, tieuDe: 'Hết ván', sao: 1, soLieu: const []);

  testWidgets('Esc đóng màn con, không làm gì ở màn đầu', (t) async {
    await t.pumpWidget(UngDungGame(
      thongTin: _tt,
      noi: NoiLuuBoNho(),
      manDau: (c) => TextButton(onPressed: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const ManCaiDat())), child: const Text('mở')),
    ));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('mở'), findsOneWidget);
    await t.tap(find.text('mở'));
    await t.pumpAndSettle();
    expect(find.text('Cài đặt'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('Cài đặt'), findsNothing);
  }, variant: windows);

  testWidgets('tạm dừng: Enter và Esc đều là Tiếp tục', (t) async {
    for (final phim in [LogicalKeyboardKey.enter, LogicalKeyboardKey.escape]) {
      await dung(t, moTamDung);
      expect(find.text('Tạm dừng'), findsOneWidget);
      await t.sendKeyEvent(phim);
      await t.pumpAndSettle();
      expect(kq, LuaChonTamDung.tiepTuc, reason: phim.debugName);
    }
  }, variant: windows);

  testWidgets('kết quả: gõ dở dấu cách, Enter không bấm nhầm; F5 chơi lại, Esc về màn chính', (t) async {
    await dung(t, ketQua);
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('Hết ván'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.f5);
    await t.pumpAndSettle();
    expect(kq, LuaChonKetQua.choiLai);
    await dung(t, ketQua);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(kq, LuaChonKetQua.veManChinh);
  }, variant: windows);
}
