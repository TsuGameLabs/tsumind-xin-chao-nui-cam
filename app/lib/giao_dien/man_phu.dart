import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

import '../loi/van_ghep.dart';
import 'canh_nui.dart';
import 'man_choi.dart';
import 'o_bieu_tuong.dart';
import 'tuy_chon.dart';

/// Màn mở đầu: đường mòn lên Núi Cấm qua bảy biểu tượng, chặng chưa khám phá chỉ hiện bóng hình.
class ManChinh extends StatefulWidget {
  const ManChinh({super.key});

  @override
  State<ManChinh> createState() => _ManChinhState();
}

class _ManChinhState extends State<ManChinh> with SingleTickerProviderStateMixin {
  // Mở màn một lần rồi đứng yên: không chạy hoạt ảnh vô hạn để đỡ hao pin.
  late final _moMan = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  bool _daChay = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_daChay) return;
    _daChay = true;
    final giam = DichVuGame.cua(context).caiDat.giamChuyenDong || MediaQuery.of(context).disableAnimations;
    giam ? _moMan.value = 1 : _moMan.forward();
  }

  @override
  void dispose() {
    _moMan.dispose();
    super.dispose();
  }

  Future<void> _mo(Widget man) async {
    DichVuGame.cua(context).phanHoi.cham();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => man));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final mau = MauNui.cua(context);
    final dem = MediaQuery.paddingOf(context);
    return ThanhHeThong(
      child: Scaffold(
      backgroundColor: mau.ruong.last,
      body: LayoutBuilder(builder: (context, k) {
        final s = k.biggest;
        final ngang = s.width > s.height;
        if (ngang) {
          final nui = Rect.fromLTRB(s.width * 0.07, dem.top + s.height * 0.12, s.width * 0.52, s.height * 0.86);
          return _nen(
            nui,
            s,
            Positioned(
              left: s.width * 0.6,
              right: max(24, dem.right + 16),
              top: dem.top,
              bottom: dem.bottom,
              child: Center(
                child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [_tieuDe(mau), const SizedBox(height: 24), _bangNut(mau)]),
                ),
              ),
            ),
          );
        }
        return _DocCoGian(
          dem: dem,
          tieuDe: _tieuDe(mau),
          bangNut: _bangNut(mau),
          nen: (nui, khung) => _nen(nui, khung, null),
          khung: s,
        );
      }),
      ),
    );
  }

  Widget _nen(Rect nui, Size s, Widget? tren) {
    final mau = MauNui.cua(context);
    final daKham = TuyChon.cua(DichVuGame.cua(context).noi).capDaKham;
    final co = min(nui.width * 0.175, nui.height * 0.155).clamp(36.0, 104.0);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _moMan,
            builder: (_, _) => CustomPaint(painter: CanhNui(mau: mau, chanTroi: (nui.bottom / s.height).clamp(0.2, 0.95), nui: nui, t: Curves.easeOutCubic.transform(_moMan.value))),
          ),
        ),
        Positioned.fromRect(
          rect: nui.inflate(co / 2),
          child: Semantics(
            button: true,
            label: 'Đường lên núi: đã khám phá $daKham trên $capToiDa biểu tượng. Mở bộ sưu tập',
            excludeSemantics: true,
            onTap: () => _mo(const ManBoSuuTap()),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _mo(const ManBoSuuTap()),
              child: Stack(
                children: [
                  for (var i = 0; i < capToiDa; i++)
                    Positioned(
                      left: duongLenNui[i].dx * nui.width,
                      top: duongLenNui[i].dy * nui.height,
                      width: co,
                      height: co,
                      child: ScaleTransition(
                        scale: CurvedAnimation(parent: _moMan, curve: Interval(0.1 + i * 0.1, 0.4 + i * 0.1, curve: Curves.easeOutBack)),
                        child: OBieuTuong(cap: i + 1, khoa: i + 1 > daKham, huyHieu: false),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        ?tren,
        Positioned(
          top: MediaQuery.paddingOf(context).top + 4,
          right: MediaQuery.paddingOf(context).right + 8,
          child: Row(children: [
            _NutTron(nhan: 'Cài đặt', bieuTuong: Icons.settings_rounded, khiCham: () => _mo(const ManCaiDat())),
            const SizedBox(width: 8),
            _NutTron(nhan: 'Giới thiệu', bieuTuong: Icons.info_outline_rounded, khiCham: () => _mo(const ManGioiThieu())),
          ]),
        ),
      ],
    );
  }

  Widget _tieuDe(MauNui mau) => Semantics(
        header: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Xin Chào\n', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.1)),
              TextSpan(text: 'Núi Cấm', style: TextStyle(fontSize: 52, fontWeight: FontWeight.w900, height: 1.15, letterSpacing: -1, color: mau.chu)),
            ]),
            textAlign: TextAlign.center,
            textScaler: TextScaler.noScaling, // chữ đã 24-52 px; phóng thêm sẽ đè lên núi
            style: TextStyle(color: mau.chu),
          ),
        ),
      );

  Widget _bangNut(MauNui mau) {
    final tot = DichVuGame.cua(context).kyLuc.tot(0);
    final dangDo = TuyChon.cua(DichVuGame.cua(context).noi).vanDo();
    final tt = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (tot != null) ...[
          DecoratedBox(
            decoration: BoxDecoration(color: mau.the, borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Text('Kỷ lục: ${tot.diem} điểm', style: tt.titleSmall?.copyWith(color: mau.chu, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 10),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: FilledButton.icon(
            onPressed: () => _mo(const ManChoi()),
            style: kieuNutNgoi.copyWith(minimumSize: const WidgetStatePropertyAll(Size.fromHeight(64))),
            icon: const Icon(Icons.play_arrow_rounded, size: 32),
            label: FittedBox(fit: BoxFit.scaleDown, child: Text(dangDo == null ? 'Chơi ngay' : 'Chơi tiếp · ${dangDo.diem} điểm', style: const TextStyle(fontSize: 20))),
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: Row(children: [
            Expanded(child: _NutThe(nhan: 'Bộ sưu tập', bieuTuong: Icons.collections_bookmark_rounded, khiCham: () => _mo(const ManBoSuuTap()))),
            const SizedBox(width: 10),
            Expanded(child: _NutThe(nhan: 'Kỷ lục', bieuTuong: Icons.emoji_events_rounded, khiCham: () => _mo(const ManKyLuc()))),
            const SizedBox(width: 10),
            Expanded(child: _NutThe(nhan: 'Cách chơi', bieuTuong: Icons.help_rounded, khiCham: () => moHuongDan(context))),
          ])),
        ),
      ],
    );
  }
}

