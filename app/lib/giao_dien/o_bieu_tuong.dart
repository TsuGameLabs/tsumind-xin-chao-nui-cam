import 'package:material_ui/material_ui.dart';

import '../loi/van_ghep.dart';
import 'canh_nui.dart';

/// Ô biểu tượng cấp `cap` (1-7): đĩa màu theo cấp + hình nét không chữ, huy hiệu số cấp cho trẻ nhỏ chưa đọc chữ.
class OBieuTuong extends StatelessWidget {
  const OBieuTuong._(this.cap, this.khoa, this.huyHieu);

  /// Cùng tham số thì trả về cùng một widget: màn chơi dựng lại sau mỗi nước đi, Flutter bỏ qua mọi ô không đổi
  /// (dựng lại hết khoảng 30 ô tốn hơn 30 ms trên máy tầm trung, rớt khung đúng lúc ô bắt đầu rơi).
  factory OBieuTuong({required int cap, bool khoa = false, bool huyHieu = true}) => _bo[(cap, khoa, huyHieu)] ??= OBieuTuong._(cap, khoa, huyHieu);

  static final _bo = <(int, bool, bool), OBieuTuong>{};

  final int cap;

  /// Chưa khám phá: chỉ hiện bóng hình.
  final bool khoa;
  final bool huyHieu;

  @override
  Widget build(BuildContext context) {
    final mau = MauNui.cua(context);
    return LayoutBuilder(builder: (context, k) {
      final co = k.biggest.shortestSide;
      final dpr = MediaQuery.devicePixelRatioOf(context);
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
                    color: khoa ? mau.oKhoa : null,
                    gradient: khoa
                        ? null
                        : RadialGradient(
                            center: const Alignment(-0.35, -0.5),
                            radius: 0.95,
                            colors: [Color.lerp(MauNui.dia[cap - 1], Colors.white, 0.65)!, MauNui.dia[cap - 1], Color.lerp(MauNui.dia[cap - 1], const Color(0xFF5A3A1A), 0.2)!],
                            stops: const [0, 0.55, 1],
                          ),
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

/// Ô mới rơi xong ([roi]) thì bẹp xuống rồi nảy; `cap` đổi (ô vừa được ghép lên cấp) thì phồng lên.
class NayKhiLenCap extends StatefulWidget {
  const NayKhiLenCap({super.key, required this.cap, required this.roi, required this.thoiLuong, required this.child});
  final int cap;

  /// Thời gian rơi trước khi chạm đáy.
  final Duration roi;
  final Duration thoiLuong;
  final Widget child;

  @override
  State<NayKhiLenCap> createState() => _NayKhiLenCapState();
}

class _NayKhiLenCapState extends State<NayKhiLenCap> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, value: 1);

  /// Độ phồng đều hai chiều khi lên cấp.
  static final _phong = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.7, end: 1.22).chain(CurveTween(curve: Curves.easeOut)), weight: 45),
    TweenSequenceItem(tween: Tween(begin: 1.22, end: 0.94), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.94, end: 1.0), weight: 25),
  ]);

  /// Độ bẹp khi chạm đáy: dương là thấp và bè ra, âm là vươn lên.
  static final _bep = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.2).chain(CurveTween(curve: Curves.easeOut)), weight: 25),
    TweenSequenceItem(tween: Tween(begin: 0.2, end: -0.07).chain(CurveTween(curve: Curves.easeInOut)), weight: 40),
    TweenSequenceItem(tween: Tween(begin: -0.07, end: 0.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 35),
  ]);

  var _dangRoi = false;

  @override
  void initState() {
    super.initState();
    if (widget.thoiLuong == Duration.zero) return;
    _dangRoi = true;
    _c
      ..duration = widget.roi + widget.thoiLuong
      ..forward(from: 0);
  }

  @override
  void didUpdateWidget(NayKhiLenCap cu) {
    super.didUpdateWidget(cu);
    if (cu.cap == widget.cap || widget.thoiLuong == Duration.zero) return;
    _dangRoi = false;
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
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (_, child) {
          var ngang = 1.0, doc = 1.0;
          if (_dangRoi) {
            final cham = widget.roi.inMicroseconds / (widget.roi + widget.thoiLuong).inMicroseconds;
            final b = _bep.transform(((_c.value - cham) / (1 - cham)).clamp(0.0, 1.0));
            ngang = 1 + b * 0.6;
            doc = 1 - b;
          } else {
            ngang = doc = _phong.transform(_c.value);
          }
          return Transform.scale(scaleX: ngang, scaleY: doc, alignment: _dangRoi ? Alignment.bottomCenter : Alignment.center, child: child);
        },
      );
}
