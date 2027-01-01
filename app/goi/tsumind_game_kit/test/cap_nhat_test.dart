import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart' show DartEd25519;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

final _ed = DartEd25519();
final _bay = DateTime.utc(2026, 12, 30, 12);

String _b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');

/// Khoá thử + hàm ký đúng định dạng của bản kê (header..chữ ký tách).
class _Khoa {
  _Khoa(this.kid, this.cap, this.cong);
  final String kid;
  final SimpleKeyPair cap;
  final String cong;

  static Future<_Khoa> moi(String kid) async {
    final k = await _ed.newKeyPair();
    return _Khoa(kid, k, _b64((await k.extractPublicKey()).bytes));
  }

  Map<String, String> get ds => {kid: cong};

  Future<String> ky(Uint8List nd) async {
    final dau = _b64(utf8.encode(jsonEncode({'alg': 'EdDSA', 'kid': kid})));
    final s = await _ed.sign(ascii.encode('$dau.${_b64(nd)}'), keyPair: cap);
    return '$dau..${_b64(s.bytes)}';
  }
}

Uint8List _banKe({String? latest, Object? min, DateTime? ra, DateTime? het, String sp = 'chu-chim-vo-canh', bool khongNenTang = false}) {
  final r = ra ?? _bay.subtract(const Duration(hours: 2));
  final h = het ?? r.add(const Duration(days: 7));
  return utf8.encode(
    jsonEncode({
      'v': 1,
      'issued_at': r.millisecondsSinceEpoch ~/ 1000,
      'expires_at': h.millisecondsSinceEpoch ~/ 1000,
      'products': {
        sp: {
          'channels': {
            'github': {
              'latest': latest ?? '1.1.1',
              'min': ?min,
              if (!khongNenTang)
                'platforms': {
                  'android': {'latest': latest ?? '1.1.1', 'min': ?min},
                },
            },
          },
        },
      },
    }),
  );
}

class _Nguon implements NguonBanKe {
  _Nguon(this.khoa);
  final _Khoa khoa;
  Uint8List? nd;
  bool loi = false;
  @override
  Future<BanKeChuaKiem> tai() async {
    if (loi || nd == null) throw Exception('mất mạng');
    return (noiDung: nd!, chuKy: await khoa.ky(nd!));
  }
}

class _KhoCham extends NoiLuuBoNho {
  _KhoCham(this.xuong);
  final Future<void> xuong;
  @override
  Future<void> choGhi() => xuong;
}

class _May implements MayCai {
  List<String> ky = const ['aa'];
  bool loiKy = false, duocCai = true;
  String? abiMay = 'arm64-v8a';
  Object? loiTai;
  Completer<void>? choTai;
  final goi = <String>[];
  (PhaCai, String?) tt = (PhaCai.dangCho, null);

  @override
  Future<List<String>> chuKyGoi() async => loiKy ? throw PlatformException(code: 'x') : ky;
  @override
  Future<String?> abi() async => abiMay;
  @override
  Future<bool> duocCaiGoi() async => duocCai;
  @override
  Future<void> moCaiDatNguon() async => goi.add('moCaiDatNguon');
  @override
  Future<void> xinThongBao() async => goi.add('xinThongBao');
  @override
  Future<void> tai({required String url, required int byte, required String sha256}) async {
    goi.add('tai $url');
    await choTai?.future;
    if (loiTai != null) throw loiTai!;
  }

  @override
  Future<(int, int)> tienDo() async => (1, 2);
  @override
  Future<void> cai() async => goi.add('cai');
  @override
  Future<(PhaCai, String?)> trangThai() async => tt;
  @override
  Future<void> huy() async {
    goi.add('huy');
    choTai?.completeError(PlatformException(code: 'huy'));
    choTai = null;
  }
  @override
  Future<void> moTrang(String url) async => goi.add('moTrang $url');
  @override
  Future<void> chiaSe(String vanBan) async => goi.add('chiaSe');
}

