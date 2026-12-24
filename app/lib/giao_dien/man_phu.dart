import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

import '../loi/van_ghep.dart';
import 'man_choi.dart';
import 'o_bieu_tuong.dart';
import 'tuy_chon.dart';

class ManChinh extends StatefulWidget {
  const ManChinh({super.key});

  @override
  State<ManChinh> createState() => _ManChinhState();
}

class _ManChinhState extends State<ManChinh> {
  Future<void> _mo(Widget man) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => man));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final dv = DichVuGame.cua(context);
    final tot = dv.kyLuc.tot(0);
    final daKham = TuyChon.cua(dv.noi).capDaKham;
    return ManMoDau(
      nutChinh: 'Chơi ngay',
      khiChoi: () => _mo(const ManChoi()),
      dongTrangThai: tot == null ? null : 'Kỷ lục: ${tot.diem} điểm · đã khám phá $daKham/$capToiDa biểu tượng',
      nutPhu: [
        ('Bộ sưu tập', Icons.collections_rounded, () => _mo(const ManBoSuuTap())),
        ('Kỷ lục', Icons.emoji_events_outlined, () => _mo(const ManKyLuc())),
      ],
    );
  }
}

class ManBoSuuTap extends StatelessWidget {
  const ManBoSuuTap({super.key});

  @override
  Widget build(BuildContext context) {
    final daKham = TuyChon.cua(DichVuGame.cua(context).noi).capDaKham;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('Bộ sưu tập · $daKham/$capToiDa')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisSpacing: 16, crossAxisSpacing: 16, childAspectRatio: 0.82),
        itemCount: capToiDa,
        itemBuilder: (context, i) {
          final cap = i + 1;
          final mo = cap <= daKham;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Expanded(child: OBieuTuong(cap: cap, khoa: !mo)),
                  const SizedBox(height: 8),
                  Text(mo ? tenCap[i] : '???', style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800), textAlign: TextAlign.center),
                  Text(mo ? 'Cấp $cap' : 'Ghép hai ô cấp $i để mở', style: tt.bodySmall, textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ManKyLuc extends StatefulWidget {
  const ManKyLuc({super.key});

  @override
  State<ManKyLuc> createState() => _ManKyLucState();
}

class _ManKyLucState extends State<ManKyLuc> {
  @override
  Widget build(BuildContext context) {
    final kl = DichVuGame.cua(context).kyLuc;
    final top = kl.top(0);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kỷ lục'),
        actions: [
          IconButton(
            tooltip: 'Cài đặt',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ManCaiDat(khiXoaTienDo: kl.xoaHet)));
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      body: top.isEmpty
          ? Center(child: Text('Chưa có ván nào', style: tt.bodyLarge))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Sao theo số Tượng Di Lặc tạo được: 1 · 4 · 7', style: tt.bodySmall),
                const SizedBox(height: 8),
                for (final (k, r) in top.indexed)
                  Card(
                    child: ListTile(
                      leading: SizedBox.square(dimension: 44, child: OBieuTuong(cap: r.luot.clamp(1, capToiDa), huyHieu: false)),
                      title: Text('${k + 1}. ${r.diem} điểm', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${tenCap[r.luot.clamp(1, capToiDa) - 1]} · '
                        '${r.ngay.day.toString().padLeft(2, '0')}/${r.ngay.month.toString().padLeft(2, '0')}/${r.ngay.year}',
                      ),
                      trailing: HangSao(sao: r.sao, co: 18),
                    ),
                  ),
              ],
            ),
    );
  }
}
