import 'dart:async';
import 'dart:io';

import 'package:cryptography/dart.dart' show DartSha256;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

/// Tải thật qua HTTP cục bộ và ghi tệp thật; chỉ thay bước chạy bộ cài và thoát app.
void main() {
  late Directory goc;
  late HttpServer mayChu;
  late MayCaiWindows may;
  late List<int> noiDung;
  final chay = <(String, List<String>)>[];
  final thoat = <int>[];
  Completer<void>? giua;

  String bam(List<int> b) => [for (final x in const DartSha256().hashSync(b).bytes) x.toRadixString(16).padLeft(2, '0')].join();
  String url([String ten = 'tsumind-thu_1.2.1_windows-x64-setup.exe']) => 'http://127.0.0.1:${mayChu.port}/tai/$ten';
  List<String> trongCache() => [for (final f in Directory('${goc.path}/Cache').listSync()) f.uri.pathSegments.last];
  Matcher loi(String ma) => throwsA(isA<PlatformException>().having((e) => e.code, 'code', ma));

  setUp(() async {
    goc = await Directory.systemTemp.createTemp('may_cai_windows');
    noiDung = List.generate(300000, (i) => i * 7 % 256);
    giua = null;
    chay.clear();
    thoat.clear();
    mayChu = await HttpServer.bind('127.0.0.1', 0);
    mayChu.listen((r) async {
      try {
        if (r.uri.path.endsWith('chuyen-setup.exe')) return await r.response.redirect(Uri.parse('/tai/khac'));
        r.response.bufferOutput = false;
        r.response.add(noiDung.sublist(0, 1000));
        await r.response.flush();
        await giua?.future;
        r.response.add(noiDung.sublist(1000));
        await r.response.close();
      } on Object {
        // Máy khách ngắt giữa chừng là việc cần thử.
      }
    });
    may = MayCaiWindows(
      cache: Directory('${goc.path}/Cache'),
      noiXuat: goc,
      khach: () => HttpOverrides.runWithHttpOverrides(HttpClient.new, _MangThat()),
      chay: (t, ts) async => chay.add((t, ts)),
      thoat: thoat.add,
      chiHttps: false,
    );
  });
  tearDown(() async {
    await mayChu.close(force: true);
    await goc.delete(recursive: true);
  });

  test('gói đúng ⇒ chạy bộ cài im lặng một lần rồi thoát để bộ cài mở lại', () async {
    await may.tai(url: url(), byte: noiDung.length, sha256: bam(noiDung));
    expect(await may.tienDo(), (noiDung.length, noiDung.length));
    await may.cai();
    expect(chay, hasLength(1));
    expect(chay.single.$1, endsWith('tsumind-thu_1.2.1_windows-x64-setup.exe'));
    expect(chay.single.$2, ['/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CAPNHAT=1']);
    expect(thoat, [0]);
  });

  test('SHA-256 sai, dài hơn hoặc ngắn hơn mô tả ⇒ bỏ tệp, không chạy gì', () async {
    await expectLater(may.tai(url: url(), byte: noiDung.length, sha256: 'a' * 64), loi('sha256'));
    await expectLater(may.tai(url: url(), byte: noiDung.length - 1, sha256: bam(noiDung)), loi('sha256'));
    await expectLater(may.tai(url: url(), byte: noiDung.length + 1, sha256: bam(noiDung)), loi('sha256'));
    expect(trongCache(), isEmpty);
    await expectLater(may.cai(), loi('cai'));
    expect(chay, isEmpty);
    expect(thoat, isEmpty);
  });

  test('tệp bị thay sau khi tải ⇒ không chạy, app không thoát', () async {
    await may.tai(url: url(), byte: noiDung.length, sha256: bam(noiDung));
    File('${goc.path}/Cache/${trongCache().single}').writeAsStringSync('ma la');
    await expectLater(may.cai(), loi('sha256'));
    expect(chay, isEmpty);
    expect(thoat, isEmpty);
  });

  test('huỷ giữa chừng ⇒ xoá tệp dở, tải lại được', () async {
    giua = Completer<void>();
    final t = expectLater(may.tai(url: url(), byte: noiDung.length, sha256: bam(noiDung)), throwsA(anything));
    while ((await may.tienDo()).$1 == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await may.huy();
    await t;
    giua!.complete();
    giua = null;
    expect(trongCache(), isEmpty);
    await may.tai(url: url(), byte: noiDung.length, sha256: bam(noiDung));
    expect(trongCache(), hasLength(1));
  });

  test('không theo chuyển hướng; bản thật chỉ nhận https', () async {
    await expectLater(may.tai(url: url('chuyen-setup.exe'), byte: 10, sha256: 'a' * 64), loi('http'));
    final that = MayCaiWindows(cache: Directory('${goc.path}/Cache'), chay: (t, ts) async => chay.add((t, ts)), thoat: thoat.add);
    await expectLater(that.tai(url: url(), byte: 1, sha256: 'a' * 64), loi('url'));
    await expectLater(that.moTrang('file:///C:/Windows/System32/calc.exe'), loi('url'));
    expect(chay, isEmpty);
  });

  test('tải bản mới thì dọn bộ cài cũ', () async {
    await may.tai(url: url('tsumind-thu_1.2.0_windows-x64-setup.exe'), byte: noiDung.length, sha256: bam(noiDung));
    await may.tai(url: url(), byte: noiDung.length, sha256: bam(noiDung));
    expect(trongCache(), ['tsumind-thu_1.2.1_windows-x64-setup.exe']);
  });

  test('không chạy được bộ cài ⇒ báo lỗi, app không thoát', () async {
    final hong = MayCaiWindows(
      cache: Directory('${goc.path}/Cache'),
      khach: () => HttpOverrides.runWithHttpOverrides(HttpClient.new, _MangThat()),
      chay: (t, ts) async => throw ProcessException(t, ts),
      thoat: thoat.add,
      chiHttps: false,
    );
    await hong.tai(url: url(), byte: noiDung.length, sha256: bam(noiDung));
    await expectLater(hong.cai(), loi('cai'));
    expect(thoat, isEmpty);
  });

  test('xuất dữ liệu ghi tệp JSON rồi mở Explorer chỉ đúng tệp', () async {
    await may.chiaSe('{"a":1}');
    final f = goc.listSync().whereType<File>().single;
    expect(f.readAsStringSync(), '{"a":1}');
    expect(chay.single.$1, endsWith('explorer.exe'));
    expect(chay.single.$2, ['/select,', f.path]);
  });
}

class _MangThat extends HttpOverrides {}