void main() {
  late _Khoa khoa;
  setUp(() async => khoa = await _Khoa.moi('tsu-versions-thu'));

  CongCapNhat tao({
    required _Nguon nguon,
    required NoiLuu kho,
    _May? may,
    String phienBan = '1.1.0',
    String vanTay = '',
    Map<String, String> khoaCN = const {},
    TaiMoTa? taiMoTa,
    DateTime Function()? bayGio, Duration Function()? dongHo,
  }) => CongCapNhat(
    sanPham: 'chu-chim-vo-canh',
    phienBan: phienBan,
    kho: kho,
    may: may ?? _May(),
    nguon: nguon,
    khoa: khoa.ds,
    khoaCapNhat: khoaCN,
    taiMoTa: taiMoTa,
    bayGio: bayGio ?? () => _bay, dongHo: dongHo,
    vanTayChinhThuc: vanTay,
  );

  group('Bản kê', () {
    test('chữ ký đúng ⇒ đọc được latest của nền tảng android', () async {
      final nd = _banKe();
      final b = await BanKe.kiem(nd, await khoa.ky(nd), bayGio: _bay, khoa: khoa.ds);
      expect(b.moiNhat(sanPham: 'chu-chim-vo-canh', kenh: 'github', nenTang: 'android')?.chu, '1.1.1');
      expect(b.moiNhat(sanPham: 'khong-co', kenh: 'github', nenTang: 'android'), isNull);
    });

    test('chỉ khoá nền tảng của mình: android không theo latest chung của kênh', () async {
      final nd = utf8.encode(
        jsonEncode({
          'v': 1,
          'issued_at': _bay.millisecondsSinceEpoch ~/ 1000 - 60,
          'expires_at': _bay.millisecondsSinceEpoch ~/ 1000 + 3600,
          'products': {
            'chu-chim-vo-canh': {
              'channels': {
                'github': {
                  'latest': '9.9.9',
                  'platforms': {
                    'android': {'latest': '1.1.0'},
                  },
                },
              },
            },
          },
        }),
      );
      final b = await BanKe.kiem(Uint8List.fromList(nd), await khoa.ky(Uint8List.fromList(nd)), bayGio: _bay, khoa: khoa.ds);
      expect(b.moiNhat(sanPham: 'chu-chim-vo-canh', kenh: 'github', nenTang: 'android')?.chu, '1.1.0');
    });

    test('sai chữ ký, khoá lạ, nội dung bị sửa, hết hạn, sống quá 7 ngày ⇒ từ chối', () async {
      final nd = _banKe();
      final ky = await khoa.ky(nd);
      final khac = await _Khoa.moi('tsu-versions-thu');
      await expectLater(BanKe.kiem(nd, await khac.ky(nd), bayGio: _bay, khoa: khoa.ds), throwsA(isA<LoiBanKe>()));
      await expectLater(BanKe.kiem(nd, ky, bayGio: _bay, khoa: {'kid-khac': khoa.cong}), throwsA(isA<LoiBanKe>()));
      await expectLater(BanKe.kiem(_banKe(latest: '9.9.9'), ky, bayGio: _bay, khoa: khoa.ds), throwsA(isA<LoiBanKe>()));
      final cu = _banKe(ra: _bay.subtract(const Duration(days: 9)));
      await expectLater(BanKe.kiem(cu, await khoa.ky(cu), bayGio: _bay, khoa: khoa.ds), throwsA(isA<LoiBanKe>()));
      final dai = _banKe(ra: _bay.subtract(const Duration(hours: 1)), het: _bay.add(const Duration(days: 30)));
      await expectLater(BanKe.kiem(dai, await khoa.ky(dai), bayGio: _bay, khoa: khoa.ds), throwsA(isA<LoiBanKe>()));
      await expectLater(BanKe.kiem(nd, ky, bayGio: _bay, khoa: const {}), throwsA(isA<LoiBanKe>()));
    });
  });

  group('Cổng', () {
    test('có bản mới hơn ⇒ khoá; bằng hoặc thấp hơn ⇒ không khoá', () async {
      final n = _Nguon(khoa)..nd = _banKe(latest: '1.1.1');
      final c = tao(nguon: n, kho: NoiLuuBoNho());
      await c.kiem();
      expect(c.daKhoa, isTrue);
      expect(c.canLen?.chu, '1.1.1');
      n.nd = _banKe(latest: '1.1.0'); // máy chủ hạ latest (nâng nhầm) ⇒ lượt sau tự mở khoá
      await c.kiem();
      expect(c.daKhoa, isFalse);
    });

    test('mất mạng thì dùng bản kê đệm; bản kê cũ phát lại bị bỏ', () async {
      final kho = NoiLuuBoNho();
      final n = _Nguon(khoa)..nd = _banKe(latest: '1.1.1');
      await tao(nguon: n, kho: kho).kiem();
      final c2 = tao(nguon: n..loi = true, kho: kho);
      await c2.kiem();
      expect(c2.canLen?.chu, '1.1.1', reason: 'đệm vẫn còn hạn');

      // phát lại bản kê cũ hơn đệm (nói latest thấp) không mở khoá được
      final c3 = tao(nguon: n..loi = false..nd = _banKe(latest: '1.1.0', ra: _bay.subtract(const Duration(hours: 20))), kho: kho);
      await c3.kiem();
      expect(c3.canLen?.chu, '1.1.1');
    });

    test('phiên bản sai khuôn (bản tự dựng) ⇒ cổng không áp dụng, không gọi mạng', () async {
      final n = _Nguon(khoa)..nd = _banKe();
      final c = tao(nguon: n, kho: NoiLuuBoNho(), phienBan: '1.1.0+7');
      await c.kiem();
      expect(c.hieuLuc, isFalse);
      expect(c.daKhoa, isFalse);
    });

    test('chứng thư ký: khớp vân tay ghim ⇒ không modal; khác, rỗng, lỗi đọc ⇒ "Phiên bản không chính thức"; không ghim ⇒ không kiểm', () async {
      final n = _Nguon(khoa)..nd = _banKe(latest: '1.1.0');
      Future<bool> khongCT(_May m, String vt) async {
        final c = tao(nguon: n, kho: NoiLuuBoNho(), may: m, vanTay: vt);
        await c.kiem();
        return c.khongChinhThuc;
      }

      expect(await khongCT(_May()..ky = ['AABB'], 'AA:BB'), isFalse);
      expect(await khongCT(_May()..ky = ['cc'], 'aabb'), isTrue);
      expect(await khongCT(_May()..ky = ['aabb', 'cc'], 'aabb'), isTrue, reason: 'mọi chứng thư phải khớp');
      expect(await khongCT(_May()..ky = const [], 'aabb'), isTrue);
      expect(await khongCT(_May()..loiKy = true, 'aabb'), isTrue, reason: 'không đọc được chữ ký ⇒ đóng an toàn');
      expect(await khongCT(_May()..ky = ['cc'], ''), isFalse, reason: 'bản dựng thử không ghim vân tay');
    });
  });

  group('Mô tả gói', () {
    Future<(Uint8List, String)> mo(Map<String, Object?> p) async {
      final nd = Uint8List.fromList(utf8.encode(jsonEncode(p)));
      return (nd, await khoa.ky(nd));
    }

    Map<String, Object?> tot({String v = '1.1.1', String abi = 'arm64-v8a'}) => {
      'v': 1,
      'product': 'chu-chim-vo-canh',
      'platform': 'android',
      'arch': abi,
      'version': v,
      'asset': 'tsumind-chu-chim-vo-canh-$v-$abi.apk',
      'size': 8000000,
      'sha256': 'a' * 64,
    };

    Future<MoTaGoi> kiem(Map<String, Object?> p, {Map<String, String>? k, String latest = '1.1.1'}) async {
      final (nd, ky) = await mo(p);
      return MoTaGoi.kiem(
        nd,
        ky,
        khoa: k ?? khoa.ds,
        sanPham: 'chu-chim-vo-canh',
        abi: 'arm64-v8a',
        moiNhat: PhienBan.thu(latest)!,
        dangChay: PhienBan.thu('1.1.0')!,
      );
    }

    test('hợp lệ', () async => expect((await kiem(tot())).byte, 8000000));

    test('khoá updater rỗng ⇒ đóng an toàn, không bao giờ bỏ qua chữ ký', () async {
      await expectLater(kiem(tot(), k: const {}), throwsA(isA<LoiBanKe>()));
    });

    test('chặn hạ cấp, sai sản phẩm/ABI, tên gói lạ, dung lượng vô lý', () async {
      await expectLater(kiem(tot(v: '1.0.9')), throwsA(isA<LoiBanKe>()), reason: 'phát lại mô tả hợp lệ của bản cũ');
      await expectLater(kiem(tot(v: '1.1.0'), latest: '1.1.0'), throwsA(isA<LoiBanKe>()), reason: 'không mới hơn bản đang chạy');
      await expectLater(kiem(tot(abi: 'armeabi-v7a')), throwsA(isA<LoiBanKe>()));
      await expectLater(kiem({...tot(), 'product': 'game-khac'}), throwsA(isA<LoiBanKe>()));
      await expectLater(kiem({...tot(), 'asset': 'tsumind-chu-chim-vo-canh-1.1.1-arm64-v8a.apk/../x'}), throwsA(isA<LoiBanKe>()));
      await expectLater(kiem({...tot(), 'size': 21 * 1024 * 1024}), throwsA(isA<LoiBanKe>()));
      await expectLater(kiem({...tot(), 'sha256': 'XYZ'}), throwsA(isA<LoiBanKe>()));
    });

    test('luồng "Cập nhật ngay": kiểm mô tả ⇒ tải đúng URL trên game.tsumind.com ⇒ cài', () async {
      final may = _May();
      final n = _Nguon(khoa)..nd = _banKe();
      final (nd, ky) = await mo(tot());
      final yeuCau = <Uri>[];
      final c = tao(
        nguon: n,
        kho: NoiLuuBoNho(),
        may: may,
        khoaCN: khoa.ds,
        taiMoTa: (u) async {
          yeuCau.add(u);
          return u.path.endsWith('.sig') ? (noiDung: Uint8List.fromList(ascii.encode(ky)), chuKy: '') : (noiDung: nd, chuKy: '');
        },
      );
      await c.kiem();
      await c.capNhatNgay();
      expect(yeuCau.first.toString(), 'https://game.tsumind.com/tai/tsumind-chu-chim-vo-canh_1.1.1_update-android-arm64-v8a.json');
      expect(may.goi, containsAllInOrder(['tai https://game.tsumind.com/tai/tsumind-chu-chim-vo-canh-1.1.1-arm64-v8a.apk', 'cai']));
      expect(c.buoc, BuocCapNhat.dangCai);
    });

    test('chưa cho phép cài từ nguồn này ⇒ mở cài đặt, chưa tải; tệp tải sai SHA ⇒ về modal có lỗi', () async {
      final n = _Nguon(khoa)..nd = _banKe();
      final may = _May()..duocCai = false;
      final c = tao(nguon: n, kho: NoiLuuBoNho(), may: may, khoaCN: khoa.ds);
      await c.kiem();
      await c.capNhatNgay();
      expect(c.buoc, BuocCapNhat.canQuyenCai);
      expect(may.goi, ['moCaiDatNguon']);

      final (nd, ky) = await mo(tot());
      final may2 = _May()..loiTai = PlatformException(code: 'sha256');
      final c2 = tao(
        nguon: n,
        kho: NoiLuuBoNho(),
        may: may2,
        khoaCN: khoa.ds,
        taiMoTa: (u) async => (noiDung: u.path.endsWith('.sig') ? Uint8List.fromList(ascii.encode(ky)) : nd, chuKy: ''),
      );
      await c2.kiem();
      await c2.capNhatNgay();
      expect(c2.buoc, BuocCapNhat.loi);
      expect(c2.loi, contains('không khớp'));
      expect(may2.goi.where((g) => g == 'cai'), isEmpty);
    });

    test('khoá updater chưa ghim ⇒ nút chính là Tải thủ công, không cài một chạm', () async {
      final n = _Nguon(khoa)..nd = _banKe();
      final may = _May();
      final c = tao(nguon: n, kho: NoiLuuBoNho(), may: may);
      await c.kiem();
      expect(c.coTheCaiMotCham, isFalse);
      await c.capNhatNgay();
      expect(may.goi, isEmpty);
      await c.taiThuCong();
      expect(may.goi.single, 'moTrang https://game.tsumind.com/chu-chim-vo-canh/');
    });
  });

  // update_gate.silent_test: sáu ca của APP_INTEGRITY.md mục 2.7 cho luồng cập nhật một chạm
  group('Cập nhật một chạm (mục 2.7)', () {
    Map<String, Object?> goi({String v = '1.1.1'}) => {
      'v': 1,
      'product': 'chu-chim-vo-canh',
      'platform': 'android',
      'arch': 'arm64-v8a',
      'version': v,
      'asset': 'tsumind-chu-chim-vo-canh-$v-arm64-v8a.apk',
      'size': 8000000,
      'sha256': 'b' * 64,
    };

    Future<(CongCapNhat, _May)> dung({Map<String, Object?>? mota, _Khoa? khoaKy, String latest = '1.1.1', Object? loiTai}) async {
      final nd = Uint8List.fromList(utf8.encode(jsonEncode(mota ?? goi())));
      final ky = await (khoaKy ?? khoa).ky(nd);
      final may = _May()..loiTai = loiTai;
      final n = _Nguon(khoa)..nd = _banKe(latest: latest);
      final c = tao(
        nguon: n,
        kho: NoiLuuBoNho(),
        may: may,
        khoaCN: khoa.ds,
        taiMoTa: (u) async => (noiDung: u.path.endsWith('.sig') ? Uint8List.fromList(ascii.encode(ky)) : nd, chuKy: ''),
      );
      await c.kiem();
      return (c, may);
    }

    test('(a) gói hợp lệ ⇒ tải + cài; bản mới cài xong thì cổng đóng khi app khởi động lại (bản đang chạy bằng latest)', () async {
      final (c, may) = await dung();
      await c.capNhatNgay();
      expect(may.goi.last, 'cai');
      c.dispose();
      // sau khởi động lại ở 1.1.1: cùng bản kê, không còn gì để khoá
      final n = _Nguon(khoa)..nd = _banKe();
      final moi = tao(nguon: n, kho: NoiLuuBoNho(), phienBan: '1.1.1');
      await moi.kiem();
      expect(moi.daKhoa, isFalse);
    });

    test('(b) SHA-256 sai ⇒ dừng, không cài, bản cũ vẫn chạy được (modal có lỗi)', () async {
      final (c, may) = await dung(loiTai: PlatformException(code: 'sha256'));
      await c.capNhatNgay();
      expect(c.buoc, BuocCapNhat.loi);
      expect(may.goi.contains('cai'), isFalse);
    });

    test('(c) chữ ký mô tả gói sai (khoá khác) ⇒ dừng, không tải APK', () async {
      final (c, may) = await dung(khoaKy: await _Khoa.moi('tsu-versions-thu'));
      await c.capNhatNgay();
      expect(c.buoc, BuocCapNhat.loi);
      expect(may.goi.where((g) => g.startsWith('tai')), isEmpty);
    });

    test('(d) phiên bản trong gói ≤ bản đang chạy ⇒ dừng', () async {
      final (c, may) = await dung(mota: goi(v: '1.1.0'));
      await c.capNhatNgay();
      expect(c.buoc, BuocCapNhat.loi);
      expect(may.goi.where((g) => g.startsWith('tai')), isEmpty);
    });

    test('(e) huỷ giữa chừng ⇒ về modal khoá, không gọi cài; bấm lại thử được', () async {
      final (c, may) = await dung(loiTai: PlatformException(code: 'huy'));
      await c.capNhatNgay();
      expect(c.buoc, BuocCapNhat.loi);
      expect(c.daKhoa, isTrue);
      expect(may.goi.contains('cai'), isFalse);
      may.loiTai = null;
      await c.capNhatNgay();
      expect(may.goi.last, 'cai');
    });

    testWidgets('đang tải: có nút Huỷ tải; bấm thì về modal khoá, không báo lỗi, không cài', (t) async {
      late CongCapNhat c;
      late _May may;
      await t.runAsync(() async {
        (c, may) = await dung();
        may.choTai = Completer<void>();
        unawaited(c.capNhatNgay());
        while (c.buoc != BuocCapNhat.dangTai) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
      });
      await t.pumpWidget(MaterialApp(home: ListenableBuilder(listenable: c, builder: (_, _) => ManKhoa(cong: c))));
      await t.runAsync(() async {
        await t.tap(find.text('Huỷ tải'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await t.pump();
      expect(c.buoc, BuocCapNhat.roi);
      expect(c.loi, isNull);
      expect(c.daKhoa, isTrue);
      expect(may.goi, contains('huy'));
      expect(may.goi, isNot(contains('cai')));
      expect(find.text('Huỷ tải'), findsNothing);
      expect(find.text('Cập nhật ngay'), findsOneWidget);
    });

    test('Windows: theo kênh `windows`, tải bộ cài x64; kênh `github` của bản Android không khoá bản Windows', () async {
      Uint8List banKe(Map<String, String> kenh) => utf8.encode(
        jsonEncode({
          'v': 1,
          'issued_at': _bay.millisecondsSinceEpoch ~/ 1000 - 60,
          'expires_at': _bay.millisecondsSinceEpoch ~/ 1000 + 3600,
          'products': {
            'chu-chim-vo-canh': {
              'channels': {
                for (final k in kenh.entries) k.key: {'latest': k.value},
              },
            },
          },
        }),
      );
      final nd = utf8.encode(jsonEncode({...goi(v: '1.2.1'), 'platform': 'windows', 'arch': 'x64', 'asset': 'tsumind-chu-chim-vo-canh_1.2.1_windows-x64-setup.exe'}));
      final ky = await khoa.ky(nd);
      final may = _May()..abiMay = 'x64';
      final n = _Nguon(khoa)..nd = banKe({'github': '9.9.9', 'windows': '1.2.0'});
      final c = CongCapNhat(
        sanPham: 'chu-chim-vo-canh',
        phienBan: '1.2.0',
        kho: NoiLuuBoNho(),
        may: may,
        nguon: n,
        khoa: khoa.ds,
        khoaCapNhat: khoa.ds,
        bayGio: () => _bay,
        vanTayChinhThuc: '',
        kenh: 'windows',
        nenTang: 'windows',
        taiMoTa: (u) async {
          expect(u.path, startsWith('/tai/tsumind-chu-chim-vo-canh_1.2.1_update-windows-x64.json'));
          return (noiDung: u.path.endsWith('.sig') ? ascii.encode(ky) : nd, chuKy: '');
        },
      );
      await c.kiem();
      expect(c.daKhoa, isFalse);
      n.nd = banKe({'github': '1.1.1', 'windows': '1.2.1'});
      await c.kiem();
      expect(c.canLen?.chu, '1.2.1');
      await c.capNhatNgay();
      expect(may.goi, containsAllInOrder(['tai https://game.tsumind.com/tai/tsumind-chu-chim-vo-canh_1.2.1_windows-x64-setup.exe', 'cai']));
    });

    test('(f) mô tả gói ký đúng nhưng version ≠ latest của bản kê ⇒ dừng', () async {
      final (c, may) = await dung(mota: goi(v: '1.2.0'));
      await c.capNhatNgay();
      expect(c.buoc, BuocCapNhat.loi);
      expect(may.goi.where((g) => g.startsWith('tai')), isEmpty);
    });
  });

  group('Modal khoá', () {
    Future<void> dung(WidgetTester t, CongCapNhat c, {bool phu = false}) async {
      await t.pumpWidget(
        MaterialApp(
          home: const SizedBox(),
          builder: (ctx, child) => LopCongCapNhat(cong: c, child: const Text('GAME DANG CHOI')),
        ),
      );
      await t.pump();
    }

    // update_gate.no_skip_test: có bản mới ⇒ khoá, không có nút bỏ qua, game bị gỡ khỏi cây
    testWidgets('có bản mới: khoá, không có nút bỏ qua, đúng câu chữ, game bị gỡ khỏi cây', (t) async {
      final n = _Nguon(khoa)..nd = _banKe();
      final c = tao(nguon: n, kho: NoiLuuBoNho(), khoaCN: khoa.ds);
      await c.kiem();
      await dung(t, c);
      expect(find.text('GAME DANG CHOI'), findsNothing);
      expect(find.text('Cần cập nhật ứng dụng'), findsOneWidget);
      expect(find.text('Đã có phiên bản 1.1.1. Để bảo vệ an toàn cho bạn và hệ thống, phiên bản 1.1.0 không còn được sử dụng. Vui lòng cập nhật lên phiên bản mới nhất.'), findsOneWidget);
      expect(find.text('Cập nhật ngay'), findsOneWidget);
      expect(find.text('Xuất dữ liệu'), findsOneWidget);
      expect(find.byType(IconButton), findsNothing);
      for (final bo in ['Bỏ qua', 'Để sau', 'Đóng', 'Nhắc lại sau']) {
        expect(find.text(bo), findsNothing);
      }
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.byType(OutlinedButton), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    });

    // Hoãn khoá khi đang giữa ván (ADR-0006). [ban] là trạng thái màn chơi báo.
    Future<(CongCapNhat, ValueNotifier<bool>)> dungVan(
      WidgetTester t,
      _Nguon n, {
      required bool ban,
      _May? may,
      String vanTay = '',
      DateTime Function()? gio,
      Duration Function()? dongHo,
      NoiLuu? kho,
      Future<void> Function()? ghi,
    }) async {
      final c = tao(nguon: n, kho: kho ?? NoiLuuBoNho(), may: may, vanTay: vanTay, bayGio: gio, dongHo: dongHo);
      final v = ValueNotifier(ban);
      addTearDown(v.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: const SizedBox(),
          builder: (ctx, child) => LopCongCapNhat(
            cong: c,
            child: ValueListenableBuilder(valueListenable: v, builder: (_, b, _) => GiuVan(ban: b, ghi: ghi, child: const Text('GAME DANG CHOI'))),
          ),
        ),
      );
      await t.pumpAndSettle();
      return (c, v);
    }

    testWidgets('đang giữa ván: chưa khoá; hết ván là khoá ngay, báo bận lại không mở được', (t) async {
      final n = _Nguon(khoa)..nd = _banKe(latest: '1.1.0');
      final (c, v) = await dungVan(t, n, ban: true);
      n.nd = _banKe(ra: _bay.subtract(const Duration(hours: 1)));
      await c.kiem();
      await t.pumpAndSettle();
      expect(c.canLen?.chu, '1.1.1');
      expect(c.dangHoan, isTrue);
      expect(find.text('GAME DANG CHOI'), findsOneWidget);
      v.value = false;
      await t.pumpAndSettle();
      expect(find.text('GAME DANG CHOI'), findsNothing);
      expect(find.text('Cần cập nhật ứng dụng'), findsOneWidget);
      c.datBan(Object(), true);
      expect(c.daKhoa, isTrue);
    });

    testWidgets('chơi mãi không hết ván: quá hạn hoãn vẫn khoá', (t) async {
      final n = _Nguon(khoa)..nd = _banKe(latest: '1.1.0');
      final (c, _) = await dungVan(t, n, ban: true);
      n.nd = _banKe(ra: _bay.subtract(const Duration(hours: 1)));
      await c.kiem();
      await t.pump(c.hoanToiDa - const Duration(seconds: 1));
      expect(c.daKhoa, isFalse);
      await t.pump(const Duration(seconds: 2));
      await t.pump();
      expect(find.text('Cần cập nhật ứng dụng'), findsOneWidget);
    });

    Uint8List moi({Object? min, String? latest}) => _banKe(ra: _bay.subtract(const Duration(hours: 1)), min: min, latest: latest);
    _Nguon cu() => _Nguon(khoa)..nd = _banKe(latest: '1.1.0');

    testWidgets('quay lại từ nền sau hạn hoãn: khoá theo đồng hồ máy, lùi giờ máy không kéo dài được', (t) async {
      var gio = _bay;
      var may = const Duration(hours: 5);
      final n = cu();
      final (c, _) = await dungVan(t, n, ban: true, gio: () => gio, dongHo: () => may);
      n.nd = moi();
      await c.kiem();
      gio = gio.subtract(const Duration(minutes: 30));
      may += const Duration(minutes: 9);
      c.khiQuayLai();
      await t.pump();
      expect(c.daKhoa, isFalse);
      may += const Duration(minutes: 2);
      c.khiQuayLai();
      await t.pump();
      await t.pump();
      expect(find.text('Cần cập nhật ứng dụng'), findsOneWidget);
    });

    testWidgets('có thêm bản mới hơn nữa: giữ hạn 10 phút cũ', (t) async {
      var may = Duration.zero;
      final n = cu();
      final (c, _) = await dungVan(t, n, ban: true, dongHo: () => may);
      n.nd = moi();
      await c.kiem();
      may = const Duration(minutes: 6);
      n.nd = moi(latest: '1.1.2');
      await c.kiem();
      expect(c.canLen?.chu, '1.1.2');
      expect(c.daKhoa, isFalse);
      may = const Duration(minutes: 11);
      c.khiQuayLai();
      await t.pump();
      await t.pump();
      expect(c.daKhoa, isTrue);
    });

    testWidgets('bản đang chạy thấp hơn min: không hoãn, ghi ván dở rồi khoá', (t) async {
      var daGhi = 0;
      final n = cu();
      final (c, _) = await dungVan(t, n, ban: true, ghi: () async => daGhi++);
      n.nd = moi(min: '1.1.1');
      await c.kiem();
      await t.pumpAndSettle();
      expect(daGhi, 1);
      expect(find.text('Cần cập nhật ứng dụng'), findsOneWidget);
    });

    testWidgets('đang hoãn mà min được nâng: khoá, không chờ hết ván', (t) async {
      final n = cu();
      final (c, _) = await dungVan(t, n, ban: true);
      n.nd = moi(min: '1.1.0');
      await c.kiem();
      await t.pump();
      expect(c.dangHoan, isTrue);
      n.nd = moi(min: '1.1.1');
      await c.kiem();
      await t.pumpAndSettle();
      expect(c.daKhoa, isTrue);
    });

    testWidgets('min sai kiểu: bỏ qua, vẫn hoãn', (t) async {
      final n = cu();
      final (c, _) = await dungVan(t, n, ban: true);
      n.nd = moi(min: 7);
      await c.kiem();
      await t.pump();
      expect(c.dangHoan, isTrue);
      c.dung();
    });

    testWidgets('hết hạn: ghi xong xuống máy rồi mới khoá, lúc chờ không chạm được', (t) async {
      var may = Duration.zero;
      final ghi = Completer<void>(), xuong = Completer<void>();
      final n = cu();
      final (c, _) = await dungVan(t, n, ban: true, dongHo: () => may, ghi: () => ghi.future, kho: _KhoCham(xuong.future));
      n.nd = moi();
      await c.kiem();
      may = const Duration(minutes: 10);
      c.khiQuayLai();
      await t.pump(const Duration(seconds: 1));
      expect(c.daKhoa, isFalse);
      expect(c.dangGhi, isTrue);
      expect(t.widget<AbsorbPointer>(find.ancestor(of: find.byType(GiuVan), matching: find.byType(AbsorbPointer)).first).absorbing, isTrue);
      ghi.complete();
      await t.pump(const Duration(seconds: 1));
      expect(c.daKhoa, isFalse, reason: 'kho chưa xuống máy');
      xuong.complete();
      await t.pump();
      await t.pump();
      expect(find.text('Cần cập nhật ứng dụng'), findsOneWidget);
    });

    testWidgets('hết ván: cũng chờ kho ghi xong; quá 3 giây thì vẫn khoá', (t) async {
      final n = cu();
      final (c, v) = await dungVan(t, n, ban: true, kho: _KhoCham(Completer<void>().future));
      n.nd = moi();
      await c.kiem();
      v.value = false;
      await t.pump();
      await t.pump(const Duration(milliseconds: 2900));
      expect(c.daKhoa, isFalse);
      await t.pump(const Duration(milliseconds: 200));
      await t.pump();
      expect(find.text('Cần cập nhật ứng dụng'), findsOneWidget);
    });

    testWidgets('ghi ván dở bị lỗi: vẫn khoá', (t) async {
      final n = cu();
      final (c, _) = await dungVan(t, n, ban: true, ghi: () async => throw StateError('đầy bộ nhớ'));
      n.nd = moi(min: '1.1.1');
      await c.kiem();
      await t.pumpAndSettle();
      expect(c.daKhoa, isTrue);
    });

    testWidgets('đang hoãn: ván mới không được tính, hết ván cũ là khoá', (t) async {
      final n = cu();
      final (c, v) = await dungVan(t, n, ban: true);
      n.nd = moi();
      await c.kiem();
      c.datBan(Object(), true);
      v.value = false;
      await t.pumpAndSettle();
      expect(c.daKhoa, isTrue);
    });

    test('đồng hồ máy chạy tới, không lùi', () async {
      final a = dongHoMay();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(dongHoMay() - a, greaterThanOrEqualTo(const Duration(milliseconds: 15)));
    });

    testWidgets('rời màn chơi (màn bị gỡ) cũng là hết bận', (t) async {
      final n = _Nguon(khoa)..nd = _banKe(latest: '1.1.0');
      final c = tao(nguon: n, kho: NoiLuuBoNho());
      final chu = ValueNotifier(true);
      addTearDown(chu.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: const SizedBox(),
          builder: (ctx, child) => LopCongCapNhat(
            cong: c,
            child: ValueListenableBuilder(valueListenable: chu, builder: (_, co, _) => co ? const GiuVan(ban: true, child: Text('VAN')) : const Text('MAN CHINH')),
          ),
        ),
      );
      await t.pumpAndSettle();
      n.nd = _banKe(ra: _bay.subtract(const Duration(hours: 1)));
      await c.kiem();
      await t.pump();
      expect(find.text('VAN'), findsOneWidget);
      chu.value = false;
      await t.pumpAndSettle();
      expect(find.text('Cần cập nhật ứng dụng'), findsOneWidget);
    });

    testWidgets('bản không chính thức: khoá ngay dù đang giữa ván', (t) async {
      final n = _Nguon(khoa)..nd = _banKe(latest: '1.1.0');
      final may = _May()..loiKy = true;
      final (c, _) = await dungVan(t, n, ban: true, may: may, vanTay: 'aabb');
      expect(c.khongChinhThuc, isTrue);
      expect(find.text('Phiên bản không chính thức'), findsOneWidget);
    });

    testWidgets('chữ ký khác: modal "Phiên bản không chính thức" đúng câu chữ, hai nút', (t) async {
      final n = _Nguon(khoa)..nd = _banKe(latest: '1.1.0');
      final c = tao(nguon: n, kho: NoiLuuBoNho(), may: _May()..ky = ['cc'], vanTay: 'aabb');
      await c.kiem();
      await dung(t, c);
      expect(find.text('Phiên bản không chính thức'), findsOneWidget);
      expect(find.textContaining('đã bị sửa đổi hoặc không được tải từ nguồn chính thức'), findsOneWidget);
      expect(find.text('Tải bản chính thức'), findsOneWidget);
      expect(find.text('Xuất dữ liệu'), findsOneWidget);
      expect(find.text('Cập nhật ngay'), findsNothing);
    });

    testWidgets('không có bản mới, chữ ký đúng: không modal, game chạy bình thường', (t) async {
      final n = _Nguon(khoa)..nd = _banKe(latest: '1.1.0');
      final c = tao(nguon: n, kho: NoiLuuBoNho());
      await c.kiem();
      await dung(t, c);
      expect(find.text('GAME DANG CHOI'), findsOneWidget);
      expect(find.text('Cần cập nhật ứng dụng'), findsNothing);
    });

    testWidgets('Xuất dữ liệu chia sẻ dữ liệu đã lưu, không kèm bản kê đệm', (t) async {
      final may = _May();
      final kho = NoiLuuBoNho();
      await kho.ghi('abc', '1');
      final n = _Nguon(khoa)..nd = _banKe();
      final c = tao(nguon: n, kho: kho, may: may);
      await c.kiem();
      await dung(t, c);
      await t.tap(find.text('Xuất dữ liệu'));
      expect(may.goi, contains('chiaSe'));
    });
  });
}
