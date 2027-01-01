import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../kho_luu.dart';
import '../nen_tang.dart';
import 'ban_ke.dart';
import 'chu_ky.dart';
import 'dong_ho.dart';
import 'may_cai.dart';
import 'may_cai_windows.dart';
import 'mo_ta_goi.dart';
import 'nguon.dart';
import 'phien_ban.dart';

/// Vân tay chứng thư ký APK, ghim lúc dựng bản phát hành: `--dart-define=TSU_APK_CERT_SHA256=<hex>[,<hex>]`. Để trống (bản dựng
/// thử, gỡ lỗi, test) thì không kiểm (APP_INTEGRITY 2.3).
const vanTayKyGhim = String.fromEnvironment('TSU_APK_CERT_SHA256');

Set<String> docVanTay(String s) => {
  for (final c in s.split(','))
    if (c.trim().isNotEmpty) c.trim().replaceAll(':', '').toLowerCase(),
};

/// Nơi lấy mô tả gói + chữ ký của một bản (tách để test).
typedef TaiMoTa = Future<BanKeChuaKiem> Function(Uri url);

/// Cách thao tác của người dùng ở modal khoá.
enum BuocCapNhat { roi, kiemTra, canQuyenCai, dangTai, dangCai, loi }

const _trangGame = 'https://game.tsumind.com';

/// Cổng cập nhật của một game (APP_INTEGRITY 2.1, 2.2, 2.3, 2.7).
///
/// Khoá khi bản kê (vừa tải hoặc đã đệm) có `latest` mới hơn bản đang chạy trên kênh của nền tảng đang chạy
/// (Android: `github`; Windows: `windows`, ADR-0004), hoặc khi chứng thư
/// ký APK khác vân tay đã ghim. Tải bản kê mới trước; chỉ khi không tải được bản nào dùng được mới xét bản đệm. Máy chủ hạ `latest`
/// (nâng nhầm) thì lượt kiểm sau tự mở khoá. Có bản mới khi đang giữa ván thì chờ hết ván, tối đa [hoanToiDa] (ADR-0006).
class CongCapNhat extends ChangeNotifier {
  CongCapNhat({
    required this.sanPham,
    required String phienBan,
    required NoiLuu kho,
    MayCai? may,
    NguonBanKe? nguon,
    TaiMoTa? taiMoTa,
    Map<String, String> khoa = khoaBanKe,
    Map<String, String>? khoaCapNhat,
    DateTime Function()? bayGio,
    Duration Function()? dongHo,
    String vanTayChinhThuc = vanTayKyGhim,
    String? kenh,
    String? nenTang,
    this.hoanToiDa = const Duration(minutes: 10),
  }) : kenh = kenh ?? (laWindows ? 'windows' : 'github'),
       nenTang = nenTang ?? (laWindows ? 'windows' : 'android'),
       dangChay = PhienBan.thu(phienBan),
       _kho = kho,
       _may = may ?? (laWindows ? MayCaiWindows() : const MayCaiAndroid()),
       _nguon = nguon ?? NguonBanKeHttp(),
       _taiMoTa = taiMoTa ?? _taiMoTaHttp,
       _khoa = khoa,
       _khoaCapNhat = khoaCapNhat ?? docKhoaCapNhat(khoaCapNhatGhim),
       _bayGio = bayGio ?? DateTime.now,
       _dongHo = dongHo ?? dongHoMay,
       _vanTay = docVanTay(vanTayChinhThuc);

  static const khoaDem = 'tsu.ban_ke';

  final String sanPham;
  final String kenh;
  final String nenTang;

  /// `null` = phiên bản sai khuôn: cổng không áp dụng và không gọi mạng.
  final PhienBan? dangChay;
  bool get hieuLuc => dangChay != null;

