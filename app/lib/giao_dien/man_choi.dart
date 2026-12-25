import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

import '../loi/van_ghep.dart';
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

  /// Bàn đang hiển thị (có thể đi trước/sau `_van.ban` trong lúc diễn hoạt ảnh).
  Ban _banHien = List<O?>.filled(kichThuoc * kichThuoc, null);

  /// Ô đang bị hút về đích: id -> (cấp, chỉ số đích).
  Map<int, (int, int)> _hut = const {};
  int? _cotRung;
  ({String chu, int ma})? _bang;
  int _maBang = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_daKhoiTao) return;
    _daKhoiTao = true;
    _batDau();
    if (!DichVuGame.cua(context).caiDat.daXemHuongDan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) moHuongDan(context);
      });
    }
  }

  void _batDau() {
    _van = VanGhep(hatGiong: widget.hatGiong);
    _banHien = List.of(_van.ban);
    _hut = const {};
    _dangDien = false;
    _bang = null;
  }

  Duration _tl(int ms) =>
      DichVuGame.cua(context).caiDat.thoiLuong(Duration(milliseconds: ms), heThongGiam: MediaQuery.of(context).disableAnimations);

  void _baoBang(String chu) {
    _maBang++;
    _bang = (chu: chu, ma: _maBang);
  }

  Future<void> _tha(int cot) async {
    if (_dangDien || _dangMoHop || _van.het) return;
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
    final tc = TuyChon.cua(dv.noi);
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
      if (k.diemCong > 0) k.diLac ? dv.phanHoi.thang() : dv.phanHoi.dung();
      await Future<void>.delayed(_tl(i == 0 ? 200 : (k.hut.isEmpty ? 130 : 220)));
      if (!mounted) return;
    }
    setState(() {
      _hut = const {};
      _banHien = List.of(_van.ban);
      _dangDien = false;
    });
    if (_van.het) unawaited(_ketThuc());
  }

  void _doiGiu() {
    if (_dangDien || _van.het) return;
    DichVuGame.cua(context).phanHoi.cham();
    setState(_van.doiGiu);
  }

  void _hoanTac() {
    if (_dangDien || !_van.hoanTac()) return;
    DichVuGame.cua(context).phanHoi.cham();
    setState(() => _banHien = List.of(_van.ban));
  }

  Future<void> _ketThuc() async {
    final dv = DichVuGame.cua(context);
    _dangMoHop = true;
    await Future<void>.delayed(_tl(500));
    if (!mounted) return;
    final kq = KetQuaLuot(diem: _van.diem, sao: _van.sao, giay: 0, luot: _van.capCaoNhat, ngay: DateTime.now());
    final moi = await dv.kyLuc.ghi(0, kq);
    if (!mounted) return;
    final chon = await moKetQua(
      context,
      tieuDe: 'Đầy bàn rồi!',
      sao: kq.sao,
      kyLucMoi: moi,
      coCapTiep: false,
      soLieu: [
        ('Điểm', '${_van.diem}'),
        ('Biểu tượng cao nhất', tenCap[_van.capCaoNhat - 1]),
        ('Tượng Di Lặc', '${_van.soDiLac}  (3 sao: ≥ 7)'),
      ],
    );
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
    final chon = await moTamDung(context);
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
    final tt = Theme.of(context).textTheme;
    final mau = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_daChoi || _van.het,
      onPopInvokedWithResult: (daPop, _) {
        if (!daPop) unawaited(_moTamDung());
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Xin Chào Núi Cấm'),
          actions: [
            IconButton(tooltip: 'Tạm dừng', onPressed: _daChoi && !_van.het ? _moTamDung : null, icon: const Icon(Icons.pause_rounded)),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    OSoLieu(nhan: 'Điểm', giaTri: '${_van.diem}', bieuTuong: Icons.emoji_events_outlined),
                    OSoLieu(nhan: 'Cao nhất', giaTri: '${_van.capCaoNhat}/$capToiDa', bieuTuong: Icons.terrain_rounded),
                    OSoLieu(nhan: 'Di Lặc', giaTri: '${_van.soDiLac}', bieuTuong: Icons.self_improvement_rounded),
                  ],
                ),
              ),
              _hangDoi(tt, mau),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: LayoutBuilder(builder: (context, k) => _veBan(k.biggest, mau, tt)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: FilledButton.tonalIcon(
                  onPressed: _van.coTheHoanTac && !_dangDien ? _hoanTac : null,
                  icon: const Icon(Icons.undo_rounded),
                  label: Text('Hoàn tác (${_van.hoanTacCon})'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hangDoi(TextTheme tt, ColorScheme mau) {
    Widget nhan(String s) => Text(s, style: tt.labelMedium?.copyWith(color: mau.onSurfaceVariant));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              nhan('Tiếp theo'),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AnimatedSwitcher(
                    duration: _tl(180),
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: SizedBox.square(key: ValueKey('ke-${_van.ke}-${_van.diem}-${_van.ban.where((o) => o != null).length}'), dimension: 64, child: OBieuTuong(cap: _van.ke)),
                  ),
                  const SizedBox(width: 8),
                  for (final c in _van.hangDoi.skip(1))
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: SizedBox.square(dimension: 36, child: OBieuTuong(cap: c, huyHieu: false)),
                    ),
                ],
              ),
            ],
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              nhan('Giữ - chạm để đổi'),
              const SizedBox(height: 4),
              Semantics(
                button: true,
                label: _van.giu == null ? 'Ô giữ trống. Chạm để cất ô tiếp theo' : 'Ô giữ: ${tenCap[_van.giu! - 1]}. Chạm để đổi với ô tiếp theo',
                child: InkWell(
                  onTap: _dangDien || _van.het ? null : _doiGiu,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: mau.outlineVariant, width: 2),
                    ),
                    child: _van.giu == null
                        ? Icon(Icons.swap_horiz_rounded, color: mau.outline)
                        : ExcludeSemantics(child: OBieuTuong(cap: _van.giu!, huyHieu: false)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _veBan(Size vung, ColorScheme mau, TextTheme tt) {
    const khe = 6.0;
    final canh = vung.shortestSide;
    final s = (canh - khe * (kichThuoc + 1)) / kichThuoc;
    Offset viTri(int i) => Offset(khe + (i % kichThuoc) * (s + khe), khe + (i ~/ kichThuoc) * (s + khe));
    final truot = _tl(200);
    return Center(
      child: SizedBox.square(
        dimension: canh,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFBFE6F5), Color(0xFFD9F0D2)]),
                  borderRadius: BorderRadius.circular(20),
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
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: _cotRung == c ? 1 : 0),
                      duration: _tl(320),
                      builder: (context, t, _) => DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color.lerp(Colors.white.withValues(alpha: 0.18), mau.error.withValues(alpha: 0.25), t),
                          borderRadius: BorderRadius.circular(14),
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
                      child: AnimatedSwitcher(
                        duration: _tl(260),
                        transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: c),
                        child: OBieuTuong(key: ValueKey('cap-${o.cap}'), cap: o.cap),
                      ),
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
                        decoration: BoxDecoration(color: mau.primary, borderRadius: BorderRadius.circular(24)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text(b.chu, style: tt.titleMedium?.copyWith(color: mau.onPrimary, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
