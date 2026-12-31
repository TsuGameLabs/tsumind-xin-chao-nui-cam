import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:cryptography/dart.dart' show DartHashSink, DartSha256;
import 'package:flutter/services.dart';

import 'may_cai.dart';

typedef ChayTienTrinh = Future<void> Function(String tep, List<String> thamSo);

/// Tải và cài bản mới trên Windows (ADR-0004, APP_INTEGRITY 2.7): tải bộ cài vào Cache của app, đối chiếu SHA-256, chạy bộ cài im lặng
/// theo người dùng (không UAC) rồi thoát. Bộ cài chờ app thoát, thay tệp và mở lại app đúng một lần, kể cả khi cài hỏng.
class MayCaiWindows implements MayCai {
  MayCaiWindows({
    Directory? cache,
    Directory? noiXuat,
    HttpClient Function()? khach,
    ChayTienTrinh chay = _chayTachRoi,
    void Function(int) thoat = exit,
    Map<String, String>? moiTruong,
    this.chiHttps = true,
  }) : _mt = moiTruong ?? Platform.environment,
       _cache = cache,
       _chay = chay,
       _thoat = thoat,
       _noiXuat = noiXuat,
       _khach = khach ?? HttpClient.new;

  /// Tham số chạy bộ cài. `/CAPNHAT=1` báo cho bộ cài biết lượt này do cổng cập nhật gây ra nên phải tự mở lại app.
  static const thamSoCai = ['/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CAPNHAT=1'];
  static const _hetHan = Duration(seconds: 30);

  final Map<String, String> _mt;
  final Directory? _cache, _noiXuat;
  final HttpClient Function() _khach;
  final ChayTienTrinh _chay;
  final void Function(int) _thoat;

  /// Chỉ test với máy chủ cục bộ mới đặt `false`.
  final bool chiHttps;

  HttpClient? _dangDung;
  bool _huy = false;
  int _xong = 0, _tong = 0;
  ({File tep, String sha256})? _goi;

  /// Tên viết liền của app, bằng tên tệp exe (INSTALL_LOCATIONS), vd. `LuyenGoPhim`.
  String get tenApp => Platform.resolvedExecutable.split(Platform.pathSeparator).last.replaceFirst(RegExp(r'\.exe$', caseSensitive: false), '');

  Directory get _thuMucCache {
    if (_cache != null) return _cache;
    final goc = _mt['LOCALAPPDATA'];
    if (goc == null || goc.isEmpty) throw PlatformException(code: 'cache');
    return Directory('$goc\\TsuMIND\\$tenApp\\Cache');
  }

  /// Windows chưa ký Authenticode nên không có chứng thư để đối chiếu; tính toàn vẹn dựa vào mô tả gói có chữ ký.
  @override
  Future<List<String>> chuKyGoi() async => const [];

  /// Chỉ có một gói x64; máy ARM64 chạy bản x64 qua lớp giả lập của Windows nên tiến trình vẫn báo x64.
  @override
  Future<String?> abi() async => Abi.current() == Abi.windowsX64 ? 'x64' : null;

  @override
  Future<bool> duocCaiGoi() async => true;
  @override
  Future<void> moCaiDatNguon() async {}
  @override
  Future<void> xinThongBao() async {}