  final NoiLuu _kho;
  final MayCai _may;
  final NguonBanKe _nguon;
  final TaiMoTa _taiMoTa;
  final Map<String, String> _khoa;
  final Map<String, String> _khoaCapNhat;
  final DateTime Function() _bayGio;
  final Duration Function() _dongHo;
  final Set<String> _vanTay;

  PhienBan? _can;
  bool _khongChinhThuc = false;
  bool _daKiemKy = false;
  BanKeChuaKiem? _cuoi;
  Future<void>? _dangChay;
  bool _huy = false;
  bool _huyTai = false;
  Timer? _hen;
  DateTime? _lanKiemCuoi;

  BuocCapNhat _buoc = BuocCapNhat.roi;
  String? _loi;
  double? _tienDo;

  /// Đang giữa ván thì màn khoá CẬP NHẬT chờ tới hết ván, nhưng không quá chừng này kể từ lúc biết có bản mới (APP_INTEGRITY 2.2.3).
  /// Không áp dụng cho "Phiên bản không chính thức" và khi bản đang chạy thấp hơn `min`.
  final Duration hoanToiDa;

  /// Trần chờ ghi kết quả và tiến độ xuống máy trước khi hiện màn khoá.
  static const choGhiToiDa = Duration(seconds: 3);

  /// Màn đang giữa ván → việc ghi của màn đó.
  final _dangBan = <Object, Future<void> Function()?>{};
  Duration? _bietLuc;
  Timer? _henKhoa;
  bool _hetHoan = false;
  bool _duoiMin = false;
  bool _dangGhi = false;

  /// Bản phải cập nhật lên; khác `null` là phải khoá (đang giữa ván thì hoãn, xem [daKhoa]).
  PhienBan? get canLen => _can;

  /// Gói app không ký bằng khoá chính thức, hoặc không đọc được chữ ký (2.3). Chỉ khi đã ghim vân tay lúc dựng.
  bool get khongChinhThuc => _khongChinhThuc;
  bool get daKhoa => _khongChinhThuc || (_can != null && !dangHoan);

  /// Có bản mới nhưng chưa khoá: người chơi đang dở ván, hoặc đang ghi kết quả xuống máy.
  bool get dangHoan => _can != null && !_hetHoan && (_dangBan.isNotEmpty || _dangGhi);

  /// Đang ghi trước khi khoá: lớp phủ chặn chạm để không mở được ván mới.
  bool get dangGhi => _dangGhi && !daKhoa;

  /// Màn chơi báo bận/rảnh; [chu] là chính màn đó, [ghi] lưu kết quả và tiến độ của ván dở. Dùng `GiuVan` thay vì gọi thẳng.
  /// Đã biết có bản mới thì ván bắt đầu sau đó không được tính: không hoãn thêm, không mở khoá.
  void datBan(Object chu, bool ban, {Future<void> Function()? ghi}) {
    if (_huy || ban == _dangBan.containsKey(chu)) return;
    if (ban) {
      if (_can == null && !_khongChinhThuc) _dangBan[chu] = ghi;
      return;
    }
    _dangBan.remove(chu);
    if (_can != null && _dangBan.isEmpty) unawaited(_ghiRoiKhoa());
  }

  /// Ghi kết quả và tiến độ xuống máy rồi khoá; lỗi hoặc quá [choGhiToiDa] thì vẫn khoá.
  Future<void> _ghiRoiKhoa() async {
    if (_huy || _dangGhi || _hetHoan || _khongChinhThuc) return;
    _henKhoa?.cancel();
    _dangGhi = true;
    notifyListeners();
    try {
      await _ghiHet().timeout(choGhiToiDa);
    } on Object catch (e) {
      debugPrint('Cổng cập nhật: chưa ghi xong trước khi khoá (${e.runtimeType})');
    }
    _dangGhi = false;
    if (_huy) return;
    _hetHoan = _can != null;
    notifyListeners();
  }

