import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'am_thanh.dart';
import 'cai_dat.dart';
import 'cap_nhat/cong.dart';
import 'cap_nhat/man_khoa.dart';
import 'chu_de.dart';
import 'kho_luu.dart';
import 'ky_luc.dart';
import 'nen_tang.dart';

/// Thông tin cố định của một game, dùng cho màn mở đầu, giới thiệu, hướng dẫn.
class ThongTinGame {
  const ThongTinGame({
    required this.id,
    required this.ten,
    required this.moTa,
    required this.phienBan,
    required this.logo,
    required this.cachChoi,
    this.mauNhan,
    this.trangWeb,
  });

  /// id danh mục (vd. `lat-manh-ghep`), cũng là tiền tố kho lưu.
  final String id;
  final String ten;
  final String moTa;
  final String phienBan;

  /// Đường dẫn asset logo vuông (PNG).
  final String logo;

  /// Các bước hướng dẫn: (tiêu đề, nội dung, biểu tượng).
  final List<(String, String, IconData)> cachChoi;
  final Color? mauNhan;

  /// Trang giới thiệu, vd. `https://lat-manh-ghep.tsumind.com` (chỉ hiển thị chữ; mở trang bằng "Tải thủ công" của cổng cập nhật).
  final String? trangWeb;
}

/// Dịch vụ dùng chung của một game, truyền xuống cây widget.
class DichVuGame extends InheritedWidget {
  const DichVuGame({super.key, required this.thongTin, required this.caiDat, required this.kyLuc, required this.noi, required super.child});

  final ThongTinGame thongTin;
  final CaiDat caiDat;
  final SoKyLuc kyLuc;
  final NoiLuu noi;

  PhanHoi get phanHoi => PhanHoi(caiDat);

  static DichVuGame cua(BuildContext context) {
    final d = context.dependOnInheritedWidgetOfExactType<DichVuGame>();
    assert(d != null, 'Thiếu DichVuGame phía trên cây widget');
    return d!;
  }

  @override
  bool updateShouldNotify(DichVuGame old) => false;
}

/// Khởi động một app game: mở kho lưu, khoá hướng dọc mặc định (trên điện thoại), dựng MaterialApp theo chủ đề TsuMIND.
Future<void> chayGame({
  required ThongTinGame thongTin,
  required Widget Function(BuildContext) manDau,
  List<DeviceOrientation> huong = const [DeviceOrientation.portraitUp],
  NoiLuu? noi,
  CongCapNhat? cong,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!laWindows) {
    await SystemChrome.setPreferredOrientations(huong);
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }
  AmThanh.nap();
  final n = noi ?? await NoiLuuSharedPreferences.mo();
  // Cổng cập nhật chỉ chạy ở app thật (chayGame); test dựng UngDungGame thẳng nên không gọi mạng.
  runApp(
    UngDungGame(
      thongTin: thongTin,
      noi: n,
      manDau: manDau,
      cong: cong ?? CongCapNhat(sanPham: thongTin.id, phienBan: thongTin.phienBan, kho: n),
    ),
  );
}

class UngDungGame extends StatefulWidget {
  const UngDungGame({super.key, required this.thongTin, required this.noi, required this.manDau, this.cong});
  final ThongTinGame thongTin;
  final NoiLuu noi;
  final Widget Function(BuildContext) manDau;
  final CongCapNhat? cong;

  @override
  State<UngDungGame> createState() => _UngDungGameState();
}

class _UngDungGameState extends State<UngDungGame> {
  late final CaiDat _caiDat = CaiDat(widget.noi, widget.thongTin.id);
  late final SoKyLuc _kyLuc = SoKyLuc(widget.noi, widget.thongTin.id);
  final _dieuHuong = GlobalKey<NavigatorState>();

  /// Trên Windows, Esc có đúng nghĩa của nút Quay lại trên điện thoại: đóng hộp thoại, về màn trước, hoặc tạm dừng khi đang chơi.
  Widget _vo(Widget con) {
    final cong = widget.cong;
    final trong = laWindows
        ? CallbackShortcuts(
            bindings: {const SingleActivator(LogicalKeyboardKey.escape, includeRepeats: false): () => unawaited(_dieuHuong.currentState?.maybePop())},
            child: con,
          )
        : con;
    return cong == null ? trong : LopCongCapNhat(cong: cong, child: trong);
  }

  @override
  Widget build(BuildContext context) {
    return DichVuGame(
      thongTin: widget.thongTin,
      caiDat: _caiDat,
      kyLuc: _kyLuc,
      noi: widget.noi,
      child: ListenableBuilder(
        listenable: _caiDat,
        builder: (context, _) => MaterialApp(
          title: widget.thongTin.ten,
          debugShowCheckedModeBanner: false,
          theme: taoChuDe(doSang: Brightness.light, mauNhan: widget.thongTin.mauNhan),
          darkTheme: taoChuDe(doSang: Brightness.dark, mauNhan: widget.thongTin.mauNhan),
          themeMode: switch (_caiDat.cheDoSang) {
            CheDoSang.theoMay => ThemeMode.system,
            CheDoSang.sang => ThemeMode.light,
            CheDoSang.toi => ThemeMode.dark,
          },
          locale: const Locale('vi'),
          supportedLocales: const [Locale('vi')],
          // Một locale duy nhất, không dò ngôn ngữ máy (ADR-0021). `GlobalMaterialLocalizations.delegates` của material_ui
          // đã gồm chuỗi Material, Cupertino, Widgets.
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          navigatorKey: _dieuHuong,
          builder: (context, child) => _vo(child!),
          home: Builder(builder: widget.manDau),
        ),
      ),
    );
  }
}

/// Gọi [khiAn] khi app rời màn hình (về Home, cuộc gọi đến, khoá máy) - dùng để tự tạm dừng.
class TuTamDung extends StatefulWidget {
  const TuTamDung({super.key, required this.khiAn, required this.child});
  final VoidCallback khiAn;
  final Widget child;

  @override
  State<TuTamDung> createState() => _TuTamDungState();
}

class _TuTamDungState extends State<TuTamDung> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.inactive || s == AppLifecycleState.paused || s == AppLifecycleState.hidden) widget.khiAn();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