/// Bố cục dọc: tiêu đề trên trời, núi lấp phần giữa, bảng nút trên ruộng. Thiếu chỗ (cửa sổ thấp, chữ rất lớn) thì cuộn.
class _DocCoGian extends StatefulWidget {
  const _DocCoGian({required this.dem, required this.tieuDe, required this.bangNut, required this.nen, required this.khung});
  final EdgeInsets dem;
  final Widget tieuDe, bangNut;
  final Widget Function(Rect nui, Size khung) nen;
  final Size khung;

  @override
  State<_DocCoGian> createState() => _DocCoGianState();
}

class _DocCoGianState extends State<_DocCoGian> {
  static const _nuiToiThieu = 200.0;
  final _khoaNut = GlobalKey();
  double? _caoNut;

  void _do() {
    final c = (_khoaNut.currentContext?.findRenderObject() as RenderBox?)?.size.height;
    if (c != null && c != _caoNut && mounted) setState(() => _caoNut = c);
  }

  @override
  Widget build(BuildContext context) {
    // Vùng núi phụ thuộc chiều cao thật của bảng nút (đổi theo cỡ chữ): đo sau khung hình đầu.
    WidgetsBinding.instance.addPostFrameCallback((_) => _do());
    final s = widget.khung, d = widget.dem;
    const caoTieuDe = 100.0;
    // Màn thấp (4,7 inch trở xuống): tên game nằm cùng hàng với hai nút góc, nhường chỗ cho hàng nút dưới.
    final thap = s.height < 720;
    final dinhTieuDe = d.top + (thap ? 4 : 52);
    final tren = dinhTieuDe + caoTieuDe + (thap ? 8 : 24);
    final duoi = (_caoNut ?? 200) + d.bottom + 20;
    final cao = max(s.height, tren + _nuiToiThieu + 56 + duoi);
    final rong = min(s.width * 0.84, (cao - tren - duoi) * 1.25);
    final nui = Rect.fromLTRB((s.width - rong) / 2, tren + 12, (s.width + rong) / 2, cao - duoi - 44);
    return SingleChildScrollView(
      physics: cao > s.height ? null : const NeverScrollableScrollPhysics(),
      child: SizedBox(
        height: cao,
        child: Stack(
          children: [
            Positioned.fill(child: widget.nen(nui, Size(s.width, cao))),
            Positioned(top: dinhTieuDe, left: 24, right: thap ? 128 : 24, height: caoTieuDe, child: IgnorePointer(child: Center(child: widget.tieuDe))),
            Positioned(left: 20, right: 20, bottom: d.bottom + 20, child: Center(child: KeyedSubtree(key: _khoaNut, child: widget.bangNut))),
          ],
        ),
      ),
    );
  }
}