  Future<void> _ghiHet() async {
    await Future.wait([
      for (final g in _dangBan.values)
        if (g != null)
          Future.sync(g).catchError((Object e) => debugPrint('Cổng cập nhật: lỗi ghi ván dở (${e.runtimeType})')),
    ]);
    await _kho.choGhi();
  }

  void _datHoan() {
    _hetHoan = false;
    _bietLuc = _can == null ? null : _dongHo();
    _henHoan();
  }

  void _henHoan() {
    _henKhoa?.cancel();
    final b = _bietLuc;
    if (b == null || !dangHoan || _dangGhi) return;
    final con = hoanToiDa - (_dongHo() - b);
    if (_duoiMin || con <= Duration.zero) {
      unawaited(_ghiRoiKhoa());
      return;
    }
    _henKhoa = Timer(con, () => unawaited(_ghiRoiKhoa()));
  }

  BuocCapNhat get buoc => _buoc;
  String? get loi => _loi;

  /// Tiến độ tải 0..1; `null` khi chưa biết.
  double? get tienDo => _tienDo;

  /// Khoá updater chưa ghim ⇒ không cài một chạm được, chỉ "Tải thủ công" (2.7.1).
  bool get coTheCaiMotCham => _khoaCapNhat.isNotEmpty;

  /// Trang tải thủ công của game, trên tên miền của hệ.
  String get trangTai => '$_trangGame/$sanPham/';

  /// Bắt đầu: kiểm một lượt rồi hẹn kiểm mỗi 6 giờ. Gọi lại khi app quay lại sau ≥ 30 phút bằng [khiQuayLai].
  void batDau() {
    unawaited(kiem());
    _henHoan();
    _hen ??= Timer.periodic(const Duration(hours: 6), (_) => unawaited(kiem()));
  }

  /// Dừng hẹn giờ kiểm (khi lớp phủ rời cây widget). Gọi [batDau] lại được.
  void dung() {
    _henKhoa?.cancel();
    _hen?.cancel();
    _hen = null;
  }

  void khiQuayLai() {
    // Hẹn giờ đứng khi máy ngủ: tính lại theo đồng hồ máy.
    _henHoan();
    final l = _lanKiemCuoi;
    if (l == null || _bayGio().difference(l) >= const Duration(minutes: 30)) unawaited(kiem());
  }

  /// Kiểm một lượt. Gọi chồng thì dùng chung lượt đang chạy; không bao giờ ném lỗi.
  Future<void> kiem() => _dangChay ??= _kiem().whenComplete(() => _dangChay = null);

  Future<void> _kiem() async {
    await _kiemChuKy();
    if (!hieuLuc) return;
    _lanKiemCuoi = _bayGio();
    final dem = await _layDem();
    BanKeChuaKiem? tai;
    BanKe? moi;
    try {
      tai = await _nguon.tai();
      moi = await _kiemBanKe(tai);
    } on Object catch (e) {
      debugPrint('Cổng cập nhật: không tải được bản kê (${e.runtimeType})');
    }
    // Cũ hơn bản đệm là có người phát lại bản kê cũ: bỏ, xét bản đệm.
    if (moi != null && dem != null && moi.phatHanh.isBefore(dem.phatHanh)) moi = null;
    final dung = moi ?? dem;
    if (dung != null) _ap(dung);
    if (moi == null || tai == null) return;
    _cuoi = tai;
    try {
      await _kho.ghi(khoaDem, jsonEncode({'p': base64.encode(tai.noiDung), 's': tai.chuKy}));
    } on Object catch (e) {
      debugPrint('Cổng cập nhật: không ghi được bản đệm (${e.runtimeType})');
    }
  }

  /// Chữ ký gói không đổi khi app chạy nên đọc được một lần là đủ. Đọc lỗi thì khoá (đóng an toàn), lượt sau đọc lại.
  Future<void> _kiemChuKy() async {
    if (_vanTay.isEmpty || _daKiemKy) return;
    var dung = false;
    try {
      final ky = await _may.chuKyGoi();
      _daKiemKy = true;
      dung = ky.isNotEmpty && ky.every((c) => _vanTay.contains(c.toLowerCase()));
    } on Object catch (e) {
      debugPrint('Cổng cập nhật: không đọc được chữ ký (${e.runtimeType})');
    }
    if (_huy || _khongChinhThuc == !dung) return;
    _khongChinhThuc = !dung;
    notifyListeners();
  }

