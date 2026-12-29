import 'package:material_ui/material_ui.dart';

import '../loi/van_ghep.dart';
import 'canh_nui.dart';

/// Ô biểu tượng cấp `cap` (1-7): đĩa màu theo cấp + hình nét không chữ, huy hiệu số cấp cho trẻ nhỏ chưa đọc chữ.
class OBieuTuong extends StatelessWidget {
  const OBieuTuong({super.key, required this.cap, this.khoa = false, this.huyHieu = true});

  final int cap;

  /// Chưa khám phá: chỉ hiện bóng hình.
  final bool khoa;
  final bool huyHieu;

  @override
  Widget build(BuildContext context) {
    final mau = MauNui.cua(context);
    return LayoutBuilder(builder: (context, k) {
      final co = k.biggest.shortestSide;
      final dpr = MediaQuery.of(context).devicePixelRatio;
      return Semantics(
        label: khoa ? 'Biểu tượng cấp $cap, chưa khám phá' : '${tenCap[cap - 1]}, cấp $cap',
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox.square(
          dimension: co,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: khoa ? mau.oKhoa : MauNui.dia[cap - 1],
                    border: Border.all(color: khoa ? mau.vienThe : Colors.white, width: (co * 0.035).clamp(1, 4)),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: co * 0.05, offset: Offset(0, co * 0.035))],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(co * 0.13),
                    child: Image.asset(
                      'assets/o-ghep/${khoa ? 'bong' : 'o'}-$cap.webp',
                      cacheWidth: (co * 0.74 * dpr).ceil().clamp(32, 256),
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
              if (huyHieu && !khoa && co >= 36)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: co * 0.3,
                    height: co * 0.3,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: const Color(0xFF0B6E6E), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                    child: ExcludeSemantics(
                      child: Text(
                        '$cap',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: co * 0.18, height: 1),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        ),
      );
    });
  }
}

/// Nảy lên khi `cap` đổi (ô vừa được ghép lên cấp).
class NayKhiLenCap extends StatefulWidget {
  const NayKhiLenCap({super.key, required this.cap, required this.thoiLuong, required this.child});
  final int cap;
  final Duration thoiLuong;
  final Widget child;

  @override
  State<NayKhiLenCap> createState() => _NayKhiLenCapState();
}

class _NayKhiLenCapState extends State<NayKhiLenCap> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, value: 1);
  late final _co = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.7, end: 1.22).chain(CurveTween(curve: Curves.easeOut)), weight: 45),
    TweenSequenceItem(tween: Tween(begin: 1.22, end: 0.94), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.94, end: 1.0), weight: 25),
  ]).animate(_c);

  @override
  void didUpdateWidget(NayKhiLenCap cu) {
    super.didUpdateWidget(cu);
    if (cu.cap == widget.cap || widget.thoiLuong == Duration.zero) return;
    _c
      ..duration = widget.thoiLuong
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(scale: _co, child: widget.child);
}
