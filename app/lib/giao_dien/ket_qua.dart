import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

import '../loi/van_ghep.dart';
import 'canh_nui.dart';
import 'man_phu.dart' show kieuNutNgoi;
import 'o_bieu_tuong.dart';

/// Hết ván: biểu tượng cao nhất vừa đạt, sao, điểm, việc cần làm để thêm sao.
Future<LuaChonKetQua> moKetQuaNui(
  BuildContext context, {
  required int diem,
  required int capCaoNhat,
  required int soDiLac,
  required int sao,
  required bool kyLucMoi,
}) async {
  final mocKe = soDiLac < 1 ? 1 : (soDiLac < 4 ? 4 : 7);
  final r = await showDialog<LuaChonKetQua>(
    context: context,
    barrierDismissible: false,
    builder: (c) {
      final tt = Theme.of(c).textTheme;
      final mau = MauNui.cua(c);
      return AlertDialog(
        scrollable: true,
        backgroundColor: mau.the.withValues(alpha: 1),
        title: Text('Đầy bàn rồi!', textAlign: TextAlign.center, style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: mau.chu)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(dimension: 112, child: OBieuTuong(cap: capCaoNhat)),
            const SizedBox(height: 8),
            Text('Lên tới ${tenCap[capCaoNhat - 1]}', style: tt.titleMedium?.copyWith(color: mau.chu), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            HangSao(sao: sao, co: 40),
            Text('$diem điểm', style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: mau.chu), textAlign: TextAlign.center),
            if (kyLucMoi) Text('Kỷ lục mới!', style: tt.titleMedium?.copyWith(color: mau.chu, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              soDiLac >= 7 ? 'Đã tạo $soDiLac Tượng Di Lặc, đủ 3 sao.' : 'Tượng Di Lặc: $soDiLac. Tạo $mocKe tượng để được ${sao + 1} sao.',
              style: tt.bodyMedium?.copyWith(color: mau.chu),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.pop(c, LuaChonKetQua.choiLai),
              style: kieuNutNgoi.copyWith(minimumSize: const WidgetStatePropertyAll(Size.fromHeight(56))),
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Chơi lại'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(c, LuaChonKetQua.veManChinh),
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: mau.chu),
              child: const Text('Về màn chính'),
            ),
          ],
        ),
      );
    },
  );
  return r ?? LuaChonKetQua.veManChinh;
}