  Future<BanKe> _kiemBanKe(BanKeChuaKiem s) => BanKe.kiem(s.noiDung, s.chuKy, bayGio: _bayGio().toUtc(), khoa: _khoa);

  /// Bản kê mới nhất trong hai chỗ đệm; kiểm lại cả hai vì kho nằm ở chỗ người dùng ghi được.
  Future<BanKe?> _layDem() async {
    BanKe? moiNhat;
    for (final lay in [_tuKho, () async => _cuoi]) {
      try {
        final s = await lay();
        if (s == null) continue;
        final m = await _kiemBanKe(s);
        if (moiNhat == null || m.phatHanh.isAfter(moiNhat.phatHanh)) moiNhat = m;
      } on Object {
        continue;
      }
    }
    return moiNhat;
  }

  Future<BanKeChuaKiem?> _tuKho() async {
    final t = _kho.doc(khoaDem);
    if (t == null) return null;
    final d = jsonDecode(t) as Map<String, Object?>;
    return (noiDung: base64.decode(d['p']! as String), chuKy: d['s']! as String);
  }

  void _ap(BanKe m) {
    final v = m.moiNhat(sanPham: sanPham, kenh: kenh, nenTang: nenTang);
    final moi = v != null && v.compareTo(dangChay!) > 0 ? v : null;
    final thapNhat = m.toiThieu(sanPham: sanPham, kenh: kenh, nenTang: nenTang);
    final duoiMin = moi != null && thapNhat != null && thapNhat.compareTo(dangChay!) > 0;
    if (_huy || (moi == _can && duoiMin == _duoiMin)) return;
    final tu = _can;
    _can = moi;
    _duoiMin = duoiMin;
    // Đổi từ bản mới này sang bản mới hơn nữa thì giữ nguyên hạn cũ.
    if (tu == null || moi == null) {
      _datHoan();
    } else {
      _henHoan();
    }
    notifyListeners();
  }

  // ---- Cập nhật một chạm (2.7) ----

  void _datBuoc(BuocCapNhat b, {String? loi, double? tienDo}) {
    if (_huy) return;
    _buoc = b;
    _loi = loi;
    _tienDo = tienDo;
    notifyListeners();
  }

