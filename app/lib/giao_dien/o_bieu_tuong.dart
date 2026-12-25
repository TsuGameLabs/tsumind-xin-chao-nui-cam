import 'package:material_ui/material_ui.dart';

import '../loi/van_ghep.dart';

/// Ô biểu tượng tròn: ảnh cấp `cap` (1-7) và huy hiệu số cấp cho trẻ nhỏ chưa đọc chữ.
class OBieuTuong extends StatelessWidget {
  const OBieuTuong({super.key, required this.cap, this.khoa = false, this.huyHieu = true});

  final int cap;

  /// Chưa khám phá: hiện bóng mờ xám.
  final bool khoa;
  final bool huyHieu;

  @override
  Widget build(BuildContext context) {
    final mau = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, k) {
      final co = k.biggest.shortestSide;
      final dpr = MediaQuery.of(context).devicePixelRatio;
      Widget anh = Image.asset(
        'assets/bieu-tuong/cap-$cap.webp',
        width: co,
        height: co,
        cacheWidth: (co * dpr).ceil().clamp(32, 384),
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      );
      if (khoa) {
        anh = Opacity(
          opacity: 0.35,
          child: ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFF8A939B), BlendMode.srcIn), child: anh),
        );
      }
      return Semantics(
        label: khoa ? 'Biểu tượng cấp $cap, chưa khám phá' : '${tenCap[cap - 1]}, cấp $cap',
        child: SizedBox.square(
          dimension: co,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: co * 0.06, offset: Offset(0, co * 0.03))],
                  ),
                  child: ClipOval(child: anh),
                ),
              ),
              if (huyHieu && !khoa && co >= 36)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: co * 0.32,
                    height: co * 0.32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: mau.primary, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                    child: Text(
                      '$cap',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(color: mau.onPrimary, fontWeight: FontWeight.w900, fontSize: co * 0.18, height: 1),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}
