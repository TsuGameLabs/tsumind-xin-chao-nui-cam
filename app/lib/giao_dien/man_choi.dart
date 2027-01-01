import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

import '../loi/van_ghep.dart';
import 'canh_nui.dart';
import 'ket_qua.dart';
import 'o_bieu_tuong.dart';
import 'tuy_chon.dart';

class ManChoi extends StatefulWidget {
  const ManChoi({super.key, this.hatGiong});

  /// Cho test: cố định hàng đợi ô.
  final int? hatGiong;

  @override
  State<ManChoi> createState() => _ManChoiState();
}

class _ManChoiState extends State<ManChoi> {
  late VanGhep _van;
  bool _daKhoiTao = false;
  bool _dangDien = false;
  bool _dangMoHop = false;

  /// Lượt ghi kỷ lục của ván này; `null` là chưa ghi.
  Future<bool>? _luotGhi;

  /// Bàn đang hiển thị (có thể đi trước/sau `_van.ban` trong lúc diễn hoạt ảnh).
  Ban _banHien = List<O?>.filled(kichThuoc * kichThuoc, null);

  /// Ô đang bị hút về đích: id -> (cấp, chỉ số đích).
  Map<int, (int, int)> _hut = const {};
  int? _cotRung;

  /// Cột chạm trong lúc hoạt ảnh đang chạy: thả tiếp ngay khi xong, người chơi nhanh không mất nhịp.
  int? _cotCho;
  ({String chu, int ma})? _bang;
  int _maBang = 0;