  /// "Cập nhật ngay": kiểm mô tả gói có chữ ký, tải, đối chiếu, cài. Mọi bước chờ đều có đường thoát (lỗi ⇒ về modal, bấm lại).
  Future<void> capNhatNgay() async {
    final v = _can;
    if (v == null || (_buoc != BuocCapNhat.roi && _buoc != BuocCapNhat.loi && _buoc != BuocCapNhat.canQuyenCai)) return;
    if (!coTheCaiMotCham) return _datBuoc(BuocCapNhat.loi, loi: 'Chưa cập nhật tự động được. Hãy dùng Tải thủ công.');
    _datBuoc(BuocCapNhat.kiemTra);
    try {
      final abi = await _may.abi();
      if (abi == null) throw const LoiBanKe('máy không thuộc ABI phát hành');
      if (!await _may.duocCaiGoi()) {
        _datBuoc(BuocCapNhat.canQuyenCai);
        await _may.moCaiDatNguon();
        return;
      }
      unawaited(_may.xinThongBao());
      final goc = Uri.parse('$_trangGame/tai/tsumind-${sanPham}_${v.chu}_update-$nenTang-$abi.json');
      final nd = await _taiMoTa(goc);
      final ky = await _taiMoTa(goc.replace(path: '${goc.path}.sig'));
      final mo = await MoTaGoi.kiem(
        nd.noiDung,
        ascii.decode(ky.noiDung),
        khoa: _khoaCapNhat,
        sanPham: sanPham,
        abi: abi,
        moiNhat: v,
        dangChay: dangChay!,
        nenTang: nenTang,
      );
      _huyTai = false;
      _datBuoc(BuocCapNhat.dangTai, tienDo: 0);
      final tai = _may.tai(url: '$_trangGame/tai/${mo.tep}', byte: mo.byte, sha256: mo.sha256);
      final dong = Timer.periodic(const Duration(milliseconds: 400), (_) async {
        final (xong, tong) = await _may.tienDo();
        if (_buoc == BuocCapNhat.dangTai && tong > 0) _datBuoc(BuocCapNhat.dangTai, tienDo: xong / tong);
      });
      try {
        await tai;
      } finally {
        dong.cancel();
      }
      if (_huyTai) return _datBuoc(BuocCapNhat.roi);
      _datBuoc(BuocCapNhat.dangCai);
      await _may.cai();
      unawaited(_choKetQua());
    } on Object catch (e) {
      if (_huyTai) return _datBuoc(BuocCapNhat.roi);
      debugPrint('Cổng cập nhật: lỗi cập nhật (${e.runtimeType})');
      _datBuoc(BuocCapNhat.loi, loi: _moTaLoi(e));
    }
  }

  /// Huỷ khi đang tải: bỏ tệp dở, về modal khoá, bấm lại được.
  Future<void> huyTai() async {
    if (_buoc != BuocCapNhat.dangTai) return;
    _huyTai = true;
    await _may.huy();
  }

  Future<void> _choKetQua() async {
    while (!_huy && _buoc == BuocCapNhat.dangCai) {
      await Future<void>.delayed(const Duration(seconds: 1));
      final (pha, ma) = await _may.trangThai();
      if (pha == PhaCai.loi) return _datBuoc(BuocCapNhat.loi, loi: ma == 'het_gio' ? 'Chưa thấy xác nhận cài đặt. Bấm Cập nhật ngay để thử lại.' : 'Không cài được bản mới. Bấm Cập nhật ngay để thử lại.');
      if (pha == PhaCai.roi) return _datBuoc(BuocCapNhat.roi);
    }
  }

  String _moTaLoi(Object e) {
    if (e is PlatformException && e.code == 'sha256') return 'Tệp tải về không khớp, đã bỏ. Bấm Cập nhật ngay để thử lại.';
    if (e is PlatformException && e.code == 'cai') return 'Không cài được bản mới. Bấm Cập nhật ngay để thử lại.';
    if (e is LoiBanKe) return 'Không xác minh được bản cập nhật. Hãy dùng Tải thủ công.';
    return 'Không tải được bản cập nhật. Kiểm tra mạng rồi bấm Cập nhật ngay để thử lại.';
  }

  Future<void> taiThuCong() => _may.moTrang(trangTai);

  /// Xuất dữ liệu người dùng (I6): chia sẻ (Android) hoặc ghi vào thư mục Tải xuống (Windows) bản JSON của mọi giá trị đã lưu của game này.
  Future<void> xuatDuLieu() => _may.chiaSe(const JsonEncoder.withIndent('  ').convert({'game': sanPham, 'phien_ban': dangChay?.chu, 'du_lieu': {..._kho.tatCa()..remove(khoaDem)}}));

  @override
  void dispose() {
    _huy = true;
    _hen?.cancel();
    _henKhoa?.cancel();
    super.dispose();
  }
}

Future<BanKeChuaKiem> _taiMoTaHttp(Uri u) async {
  final c = HttpClient()..connectionTimeout = NguonBanKeHttp.hetHan;
  try {
    return (noiDung: await taiNho(c, u, 16 * 1024).timeout(NguonBanKeHttp.hetHan), chuKy: '');
  } finally {
    c.close(force: true);
  }
}
