import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

double tuongPhan(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
}

void main() {
  // Màu nhấn thật của 5 game nằm trong dải này: đậm, vừa, và mặc định TsuMIND.
  for (final m in const [Color(0xFF0B6E6E), Color(0xFF7A1F3D), Color(0xFF046CB6), null]) {
    test('nền Tối: màu nhấn $m đạt 4,5:1 trên nền và với chữ nút', () {
      final s = taoChuDe(doSang: Brightness.dark, mauNhan: m).colorScheme;
      expect(tuongPhan(s.primary, TokenTsuMind.nenToi), greaterThanOrEqualTo(4.5));
      expect(tuongPhan(s.primary, s.onPrimary), greaterThanOrEqualTo(4.5));
    });
  }

  test('AppBar: biểu tượng thanh trạng thái đậm trên nền Sáng, sáng trên nền Tối', () {
    expect(taoChuDe(doSang: Brightness.light).appBarTheme.systemOverlayStyle!.statusBarIconBrightness, Brightness.dark);
    expect(taoChuDe(doSang: Brightness.dark).appBarTheme.systemOverlayStyle!.statusBarIconBrightness, Brightness.light);
  });

  const tt = ThongTinGame(id: 'thu', ten: 'Thử', moTa: '', phienBan: '1', logo: '', cachChoi: [
    ('Tiêu đề bước dài để xuống dòng', 'Nội dung hướng dẫn dài vài câu để đo khi người chơi đặt cỡ chữ hệ thống lớn nhất trên máy.', Icons.touch_app),
  ]);
  for (final (ten, mo) in <(String, Future<Object?> Function(BuildContext))>[
    ('hướng dẫn', moHuongDan),
    ('tạm dừng', moTamDung),
    ('kết quả', (c) => moKetQua(c, tieuDe: 'Hết ván', sao: 2, kyLucMoi: true, soLieu: const [('Biểu tượng cao nhất', 'Tượng Di Lặc')])),
  ]) {
    testWidgets('$ten: màn 4,7 inch, cỡ chữ 2,0 không tràn', (t) async {
      t.view.physicalSize = const Size(750, 1334);
      t.view.devicePixelRatio = 2;
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      await t.pumpWidget(UngDungGame(thongTin: tt, noi: NoiLuuBoNho(), manDau: (c) => TextButton(onPressed: () => mo(c), child: const Text('mở'))));
      await t.tap(find.text('mở'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('hướng dẫn: trình đọc màn hình đọc lớp nền bằng tiếng Việt', (t) async {
    final ngu = t.ensureSemantics();
    await t.pumpWidget(UngDungGame(thongTin: tt, noi: NoiLuuBoNho(), manDau: (c) => TextButton(onPressed: () => moHuongDan(c), child: const Text('mở'))));
    await t.tap(find.text('mở'));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Đóng hướng dẫn'), findsOneWidget);
    expect(find.bySemanticsLabel('Scrim'), findsNothing);
    ngu.dispose();
  });
}
