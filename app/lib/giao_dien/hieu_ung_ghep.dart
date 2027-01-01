import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../loi/van_ghep.dart';
import 'canh_nui.dart';

/// Hiệu ứng khi ghép ra ô cấp [cap], `t` chạy 0..1 (t = 1 thì không vẽ gì).
/// Lúa, Măng: lá bay. Cà Na, hai hồ: nước bắn và gợn sóng. Chùa: cánh sen. Di Lặc: hào quang và mưa cánh sen.
class HieuUngGhep extends CustomPainter {
  HieuUngGhep(this.t, this.cap);
  final double t;
  final int cap;

  static const _nuoc = [Color(0xFF2F8FC4), Color(0xFF7FCBEE), Color(0xFFFFFFFF)];
  static const _ruou = [Color(0xFF8FA82E), Color(0xFFD5E27A), Color(0xFFFFFFFF)];
  static const _tre = [Color(0xFF4E8F34), Color(0xFF8CC152), Color(0xFFD9C25A)];
  static const _sen = [Color(0xFFE86A92), Color(0xFFF7A8C0), Color(0xFFFFE3EC)];

  @override
  void paint(Canvas canvas, Size s) {
    if (t >= 1) return;
    final tam = s.center(Offset.zero);
    final o = s.width / (cap == capToiDa ? 3 : 2); // cạnh một ô
    final mo = (1 - t) * (1 - t * 0.3);
    final ra = Curves.easeOutCubic.transform(t);

    if (cap == capToiDa) _haoQuang(canvas, tam, o, mo);

    final nuoc = cap == 2 || cap == 4 || cap == 5;
    // Nước: hai gợn dẹt nối nhau. Còn lại: một vòng sáng vàng.
    final vien = Paint()..style = PaintingStyle.stroke;
    if (nuoc) {
      for (final tre in const [0.0, 0.25]) {
        final u = ((t - tre) / (1 - tre)).clamp(0.0, 1.0);
        canvas.drawOval(
          Rect.fromCenter(center: tam + Offset(0, o * 0.3), width: o * (0.7 + 1.2 * u), height: o * (0.28 + 0.5 * u)),
          vien
            ..strokeWidth = o * 0.06 * (1 - u)
            ..color = (cap == 2 ? _ruou : _nuoc)[1].withValues(alpha: 1 - u),
        );
      }
    } else {
      canvas.drawCircle(
        tam,
        o * (0.45 + 0.45 * ra),
        vien
          ..strokeWidth = o * 0.08 * mo
          ..color = MauNui.vang.withValues(alpha: mo),
      );
    }

    final mau = switch (cap) { 2 => _ruou, 4 || 5 => _nuoc, 6 || capToiDa => _sen, _ => _tre };
    final so = cap == capToiDa ? 22 : 9 + cap;
    final r = Random(cap * 31);
    final but = Paint();
    for (var i = 0; i < so; i++) {
      // Toả quanh vòng tròn, nghiêng lên trên, rồi trọng lực kéo xuống.
      final goc = -pi / 2 + (i / (so - 1) - 0.5) * (nuoc ? 2.6 : 5.6) + (r.nextDouble() - 0.5) * 0.3;
      final tam0 = nuoc ? tam + Offset(0, o * 0.2) : tam;
      final xa = o * (0.55 + r.nextDouble() * 0.5) * (cap == capToiDa ? 1.35 : 1);
      final roi = o * (nuoc ? 0.9 : 0.35) * t * t;
      final v = tam0 + Offset(cos(goc), sin(goc)) * xa * ra + Offset(nuoc ? 0 : sin(t * 7 + i) * o * 0.05, roi);
      final co = o * (0.07 + r.nextDouble() * 0.05) * (1 - t * 0.4);
      but.color = mau[i % 3].withValues(alpha: mo);
      canvas
        ..save()
        ..translate(v.dx, v.dy);
      if (nuoc) {
        // Giọt nước: đầu tròn hướng theo chiều rơi, đuôi nhọn phía sau.
        canvas.rotate(atan2(sin(goc) * xa * (1 - t) + roi * 2, cos(goc) * xa * (1 - t)) - pi / 2);
        canvas.drawPath(
          Path()
            ..moveTo(0, -co * 1.5)
            ..quadraticBezierTo(co * 0.9, -co * 0.1, co * 0.62, co * 0.45)
            ..arcToPoint(Offset(-co * 0.62, co * 0.45), radius: Radius.circular(co * 0.66))
            ..quadraticBezierTo(-co * 0.9, -co * 0.1, 0, -co * 1.5),
          but,
        );
      } else {
        // Lá tre thon, cánh sen bầu; vừa bay vừa xoay.
        final rong = cap >= 6 ? 0.85 : 0.42, dai = cap >= 6 ? 1.3 : 1.9;
        canvas.rotate(goc + pi / 2 + t * (i.isEven ? 3.2 : -3.2));
        canvas.drawPath(
          Path()
            ..moveTo(0, -co * dai)
            ..quadraticBezierTo(co * rong * 2, 0, 0, co * dai)
            ..quadraticBezierTo(-co * rong * 2, 0, 0, -co * dai),
          but,
        );
      }
      canvas.restore();
    }
  }

  /// Tia hào quang xoay chậm phía sau tượng.
  void _haoQuang(Canvas canvas, Offset tam, double o, double mo) {
    final xa = o * (0.7 + 0.8 * Curves.easeOut.transform(t));
    final tia = Path();
    for (var i = 0; i < 12; i++) {
      final g = i * pi / 6 + t * 0.6;
      tia
        ..moveTo(tam.dx + cos(g) * o * 0.48, tam.dy + sin(g) * o * 0.48)
        ..lineTo(tam.dx + cos(g - 0.1) * xa, tam.dy + sin(g - 0.1) * xa)
        ..lineTo(tam.dx + cos(g + 0.1) * xa, tam.dy + sin(g + 0.1) * xa)
        ..close();
    }
    canvas.drawPath(
      tia,
      Paint()..shader = RadialGradient(colors: [MauNui.vang.withValues(alpha: mo), MauNui.vang.withValues(alpha: 0)], stops: const [0.3, 1]).createShader(Rect.fromCircle(center: tam, radius: xa)),
    );
  }

  @override
  bool shouldRepaint(HieuUngGhep cu) => cu.t != t || cu.cap != cap;
}
