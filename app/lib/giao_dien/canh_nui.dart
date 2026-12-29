import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Bảng màu riêng của Xin Chào Núi Cấm: bình minh trên đồng lúa (Sáng), đêm trăng (Tối).
class MauNui {
  const MauNui._({
    required this.troi,
    required this.thienThe,
    required this.may,
    required this.nuiXa,
    required this.nuiGan,
    required this.nuiChinh,
    required this.duong,
    required this.ruong,
    required this.chu,
    required this.the,
    required this.vienThe,
    required this.banNen,
    required this.cot,
    required this.oKhoa,
    required this.bong,
  });

  final List<Color> troi;
  final Color thienThe, may, nuiXa, nuiGan;
  final List<Color> nuiChinh;
  final Color duong;
  final List<Color> ruong;

  /// Chữ đặt trên trời và trên thẻ.
  final Color chu;
  final Color the, vienThe, banNen, cot;

  /// Đĩa và bóng hình của biểu tượng chưa khám phá.
  final Color oKhoa, bong;

  /// Ngói đỏ mái chùa: nút chính và mái khu chơi, giống nhau ở cả hai chế độ. Chữ kem trên ngói 6,2:1.
  static const ngoi = Color(0xFFA93A22);
  static const ngoiDam = Color(0xFF7A2413);
  static const vang = Color(0xFFFFD36B);
  static const kem = Color(0xFFFFF7E6);

  /// Màu đĩa theo cấp 1..7.
  static const dia = [
    Color(0xFFFFEBA6),
    Color(0xFFE0EB9F),
    Color(0xFFC4E8AC),
    Color(0xFFBFE6F5),
    Color(0xFFA9D9F2),
    Color(0xFFFFD0B8),
    Color(0xFFFFE08A),
  ];

  static const _sang = MauNui._(
    troi: [Color(0xFF9FDBEE), Color(0xFFD9F0EC), Color(0xFFFFE9BF)],
    thienThe: Color(0xFFFFC94D),
    may: Color(0xFFFFFFFF),
    nuiXa: Color(0xFFA5CFD0),
    nuiGan: Color(0xFF79B5AE),
    nuiChinh: [Color(0xFF2E8B72), Color(0xFF5FB06A)],
    duong: Color(0xFFFFF1CC),
    ruong: [Color(0xFFF2C24B), Color(0xFFE3A92E), Color(0xFFC98F1E)],
    chu: Color(0xFF083F44),
    the: Color(0xF2FFFBF0),
    vienThe: Color(0xFFE2CF9F),
    banNen: Color(0xF0FFF8E6),
    cot: Color(0xFFF3E5BF),
    oKhoa: Color(0xFFDCE6DF),
    bong: Color(0xFF6F8B86),
  );

  static const _toi = MauNui._(
    troi: [Color(0xFF0A1626), Color(0xFF12303F), Color(0xFF24505A)],
    thienThe: Color(0xFFF6E7B8),
    may: Color(0xFF6D8FA0),
    nuiXa: Color(0xFF1D4350),
    nuiGan: Color(0xFF173844),
    nuiChinh: [Color(0xFF1E5A50), Color(0xFF174438)],
    duong: Color(0xFFD9C48D),
    ruong: [Color(0xFF6B5420), Color(0xFF543F16), Color(0xFF3E2E10)],
    chu: Color(0xFFFFF3D6),
    the: Color(0xF2122A33),
    vienThe: Color(0xFF2F5560),
    banNen: Color(0xF00F242C),
    cot: Color(0xFF17343E),
    oKhoa: Color(0xFF22404A),
    bong: Color(0xFF7FA0A6),
  );

  static MauNui cua(BuildContext context) => Theme.of(context).brightness == Brightness.light ? _sang : _toi;
}

/// Bảy chặng trên đường lên núi, toạ độ 0..1 trong vùng núi chính: chân núi (cấp 1) tới đỉnh (cấp 7).
const duongLenNui = [
  Offset(0.17, 0.90),
  Offset(0.46, 0.84),
  Offset(0.76, 0.74),
  Offset(0.52, 0.59),
  Offset(0.33, 0.43),
  Offset(0.58, 0.29),
  Offset(0.50, 0.08),
];

Offset viTriChang(Rect nui, int i) => Offset(nui.left + duongLenNui[i].dx * nui.width, nui.top + duongLenNui[i].dy * nui.height);

/// Phong cảnh Núi Cấm. [nui] khác null thì vẽ núi chính với đường mòn; [t] 0..1 là độ mở màn (mặt trời lên, mây vào).
class CanhNui extends CustomPainter {
  CanhNui({required this.mau, required this.chanTroi, this.nui, this.t = 1});

  final MauNui mau;

