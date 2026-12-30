import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

void main() {
  group('KhoLuu', () {
    test('chưa có dữ liệu thì trả mặc định', () {
      final k = KhoLuu(noi: NoiLuuBoNho(), tienTo: 'g', phienBan: 1, macDinh: {'a': 1});
      expect(k.doc(), {'a': 1});
    });

    test('ghi rồi đọc lại', () async {
      final n = NoiLuuBoNho();
      final k = KhoLuu(noi: n, tienTo: 'g', phienBan: 1);
      await k.ghi({'x': 'y', 'n': 3});
      expect(KhoLuu(noi: n, tienTo: 'g', phienBan: 1).doc(), {'x': 'y', 'n': 3});
    });

    test('di trú nhiều bước', () async {
      final n = NoiLuuBoNho()..du['g.du-lieu'] = jsonEncode({'v': 1, 'du': {'diem': 5}});
      final k = KhoLuu(noi: n, tienTo: 'g', phienBan: 3, diTru: {
        1: (d) => {...d, 'sao': 0},
        2: (d) => {'diem_cao': d['diem'], 'sao': d['sao']},
      });
      expect(k.doc(), {'diem_cao': 5, 'sao': 0});
    });

    test('dữ liệu hỏng: trả mặc định và giữ bản hỏng', () {
      final n = NoiLuuBoNho()..du['g.du-lieu'] = '{hong';
      final k = KhoLuu(noi: n, tienTo: 'g', phienBan: 1, macDinh: {'a': 0});
      expect(k.doc(), {'a': 0});
      expect(n.du['g.hong'], '{hong');
    });

    test('phiên bản mới hơn app: không sập, không ghi đè bản gốc', () {
      final goc = jsonEncode({'v': 9, 'du': {'a': 1}});
      final n = NoiLuuBoNho()..du['g.du-lieu'] = goc;
      expect(KhoLuu(noi: n, tienTo: 'g', phienBan: 2).doc(), isEmpty);
      expect(n.du['g.du-lieu'], goc);
    });

    test('thiếu hàm di trú: trả mặc định', () {
      final n = NoiLuuBoNho()..du['g.du-lieu'] = jsonEncode({'v': 1, 'du': <String, Object?>{}});
      expect(KhoLuu(noi: n, tienTo: 'g', phienBan: 2).doc(), isEmpty);
    });
  });

  group('SoKyLuc', () {
    KetQuaLuot kq(int diem, int sao, int giay) => KetQuaLuot(diem: diem, sao: sao, giay: giay, luot: 10, ngay: DateTime(2026, 12, 25));

    test('cấp 0 luôn mở, cấp sau mở khi cấp trước có sao', () async {
      final s = SoKyLuc(NoiLuuBoNho(), 'g');
      expect(s.daMo(0), isTrue);
      expect(s.daMo(1), isFalse);
      await s.ghi(0, kq(10, 0, 30));
      expect(s.daMo(1), isFalse);
      await s.ghi(0, kq(20, 1, 30));
      expect(s.daMo(1), isTrue);
    });

    test('kỷ lục mới khi điểm cao hơn, hoặc bằng điểm mà nhanh hơn', () async {
      final s = SoKyLuc(NoiLuuBoNho(), 'g');
      expect(await s.ghi(0, kq(50, 2, 40)), isTrue);
      expect(await s.ghi(0, kq(40, 3, 10)), isFalse);
      expect(await s.ghi(0, kq(50, 2, 35)), isTrue);
      expect(s.tot(0)!.giay, 35);
      expect(s.sao(0), 3);
    });

    test('lượt 0 điểm không phải kỷ lục và không vào bảng', () async {
      final s = SoKyLuc(NoiLuuBoNho(), 'g');
      expect(await s.ghi(0, kq(0, 0, 5)), isFalse);
      expect(s.tot(0), isNull);
      expect(await s.ghi(0, kq(1, 0, 5)), isTrue);
    });

    test('giữ tối đa soTopMoiCap và đọc lại được', () async {
      final n = NoiLuuBoNho();
      final s = SoKyLuc(n, 'g', soTopMoiCap: 3);
      for (var i = 0; i < 5; i++) {
        await s.ghi(2, kq(i * 10, 1, 60));
      }
      final doc = SoKyLuc(n, 'g', soTopMoiCap: 3);
      expect(doc.top(2).map((e) => e.diem), [40, 30, 20]);
      expect(doc.tongSao(3), 1);
    });

    test('xoá hết', () async {
      final n = NoiLuuBoNho();
      final s = SoKyLuc(n, 'g');
      await s.ghi(0, kq(1, 1, 1));
      await s.xoaHet();
      expect(SoKyLuc(n, 'g').top(0), isEmpty);
    });
  });

  group('CaiDat', () {
    test('mặc định và lưu lại', () {
      final n = NoiLuuBoNho();
      final c = CaiDat(n, 'g');
      expect(c.amThanh, isTrue);
      expect(c.cheDoSang, CheDoSang.theoMay);
      c.amThanh = false;
      c.cheDoSang = CheDoSang.toi;
      final d = CaiDat(n, 'g');
      expect(d.amThanh, isFalse);
      expect(d.cheDoSang, CheDoSang.toi);
    });

    test('giảm chuyển động làm thời lượng bằng 0', () {
      final c = CaiDat(NoiLuuBoNho(), 'g')..giamChuyenDong = true;
      expect(c.thoiLuong(const Duration(milliseconds: 300)), Duration.zero);
    });
  });

  test('dinhDangGiay', () {
    expect(dinhDangGiay(0), '0:00');
    expect(dinhDangGiay(75), '1:15');
  });
}
