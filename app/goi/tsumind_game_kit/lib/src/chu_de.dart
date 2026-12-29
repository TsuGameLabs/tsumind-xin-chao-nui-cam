import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Token màu TsuMIND (`DESIGN_SYSTEM.md` bộ quy ước): Sáng không dùng trắng tinh, Tối không dùng đen tuyệt đối.
class TokenTsuMind {
  const TokenTsuMind._();

  static const nenSang = Color(0xFFEEF1F5);
  static const beMatSang = Color(0xFFF8FAFC);
  static const phuSang = Color(0xFFE9EDF2);
  static const vienSang = Color(0xFFD5DBE3);
  static const chuSang = Color(0xFF0A0A0A);
  static const chuPhuSang = Color(0xFF334155);

  static const nenToi = Color(0xFF0A0A0A);
  static const beMatToi = Color(0xFF0F1114);
  static const phuToi = Color(0xFF15181D);
  static const vienToi = Color(0xFF22272F);
  static const chuToi = Color(0xFFEDEDED);
  static const chuPhuToi = Color(0xFFB4B4B4);

  static const thanhCong = Color(0xFF15803D);
  static const canhBao = Color(0xFFB45309);
  static const loi = Color(0xFFDC2626);

  /// Màu nhấn của hệ TsuMIND (xanh lam `#046CB6` sáng / `#4DAAFF` tối).
  static const nhanSang = Color(0xFF046CB6);
  static const nhanToi = Color(0xFF4DAAFF);

  /// Vùng chạm tối thiểu (dp) - `ACCESSIBILITY.md`.
  static const vungCham = 48.0;
}

/// Dựng chủ đề Material 3 cho một game. [mauNhan] là màu riêng của game (lấy từ logo); không truyền thì dùng màu TsuMIND.
ThemeData taoChuDe({required Brightness doSang, Color? mauNhan}) {
  final sang = doSang == Brightness.light;
  final nhan = mauNhan ?? (sang ? TokenTsuMind.nhanSang : TokenTsuMind.nhanToi);
  final goc = ColorScheme.fromSeed(
    seedColor: nhan,
    brightness: doSang,
    surface: sang ? TokenTsuMind.beMatSang : TokenTsuMind.beMatToi,
  );
  final scheme = goc.copyWith(
    // Nền Tối: màu nhấn của game thường là tông đậm, chữ/biểu tượng cùng màu không đạt 4,5:1 - dùng tông sáng sinh từ nó.
    primary: sang || mauNhan == null ? nhan : goc.primary,
    error: TokenTsuMind.loi,
    outline: sang ? TokenTsuMind.vienSang : TokenTsuMind.vienToi,
    onSurface: sang ? TokenTsuMind.chuSang : TokenTsuMind.chuToi,
    onSurfaceVariant: sang ? TokenTsuMind.chuPhuSang : TokenTsuMind.chuPhuToi,
    surfaceContainerHighest: sang ? TokenTsuMind.phuSang : TokenTsuMind.phuToi,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: doSang);
  const bo = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16)));
  return base.copyWith(
    scaffoldBackgroundColor: sang ? TokenTsuMind.nenSang : TokenTsuMind.nenToi,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      centerTitle: true,
      // Nền trong suốt làm Flutter tưởng AppBar tối và vẽ biểu tượng thanh trạng thái màu trắng trên nền Sáng.
      systemOverlayStyle: (sang ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light).copyWith(statusBarColor: Colors.transparent),
      titleTextStyle: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      shape: bo.copyWith(side: BorderSide(color: scheme.outline)),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(TokenTsuMind.vungCham * 3, 56),
        shape: bo,
        textStyle: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(TokenTsuMind.vungCham * 3, 52),
        shape: bo,
        side: BorderSide(color: scheme.outline),
        textStyle: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    dialogTheme: DialogThemeData(backgroundColor: scheme.surface, shape: bo),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