  /// Độ cao chân núi / mép ruộng, theo tỉ lệ chiều cao.
  final double chanTroi;
  final Rect? nui;
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, y0 = h * chanTroi;
    final but = Paint()..isAntiAlias = true;
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: mau.troi, stops: const [0, 0.55, 1])
            .createShader(Rect.fromLTWH(0, 0, w, max(1, y0))),
    );
    // Mặt trời hoặc mặt trăng.
    final r = min(w, h) * 0.085;
    // Màn ngang: đứng giữa núi và cột nút, tránh nằm sau chữ.
    final tam = w > h ? Offset(w * 0.55, y0 * (0.18 + 0.28 * (1 - t))) : Offset(w * 0.83, y0 * (0.36 + 0.28 * (1 - t)));
    canvas.drawCircle(tam, r * 1.9, but..color = mau.thienThe.withValues(alpha: 0.16));
    canvas.drawCircle(tam, r * 1.4, but..color = mau.thienThe.withValues(alpha: 0.24));
    canvas.drawCircle(tam, r, but..color = mau.thienThe);
    // Mây.
    for (final (x, y, co, xa) in const [(0.12, 0.30, 0.95, -0.3), (0.70, 0.16, 0.7, 0.25), (0.90, 0.55, 0.8, 0.3)]) {
      _may(canvas, Offset(w * (x + xa * (1 - t)), y0 * y), min(w, 520) * 0.09 * co, but..color = mau.may.withValues(alpha: 0.75));
    }
    _day(canvas, s, y0, 0.34, 0.9, const [0.35, 0.72, 0.5, 1.0, 0.62, 0.8, 0.4], but..color = mau.nuiXa);
    _day(canvas, s, y0, 0.20, 0.2, const [0.8, 0.4, 0.9, 0.55, 0.75, 1.0, 0.6], but..color = mau.nuiGan);
    if (nui case final n?) _nuiChinh(canvas, n, y0);
    _ruong(canvas, s, y0);
  }

  void _may(Canvas c, Offset o, double r, Paint p) {
    // Một khối liền (saveLayer không cần): hợp các hình tròn thành một Path để chỗ chồng không đậm hơn.
    final d = Path()
      ..fillType = PathFillType.nonZero
      ..addOval(Rect.fromCircle(center: o, radius: r))
      ..addOval(Rect.fromCircle(center: o + Offset(r * 1.05, r * 0.2), radius: r * 0.78))
      ..addOval(Rect.fromCircle(center: o - Offset(r * 1.05, -r * 0.25), radius: r * 0.7))
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(o.dx - r * 1.9, o.dy + r * 0.25, o.dx + r * 1.95, o.dy + r), Radius.circular(r * 0.4)));
    c.drawPath(d, p);
  }

  /// Dãy núi mềm chạy ngang.
  void _day(Canvas c, Size s, double y0, double cao, double lech, List<double> dinh, Paint p) {
    final buoc = s.width / (dinh.length - 1.6);
    var x = -buoc * lech;
    double y(int i) => y0 - s.height * cao * dinh[i] * 0.62;
    final d = Path()
      ..moveTo(x, y0 + 40)
      ..lineTo(x, y(0));
    for (var i = 1; i < dinh.length; i++) {
      d.cubicTo(x + buoc * 0.5, y(i - 1), x + buoc * 0.5, y(i), x + buoc, y(i));
      x += buoc;
    }
    d
      ..lineTo(s.width + buoc, y(dinh.length - 1))
      ..lineTo(s.width + buoc, y0 + 40)
      ..close();
    c.drawPath(d, p);
  }

  void _nuiChinh(Canvas c, Rect n, double y0) {
    Offset p(double x, double y) => Offset(n.left + x * n.width, n.top + y * n.height);
    void cong(Path d, Offset a, Offset b, Offset e) => d.cubicTo(a.dx, a.dy, b.dx, b.dy, e.dx, e.dy);
    final than = Path()..moveTo(n.left - n.width * 0.14, y0 + 60);
    final chan = p(-0.14, 1.0);
    than.lineTo(chan.dx, chan.dy);
    cong(than, p(0.06, 0.86), p(0.06, 0.52), p(0.19, 0.42));
    cong(than, p(0.28, 0.34), p(0.30, 0.14), p(0.40, 0.09));
    cong(than, p(0.46, 0.05), p(0.56, 0.05), p(0.62, 0.11));
    cong(than, p(0.70, 0.19), p(0.72, 0.36), p(0.82, 0.48));
    cong(than, p(0.94, 0.60), p(0.96, 0.88), p(1.14, 1.0));
    than
      ..lineTo(n.right + n.width * 0.14, y0 + 60)
      ..close();
    c.drawPath(
      than,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: mau.nuiChinh).createShader(n),
    );
    // Vệt sườn núi và tán cây.
    c.save();
    c.clipPath(than);
    final sang = Paint()..color = Colors.white.withValues(alpha: 0.07);
    final suon = Path()..moveTo(p(0.5, 0).dx, p(0.5, 0).dy);
    cong(suon, p(0.62, 0.3), p(0.5, 0.55), p(0.7, 1.05));
    suon
      ..lineTo(p(1.2, 1.05).dx, p(1.2, 1.05).dy)
      ..lineTo(p(1.2, 0).dx, p(1.2, 0).dy)
      ..close();
    c.drawPath(suon, sang);
    final tan = Paint()..color = mau.nuiChinh.first.withValues(alpha: 0.55);
    final ng = Random(7);
    for (var i = 0; i < 26; i++) {
      final o = p(ng.nextDouble() * 1.1 - 0.05, 0.3 + ng.nextDouble() * 0.7);
      final r = n.shortestSide * (0.014 + ng.nextDouble() * 0.014);
      c.drawCircle(o, r, tan);
      c.drawCircle(o + Offset(r * 1.1, r * 0.4), r * 0.8, tan);
    }
    c.restore();
    // Đường mòn qua bảy chặng, chấm tròn rải đều; hiện dần theo t.
    final duong = Path()..moveTo(viTriChang(n, 0).dx, viTriChang(n, 0).dy);
    for (var i = 1; i < duongLenNui.length; i++) {
      final a = viTriChang(n, i - 1), b = viTriChang(n, i), gy = (a.dy + b.dy) / 2;
      duong.cubicTo(a.dx, gy, b.dx, gy, b.dx, b.dy);
    }
    final cham = Paint()..color = mau.duong;
    for (final m in duong.computeMetrics()) {
      for (var d = 0.0; d < m.length * t; d += 12) {
        c.drawCircle(m.getTangentForOffset(d)!.position, 3, cham);
      }
    }
  }

  void _ruong(Canvas c, Size s, double y0) {
    final w = s.width, h = s.height;
    final cao = h - y0;
    for (var i = 0; i < 3; i++) {
      final y = y0 + cao * const [0.0, 0.24, 0.58][i];
      final d = Path()
        ..moveTo(0, y + cao * 0.05)
        ..cubicTo(w * 0.3, y - cao * 0.07, w * 0.62, y + cao * 0.13, w, y - cao * 0.02)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      c.drawPath(d, Paint()..color = mau.ruong[i]);
    }
  }

  @override
  bool shouldRepaint(CanhNui cu) => cu.t != t || cu.mau != mau || cu.nui != nui || cu.chanTroi != chanTroi;
}