  /// Chùm hạt sáng của vòng ghép gần nhất: (chỉ số ô đích, cấp vừa tạo).
  ({int ma, List<(int, int)> o})? _hat;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_daKhoiTao) return;
    _daKhoiTao = true;
    _batDau(tiep: widget.hatGiong == null);
    if (!DichVuGame.cua(context).caiDat.daXemHuongDan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) moHuongDan(context);
      });
    }
  }

  void _batDau({bool tiep = false}) {
    final tc = TuyChon.cua(DichVuGame.cua(context).noi);
    if (!tiep) tc.xoaVan();
    _van = (tiep ? tc.vanDo() : null) ?? VanGhep(hatGiong: widget.hatGiong);
    _banHien = List.of(_van.ban);
    _luotGhi = null;
    _hut = const {};
    _dangDien = false;
    _cotCho = null;
    _bang = null;
    _hat = null;
  }

  Duration _tl(int ms) =>
      DichVuGame.cua(context).caiDat.thoiLuong(Duration(milliseconds: ms), heThongGiam: MediaQuery.of(context).disableAnimations);

  void _baoBang(String chu) {
    _maBang++;
    _bang = (chu: chu, ma: _maBang);
  }

  Future<void> _tha(int cot) async {
    if (_dangMoHop || _van.het) return;
    if (_dangDien) {
      _cotCho = cot;
      return;
    }
    final dv = DichVuGame.cua(context);
    final kq = _van.tha(cot);
    if (kq == null) {
      dv.phanHoi.sai();
      setState(() => _cotRung = cot);
      Timer(_tl(320), () {
        if (mounted) setState(() => _cotRung = null);
      });
      return;
    }
    dv.phanHoi.cham();
    _dangDien = true;
    final tc = TuyChon.cua(dv.noi)..luuVan(_van);
    for (var i = 0; i < kq.khung.length; i++) {
      final k = kq.khung[i];
      final truoc = _banHien;
      setState(() {
        _hut = {
          for (final MapEntry(key: id, value: dich) in k.hut.entries)
            id: (truoc.firstWhere((o) => o?.id == id)!.cap, dich),
        };
        _banHien = k.ban;
        if (k.diemCong > 0) {
          _hat = (ma: _maBang + 1, o: [for (final d in k.hut.values.toSet()) (d, k.ban[d]!.cap)]);
          final capMoi = k.ban.whereType<O>().fold(0, (m, o) => o.cap > m ? o.cap : m);
          if (tc.kham(capMoi)) {
            _baoBang('Khám phá mới: ${tenCap[capMoi - 1]}');
          } else if (k.diLac) {
            _baoBang('Tượng Di Lặc thứ ${_van.soDiLac}! +${k.diemCong}');
          } else {
            _baoBang('+${k.diemCong}');
          }
        }
      });
      if (k.diemCong > 0) k.diLac ? dv.phanHoi.thang() : dv.phanHoi.dung((i + 1) ~/ 2);
      await Future<void>.delayed(_tl(i == 0 ? 200 : (k.hut.isEmpty ? 130 : 220)));
      if (!mounted) return;
    }
    setState(() {
      _hut = const {};
      _banHien = List.of(_van.ban);
      _dangDien = false;
    });
    if (_van.het) {
      unawaited(_ketThuc());
    } else if (_cotCho case final c?) {
      _cotCho = null;
      unawaited(_tha(c));
    }
  }

  void _luuVan() => TuyChon.cua(DichVuGame.cua(context).noi).luuVan(_van);

  void _doiGiu() {
    if (_dangDien || _van.het) return;
    DichVuGame.cua(context).phanHoi.cham();
    setState(_van.doiGiu);
    _luuVan();
  }

  void _hoanTac() {
    if (_dangDien || !_van.hoanTac()) return;
    DichVuGame.cua(context).phanHoi.cham();
    setState(() => _banHien = List.of(_van.ban));
    _luuVan();
  }

  KetQuaLuot get _ketQua => KetQuaLuot(diem: _van.diem, sao: _van.sao, giay: 0, luot: _van.capCaoNhat, ngay: DateTime.now());

  /// Ghi kỷ lục của ván vừa xong, mỗi ván đúng một lần.
  Future<bool> _ghiKyLuc() => _luotGhi ??= DichVuGame.cua(context).kyLuc.ghi(0, _ketQua);

  /// Màn khoá cập nhật sắp hiện: ván xong thì ghi kỷ lục, ván dở đã tự lưu sau mỗi nước.
  Future<void> _ghiTruocKhoa() async {
    if (_van.het) await _ghiKyLuc();
  }

  Future<void> _ketThuc() async {
    _dangMoHop = true;
    await Future<void>.delayed(_tl(500));
    if (!mounted) return;
    final kq = _ketQua;
    final moi = await _ghiKyLuc();
    if (!mounted) return;
    final chon = await moKetQuaNui(context, diem: _van.diem, capCaoNhat: _van.capCaoNhat, soDiLac: _van.soDiLac, sao: kq.sao, kyLucMoi: moi);
    _dangMoHop = false;
    if (!mounted) return;
    switch (chon) {
      case LuaChonKetQua.choiLai:
      case LuaChonKetQua.capTiep:
        setState(_batDau);
      case LuaChonKetQua.veManChinh:
        Navigator.of(context).pop();
    }
  }

  Future<void> _moTamDung() async {
    if (_dangMoHop || _van.het) return;
    _dangMoHop = true;
    final chon = await moTamDung(context, ghiChu: 'Ván này được tự lưu. Về màn chính hoặc đóng app, lần sau mở lại chơi tiếp.');
    _dangMoHop = false;
    if (!mounted) return;
    switch (chon) {
      case LuaChonTamDung.tiepTuc:
        break;
      case LuaChonTamDung.choiLai:
        setState(_batDau);
      case LuaChonTamDung.veManChinh:
        Navigator.of(context).pop();
    }
  }

  bool get _daChoi => _van.diem > 0 || _van.ban.any((o) => o != null);

  @override
  Widget build(BuildContext context) {
    final mau = MauNui.cua(context);
    return GiuVan(
      ban: _van.het || _dangDien,
      ghi: _ghiTruocKhoa,
      child: PopScope(
        canPop: !_daChoi || _van.het,
        onPopInvokedWithResult: (daPop, _) {
          if (!daPop) unawaited(_moTamDung());
        },
        child: NenNui(
          chanTroi: 0.7,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: LayoutBuilder(builder: (context, k) {
                if (k.maxWidth > k.maxHeight) {
                  return Row(children: [
                    Expanded(
                      flex: 2,
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [_thanhTren(mau), _chuoi(mau), _nutHoanTac(mau)]),
                        ),
                      ),
                    ),
                    Expanded(flex: 3, child: Padding(padding: const EdgeInsets.all(8), child: _khuChoi(mau))),
                  ]);
                }
                return Column(children: [
                  _thanhTren(mau),
                  _chuoi(mau),
                  Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(6, 6, 6, 4), child: _khuChoi(mau))),
                  _nutHoanTac(mau),
                ]);
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _thanhTren(MauNui mau) {
    final tt = Theme.of(context).textTheme;
    final tot = DichVuGame.cua(context).kyLuc.tot(0)?.diem ?? 0;
    final nut = IconButton.styleFrom(backgroundColor: mau.the, foregroundColor: mau.chu, disabledBackgroundColor: mau.the, minimumSize: const Size.square(48));
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        children: [
          IconButton(tooltip: 'Về màn chính', style: nut, onPressed: () => unawaited(Navigator.of(context).maybePop()), icon: const Icon(Icons.arrow_back_rounded)),
          Expanded(
            child: Semantics(
              label: 'Điểm ${_van.diem}. Kỷ lục ${max(tot, _van.diem)}',
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${_van.diem}', style: tt.displaySmall?.copyWith(color: mau.chu, fontWeight: FontWeight.w900, height: 1, fontFeatures: const [FontFeature.tabularFigures()])),
                    Text(tot > _van.diem ? 'Kỷ lục $tot' : (tot > 0 && _van.diem > tot ? 'Kỷ lục mới' : 'Điểm'), style: tt.labelLarge?.copyWith(color: mau.chu, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
          IconButton(tooltip: 'Tạm dừng', style: nut, onPressed: _daChoi && !_van.het ? _moTamDung : null, icon: const Icon(Icons.pause_rounded)),
        ],
      ),
    );
  }

  /// Chuỗi bảy biểu tượng: cho biết hai ô này ghép ra ô nào và ván này đã lên tới đâu.
  Widget _chuoi(MauNui mau) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Semantics(
          label: 'Cao nhất ván này: ${tenCap[_van.capCaoNhat - 1]}, cấp ${_van.capCaoNhat} trên $capToiDa. Tượng Di Lặc: ${_van.soDiLac}',
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: DecoratedBox(
              decoration: BoxDecoration(color: mau.the, borderRadius: BorderRadius.circular(26), border: Border.all(color: mau.vienThe)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    for (var c = 1; c <= capToiDa; c++) ...[
                      if (c > 1) Icon(Icons.chevron_right_rounded, size: 14, color: mau.bong),
                      Expanded(child: SizedBox(height: 36, child: Center(child: OBieuTuong(cap: c, khoa: c > _van.capCaoNhat, huyHieu: false)))),
                    ],
                    SizedBox(
                      width: 34,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('×${_van.soDiLac}', style: TextStyle(color: mau.chu, fontWeight: FontWeight.w800, fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _nutHoanTac(MauNui mau) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: FilledButton.icon(
          onPressed: _van.coTheHoanTac && !_dangDien ? _hoanTac : null,
          icon: const Icon(Icons.undo_rounded),
          label: Text('Hoàn tác (${_van.hoanTacCon})'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(200, 52),
            backgroundColor: mau.the,
            foregroundColor: mau.chu,
            disabledBackgroundColor: mau.the.withValues(alpha: 0.75),
            disabledForegroundColor: mau.bong,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: BorderSide(color: mau.vienThe)),
          ),
        ),
      );

  /// Mái chùa (ô tiếp theo, ô giữ) liền trên bàn, lớn hết chỗ có được.
  Widget _khuChoi(MauNui mau) => LayoutBuilder(builder: (context, k) {
        final cao = k.maxHeight, rong = k.maxWidth;
        final mai = (cao * 0.2).clamp(92.0, 124.0);
        final canh = max(120.0, min(rong - 12, cao - mai));
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: canh + 12, height: mai, child: CustomPaint(painter: const MaiChua(), child: _trenMai(canh))),
              _veBan(canh, mau, Theme.of(context).textTheme),
            ],
          ),
        );
      });

  Widget _trenMai(double canh) {
    Widget nhan(String s) => FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(s, maxLines: 1, style: const TextStyle(color: MauNui.kem, fontSize: 13, fontWeight: FontWeight.w700)),
        );
    Widget cot(String s, Widget o) => Expanded(
          child: Column(
            children: [
              SizedBox(height: 20, child: nhan(s)),
              Expanded(child: Center(child: o)),
            ],
          ),
        );
    return Padding(
      padding: EdgeInsets.fromLTRB(canh * 0.12, 13, canh * 0.12, 10),
      child: Row(
        children: [
          cot(
            'Sau đó',
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final c in _van.hangDoi.skip(1)) Flexible(child: Padding(padding: const EdgeInsets.all(2), child: SizedBox.square(dimension: 36, child: OBieuTuong(cap: c, huyHieu: false)))),
              ],
            ),
          ),
          cot(
            'Tiếp theo',
            AnimatedSwitcher(
              duration: _tl(180),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: SizedBox.square(
                key: ValueKey('ke-${_van.ke}-${_van.diem}-${_van.ban.where((o) => o != null).length}'),
                dimension: 72,
                child: OBieuTuong(cap: _van.ke),
              ),
            ),
          ),
          cot(
            'Giữ',
            Semantics(
              button: true,
              label: _van.giu == null ? 'Ô giữ trống. Chạm để cất ô tiếp theo' : 'Ô giữ: ${tenCap[_van.giu! - 1]}. Chạm để đổi với ô tiếp theo',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _dangDien || _van.het ? null : _doiGiu,
                child: Container(
                  width: 58,
                  height: 58,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: MauNui.ngoiDam, border: Border.all(color: MauNui.vang, width: 2)),
                  child: _van.giu == null
                      ? const Icon(Icons.swap_horiz_rounded, color: MauNui.kem)
                      : ExcludeSemantics(child: OBieuTuong(cap: _van.giu!, huyHieu: false)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _veBan(double canh, MauNui mau, TextTheme tt) {
    const khe = 4.0;
    final loi = Theme.of(context).colorScheme.error;
    final s = (canh - khe * (kichThuoc + 1)) / kichThuoc;
    Offset viTri(int i) => Offset(khe + (i % kichThuoc) * (s + khe), khe + (i ~/ kichThuoc) * (s + khe));
    final truot = _tl(200);
    return SizedBox.square(
        dimension: canh,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: mau.banNen,
                  border: Border.all(color: MauNui.ngoiDam, width: 3),
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
                ),
              ),
            ),
            // Cột: chạm bất kỳ đâu trong cột để thả.
            for (var c = 0; c < kichThuoc; c++)
              Positioned(
                left: khe / 2 + c * (s + khe),
                top: 0,
                width: s + khe,
                height: canh,
                child: Semantics(
                  button: true,
                  label: 'Cột ${c + 1}${_van.cotDay(c) ? ', đầy' : ''}. Thả ${tenCap[_van.ke - 1]}',
                  child: GestureDetector(
                    key: ValueKey('cot-$c'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => unawaited(_tha(c)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(3, 6, 3, 6),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: _cotRung == c ? 1 : 0),
                        duration: _tl(320),
                        builder: (context, t, _) => DecoratedBox(
                          decoration: BoxDecoration(color: Color.lerp(mau.cot, loi, t * 0.5), borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            for (final MapEntry(key: id, value: (cap, dich)) in _hut.entries)
              AnimatedPositioned(
                key: ValueKey('o-$id'),
                duration: _tl(200),
                curve: Curves.easeIn,
                left: viTri(dich).dx,
                top: viTri(dich).dy,
                width: s,
                height: s,
                child: IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1, end: 0),
                    duration: _tl(200),
                    builder: (context, t, child) => Opacity(opacity: t, child: Transform.scale(scale: 0.6 + 0.4 * t, child: child)),
                    child: OBieuTuong(cap: cap, huyHieu: false),
                  ),
                ),
              ),
            for (var i = 0; i < _banHien.length; i++)
              if (_banHien[i] case final o?)
                AnimatedPositioned(
                  key: ValueKey('o-${o.id}'),
                  duration: truot,
                  curve: Curves.easeOutCubic,
                  left: viTri(i).dx,
                  top: viTri(i).dy,
                  width: s,
                  height: s,
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      // Ô mới: rơi từ trên mép bàn xuống chỗ đáp.
                      tween: Tween(begin: 1, end: 0),
                      duration: _tl(230),
                      curve: Curves.easeInQuad,
                      builder: (context, t, child) => Transform.translate(offset: Offset(0, -t * (viTri(i).dy + s)), child: child),
                      child: NayKhiLenCap(cap: o.cap, thoiLuong: _tl(320), child: OBieuTuong(cap: o.cap)),
                    ),
                  ),
                ),
            if (_hat case final h?)
              for (final (o, cap) in h.o)
                Positioned(
                  left: viTri(o).dx - s * 0.5,
                  top: viTri(o).dy - s * 0.5,
                  width: s * 2,
                  height: s * 2,
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('hat-${h.ma}-$o'),
                      tween: Tween(begin: 0, end: 1),
                      duration: _tl(650),
                      builder: (_, t, _) => CustomPaint(painter: _HatSang(t, MauNui.dia[cap - 1])),
                    ),
                  ),
                ),
            if (_bang case final b?)
              Positioned(
                left: 0,
                right: 0,
                top: canh * 0.38,
                child: IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('bang-${b.ma}'),
                    tween: Tween(begin: 0, end: 1),
                    duration: _tl(1100),
                    builder: (context, t, child) => Opacity(
                      opacity: t < 0.15 ? t / 0.15 : (t > 0.75 ? ((1 - t) / 0.25).clamp(0, 1) : 1),
                      child: Transform.translate(offset: Offset(0, -20 * t), child: child),
                    ),
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: MauNui.ngoi, borderRadius: BorderRadius.circular(24), border: Border.all(color: MauNui.vang, width: 2)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text(b.chu, textAlign: TextAlign.center, style: tt.titleMedium?.copyWith(color: MauNui.kem, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
  }
}

/// Vòng sáng và hạt bung ra khi ghép; t = 1 thì không vẽ gì.
class _HatSang extends CustomPainter {
  _HatSang(this.t, this.mau);
  final double t;
  final Color mau;

  @override
  void paint(Canvas canvas, Size s) {
    if (t >= 1) return;
    final tam = s.center(Offset.zero), r = s.width / 2, mo = 1 - t;
    canvas.drawCircle(
      tam,
      r * (0.45 + 0.4 * t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * mo
        ..color = MauNui.vang.withValues(alpha: mo),
    );
    for (var i = 0; i < 10; i++) {
      final g = i * pi / 5 + 0.3, d = r * (0.4 + 0.6 * Curves.easeOut.transform(t));
      canvas.drawCircle(tam + Offset(cos(g), sin(g)) * d, r * (i.isEven ? 0.09 : 0.06) * mo, Paint()..color = (i.isEven ? MauNui.vang : mau).withValues(alpha: mo));
    }
  }

  @override
  bool shouldRepaint(_HatSang cu) => cu.t != t || cu.mau != mau;
}