  @override
  Future<void> tai({required String url, required int byte, required String sha256}) async {
    final u = Uri.parse(url);
    if (chiHttps && u.scheme != 'https') throw PlatformException(code: 'url');
    _huy = false;
    _goi = null;
    _xong = 0;
    _tong = byte;
    final thuMuc = _thuMucCache;
    await thuMuc.create(recursive: true);
    await _don(thuMuc);
    final tam = File('${thuMuc.path}${Platform.pathSeparator}${u.pathSegments.last}.tam');
    final c = _dangDung = _khach()..connectionTimeout = _hetHan;
    IOSink? ghi;
    var dat = false;
    try {
      final rq = await c.getUrl(u);
      rq.followRedirects = false;
      final rs = await rq.close().timeout(_hetHan);
      if (rs.statusCode != HttpStatus.ok) throw PlatformException(code: 'http');
      final bam = const DartSha256().newHashSink();
      ghi = tam.openWrite();
      await for (final b in rs.timeout(_hetHan)) {
        if (_huy) throw PlatformException(code: 'huy');
        _xong += b.length;
        if (_xong > byte) throw PlatformException(code: 'sha256');
        bam.add(b);
        ghi.add(b);
      }
      await ghi.flush();
      await ghi.close();
      ghi = null;
      if (_huy) throw PlatformException(code: 'huy');
      if (_xong != byte || _hex(bam) != sha256) throw PlatformException(code: 'sha256');
      final tep = await tam.rename(tam.path.substring(0, tam.path.length - 4));
      _goi = (tep: tep, sha256: sha256);
      dat = true;
    } finally {
      _dangDung = null;
      c.close(force: true);
      if (!dat) {
        try {
          await ghi?.close();
        } on Object {
          // Đang báo lỗi gốc rồi, lỗi đóng tệp không thêm thông tin.
        }
        await _don(thuMuc);
      }
    }
  }

  /// Xoá bộ cài cũ và tệp tải dở. Tệp đang bị giữ thì để lần sau.
  Future<void> _don(Directory d) async {
    await for (final f in d.list()) {
      if (f is File && RegExp(r'-setup\.exe(\.tam)?$').hasMatch(f.path)) {
        try {
          await f.delete();
        } on FileSystemException {
          continue;
        }
      }
    }
  }

  static String _hex(DartHashSink bam) {
    bam.close();
    return [for (final b in bam.hashBytes) b.toRadixString(16).padLeft(2, '0')].join();
  }

  @override
  Future<(int, int)> tienDo() async => (_xong, _tong);

  /// Đối chiếu SHA-256 lại ngay trước khi chạy vì Cache là chỗ chương trình khác ghi được.
  @override
  Future<void> cai() async {
    final g = _goi;
    if (g == null) throw PlatformException(code: 'cai');
    final bam = const DartSha256().newHashSink();
    try {
      await g.tep.openRead().forEach(bam.add);
    } on FileSystemException {
      throw PlatformException(code: 'cai');
    }
    if (_hex(bam) != g.sha256) {
      _goi = null;
      throw PlatformException(code: 'sha256');
    }
    try {
      await _chay(g.tep.path, thamSoCai);
    } on ProcessException {
      throw PlatformException(code: 'cai');
    }
    _thoat(0);
  }

  @override
  Future<(PhaCai, String?)> trangThai() async => (PhaCai.dangCho, null);

  @override
  Future<void> huy() async {
    _huy = true;
    _dangDung?.close(force: true);
  }

  String get _goc => _mt['SystemRoot'] ?? r'C:\Windows';

  /// Mở bằng trình duyệt mặc định. Chỉ nhận https để không thành đường chạy lệnh tuỳ ý.
  @override
  Future<void> moTrang(String url) async {
    if (Uri.parse(url).scheme != 'https') throw PlatformException(code: 'url');
    await _chay('$_goc\\System32\\rundll32.exe', ['url.dll,FileProtocolHandler', url]);
  }

  /// Ghi tệp JSON vào thư mục Tải xuống (không có thì thư mục người dùng) rồi mở Explorer chỉ đúng tệp.
  @override
  Future<void> chiaSe(String vanBan) async {
    var d = _noiXuat;
    if (d == null) {
      final nha = _mt['USERPROFILE'];
      if (nha == null || nha.isEmpty) throw PlatformException(code: 'xuat');
      d = Directory('$nha\\Downloads');
      if (!d.existsSync()) d = Directory(nha);
    }
    final luc = DateTime.now().toIso8601String().substring(0, 19).replaceAll(RegExp('[-:]'), '').replaceFirst('T', '-');
    final f = File('${d.path}${Platform.pathSeparator}$tenApp-du-lieu-$luc.json');
    await f.writeAsString(vanBan, flush: true);
    await _chay('$_goc\\explorer.exe', ['/select,', f.path]);
  }

  static Future<void> _chayTachRoi(String tep, List<String> ts) async {
    await Process.start(tep, ts, mode: ProcessStartMode.detached);
  }
}