/// Nền phong cảnh tĩnh cho màn chơi và màn phụ.
class NenNui extends StatelessWidget {
  const NenNui({super.key, required this.child, this.chanTroi = 0.8});
  final Widget child;
  final double chanTroi;

  @override
  Widget build(BuildContext context) => ThanhHeThong(
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: CanhNui(mau: MauNui.cua(context), chanTroi: chanTroi))),
            child,
          ],
        ),
      );
}

/// Biểu tượng thanh trạng thái tương phản với bầu trời (màn không có AppBar).
class ThanhHeThong extends StatelessWidget {
  const ThanhHeThong({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (Theme.of(context).brightness == Brightness.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
            .copyWith(statusBarColor: Colors.transparent),
        child: child,
      );
}

/// Mái chùa đặt trên khu chơi: mái ngói cong hai đầu, bờ nóc vàng.
class MaiChua extends CustomPainter {
  const MaiChua();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final d = Path()
      ..moveTo(0, h * 0.86)
      ..quadraticBezierTo(w * 0.07, h * 0.78, w * 0.13, h * 0.08)
      ..lineTo(w * 0.87, h * 0.08)
      ..quadraticBezierTo(w * 0.93, h * 0.78, w, h * 0.86)
      ..quadraticBezierTo(w * 0.97, h, w * 0.92, h)
      ..lineTo(w * 0.08, h)
      ..quadraticBezierTo(w * 0.03, h, 0, h * 0.86)
      ..close();
    canvas.drawPath(d, Paint()..color = MauNui.ngoi);
    canvas.save();
    canvas.clipPath(d);
    final ke = Paint()
      ..color = MauNui.ngoiDam.withValues(alpha: 0.35)
      ..strokeWidth = 2;
    for (var i = 1; i < 16; i++) {
      final x = i / 16;
      canvas.drawLine(Offset(w * (0.13 + 0.74 * x), 0), Offset(w * x, h), ke);
    }
    canvas.drawRect(Rect.fromLTWH(0, h - 7, w, 7), Paint()..color = MauNui.ngoiDam);
    canvas.restore();
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.11, 0, w * 0.78, h * 0.1), const Radius.circular(6)), Paint()..color = MauNui.vang);
  }

  @override
  bool shouldRepaint(MaiChua cu) => false;
}