/// Nút chính màu ngói mái chùa.
final kieuNutNgoi = FilledButton.styleFrom(
  backgroundColor: MauNui.ngoi,
  foregroundColor: MauNui.kem,
  elevation: 3,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: MauNui.vang, width: 2)),
);

class _NutTron extends StatelessWidget {
  const _NutTron({required this.nhan, required this.bieuTuong, required this.khiCham});
  final String nhan;
  final IconData bieuTuong;
  final VoidCallback khiCham;

  @override
  Widget build(BuildContext context) {
    final mau = MauNui.cua(context);
    return IconButton(
      tooltip: nhan,
      onPressed: khiCham,
      style: IconButton.styleFrom(backgroundColor: mau.the, foregroundColor: mau.chu, minimumSize: const Size.square(48)),
      icon: Icon(bieuTuong),
    );
  }
}

class _NutThe extends StatelessWidget {
  const _NutThe({required this.nhan, required this.bieuTuong, required this.khiCham});
  final String nhan;
  final IconData bieuTuong;
  final VoidCallback khiCham;

  @override
  Widget build(BuildContext context) {
    final mau = MauNui.cua(context);
    return Material(
      color: mau.the,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: khiCham,
        borderRadius: BorderRadius.circular(16),
        child: Semantics(
          button: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(bieuTuong, color: mau.chu, size: 26),
                const SizedBox(height: 4),
                FittedBox(fit: BoxFit.scaleDown, child: Text(nhan, maxLines: 1, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: mau.chu, fontWeight: FontWeight.w700))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ManBoSuuTap extends StatelessWidget {
  const ManBoSuuTap({super.key});

  void _xem(BuildContext context, int cap) {
    DichVuGame.cua(context).phanHoi.cham();
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(tenCap[cap - 1], textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(dimension: 240, child: ClipOval(child: Image.asset('assets/bieu-tuong/cap-$cap.webp', semanticLabel: 'Tranh ${tenCap[cap - 1]}'))),
            const SizedBox(height: 16),
            Text(cap == 1 ? 'Chặng 1 - chân núi' : 'Chặng $cap - ghép từ hai ô ${tenCap[cap - 2]}', textAlign: TextAlign.center),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Đóng'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final daKham = TuyChon.cua(DichVuGame.cua(context).noi).capDaKham;
    final tt = Theme.of(context).textTheme;
    final mau = MauNui.cua(context);
    final phongChu = MediaQuery.textScalerOf(context).scale(16) / 16;
    return NenNui(
      chanTroi: 0.72,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text('Bộ sưu tập · $daKham/$capToiDa'), foregroundColor: mau.chu),
        body: GridView.builder(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + MediaQuery.paddingOf(context).bottom),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 210 * phongChu.clamp(1, 1.8).toDouble(), mainAxisSpacing: 14, crossAxisSpacing: 14, mainAxisExtent: 150 + 66 * phongChu),
          itemCount: capToiDa,
          itemBuilder: (context, i) {
            final cap = i + 1;
            final mo = cap <= daKham;
            return Material(
              color: mau.the,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: mau.vienThe)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: mo ? () => _xem(context, cap) : null,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Expanded(child: Center(child: OBieuTuong(cap: cap, khoa: !mo))),
                      const SizedBox(height: 8),
                      Column(
                          children: [
                            Text(mo ? tenCap[i] : '???', style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: mau.chu), textAlign: TextAlign.center),
                            Text(mo ? 'Chạm để xem tranh' : 'Ghép hai ô cấp $i để mở', style: tt.bodySmall?.copyWith(color: mau.chu), textAlign: TextAlign.center),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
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
    final mau = MauNui.cua(context);
    return NenNui(
      chanTroi: 0.72,
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Kỷ lục'),
        foregroundColor: mau.chu,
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
          ? Center(child: Text('Chưa có ván nào', style: tt.titleMedium?.copyWith(color: mau.chu)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Sao theo số Tượng Di Lặc tạo được: 1 · 4 · 7', style: tt.bodyMedium?.copyWith(color: mau.chu)),
                const SizedBox(height: 8),
                for (final (k, r) in top.indexed)
                  Card(
                    color: mau.the,
                    margin: const EdgeInsets.only(bottom: 8),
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
      ),
    );
  }
}
