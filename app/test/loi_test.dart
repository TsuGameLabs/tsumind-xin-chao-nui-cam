import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:xin_chao_nui_cam/loi/van_ghep.dart';

/// Ván có hàng đợi biết trước: thay hàng đợi bằng danh sách cố định.
VanGhep vanVoi(List<int> hangDoi, [List<List<int>>? ban]) {
  final v = VanGhep(hatGiong: 1);
  if (ban != null) v.datBan(ban);
  v.hangDoi
    ..clear()
    ..addAll(hangDoi);
  return v;
}

const rong = [0, 0, 0, 0, 0];

void main() {
  test('hàng đợi 3 ô, chỉ cấp 1 hoặc 2', () {
    for (var h = 0; h < 50; h++) {
      final v = VanGhep(hatGiong: h);
      expect(v.hangDoi, hasLength(3));
      expect(v.hangDoi.every((c) => c == 1 || c == 2), isTrue);
    }
  });

  test('thả: ô rơi xuống chỗ trống thấp nhất của cột', () {
    final v = vanVoi([1, 2, 1, 2, 1]);
    v.tha(2);
    expect(v.maTran[4][2], 1);
    v.tha(2);
    expect(v.maTran[3][2], 2);
    expect(v.hangDoi, hasLength(5), reason: 'mỗi lần thả lấy một ô, bù một ô');
  });

  test('hai ô cùng cấp liền kề gộp tại ô vừa thả, cộng 2^cấp mới', () {
    final v = vanVoi([1, 2, 2], [rong, rong, rong, rong, [1, 0, 0, 0, 0]]);
    final kq = v.tha(1)!; // ô 1 rơi cạnh ô 1 ở (4,0)
    expect(v.maTran[4], [0, 2, 0, 0, 0]);
    expect(v.diem, 4);
    expect(kq.soVongGop, 1);
    expect(kq.capMoiCaoNhat, 2);
    // Khung: rơi, sau gộp (có hút), sau rơi.
    expect(kq.khung, hasLength(3));
    expect(kq.khung[1].hut, hasLength(1));
  });

  test('nhóm 3 ô vẫn chỉ thành một ô cấp kế tiếp', () {
    final v = vanVoi([1, 2, 2], [rong, rong, rong, rong, [1, 0, 1, 0, 0]]);
    v.tha(1);
    expect(v.maTran[4], [0, 2, 0, 0, 0]);
  });

  test('gộp chuỗi: rơi xong lại gộp tiếp, đích không ưu tiên ở vòng sau', () {
    // Thả 1 vào cột 1 (đáp hàng 3, trên ô 2): gộp với ô 1 ở (3,0) thành 2 tại (3,1);
    // ô 2 mới nằm trên ô 2 ở (4,1) -> gộp tiếp thành 3 ở ô thấp nhất (4,1).
    final v = vanVoi([1, 2, 2], [rong, rong, rong, [1, 0, 0, 0, 0], [3, 2, 0, 0, 0]]);
    final kq = v.tha(1)!;
    expect(kq.soVongGop, 3); // 1+1 -> 2; 2+2 -> 3; 3+3 -> 4
    expect(v.maTran[4][0] + v.maTran[4][1], 4);
    expect(v.diem, 4 + 8 + 16);
  });

  test('tạo Tượng Di Lặc: nằm lại trên bàn, không gộp tiếp, đếm số tượng', () {
    final v = vanVoi([6, 6, 1], [rong, rong, rong, [7, 0, 0, 0, 0], [6, 0, 0, 0, 0]]);
    final kq = v.tha(1)!;
    // Ô 6 vừa thả ở (4,1) gộp với (4,0) thành tượng tại (4,1); tượng cũ ở (3,0) rơi xuống (4,0).
    expect(v.maTran[4].take(2), [7, 7]); // hai tượng liền kề vẫn không gộp
    expect(v.maTran[3], rong);
    expect(v.soDiLac, 1);
    expect(v.capCaoNhat, 7);
    expect(v.diem, 128);
    expect(kq.khung.any((k) => k.diLac), isTrue);
  });

  test('sao theo số Tượng Di Lặc', () {
    expect([0, 1, 3, 4, 6, 7, 9].map(saoTheoDiLac), [0, 1, 1, 2, 2, 3, 3]);
  });

  test('cột đầy: từ chối, không đổi hàng đợi', () {
    final v = vanVoi([1, 2, 1], [
      [1, 0, 0, 0, 0],
      [2, 0, 0, 0, 0],
      [1, 0, 0, 0, 0],
      [2, 0, 0, 0, 0],
      [1, 0, 0, 0, 0],
    ]);
    expect(v.tha(0), isNull);
    expect(v.hangDoi, [1, 2, 1]);
  });

  test('đầy bàn là hết ván', () {
    final day = [
      for (var h = 0; h < 5; h++) [for (var c = 0; c < 5; c++) (h + c).isEven ? 3 : 4],
    ];
    day[0][4] = 0;
    final v = vanVoi([1, 1, 1], day);
    expect(v.het, isFalse);
    v.tha(4);
    expect(v.het, isTrue);
  });

  test('giữ: lần đầu cất ô kế tiếp, lần sau đổi', () {
    final v = vanVoi([1, 2, 1]);
    v.doiGiu();
    expect(v.giu, 1);
    expect(v.ke, 2);
    expect(v.hangDoi, hasLength(3));
    v.doiGiu();
    expect(v.giu, 2);
    expect(v.ke, 1);
  });

  test('hoàn tác: trả bàn, điểm, hàng đợi; giới hạn 3 lần', () {
    final v = vanVoi([1, 1, 2, 2, 1, 1, 2, 2], [rong, rong, rong, rong, [1, 0, 0, 0, 0]]);
    final truoc = v.maTran;
    final hd = List.of(v.hangDoi);
    v.tha(1);
    expect(v.diem, 4);
    expect(v.hoanTac(), isTrue);
    expect(v.maTran, truoc);
    expect(v.diem, 0);
    expect(v.hangDoi, hd);
    for (var i = 0; i < 5; i++) {
      v.tha(3);
      v.hoanTac();
    }
    expect(v.hoanTacCon, 0);
    v.tha(3);
    expect(v.hoanTac(), isFalse);
  });

  test('chơi ngẫu nhiên tới hết ván: luôn kết thúc, bất biến giữ đúng', () {
    for (var h = 0; h < 20; h++) {
      final v = VanGhep(hatGiong: h);
      var buoc = 0;
      while (!v.het && buoc < 5000) {
        final cot = [for (var c = 0; c < kichThuoc; c++) c].firstWhere((c) => !v.cotDay((c + buoc) % kichThuoc), orElse: () => -1);
        if (cot < 0) break;
        v.tha((cot + buoc) % kichThuoc);
        buoc++;
        // Không còn nhóm ≥ 2 cùng cấp liền kề sau mỗi lần thả.
        final m = v.maTran;
        for (var r = 0; r < kichThuoc; r++) {
          for (var c = 0; c < kichThuoc; c++) {
            if (m[r][c] == 0) continue;
            if (r + 1 < kichThuoc) expect(m[r + 1][c], isNot(0));
            if (m[r][c] == capToiDa) continue; // Tượng Di Lặc không gộp
            if (c + 1 < kichThuoc) expect(m[r][c] == m[r][c + 1], isFalse);
            if (r + 1 < kichThuoc) expect(m[r][c] == m[r + 1][c], isFalse);
          }
        }
      }
      expect(v.het, isTrue, reason: 'hạt $h');
      expect(v.diem, greaterThan(0));
    }
  });

  test('lưu và mở lại ván: khớp mọi trạng thái; dữ liệu hỏng hoặc ván đã hết thì bỏ', () {
    final v = VanGhep(hatGiong: 3);
    for (var i = 0; i < 9; i++) {
      v.tha(i % kichThuoc);
    }
    v
      ..doiGiu()
      ..hoanTac();
    final m = v.thanhMap();
    final w = VanGhep.tuMap(jsonDecode(jsonEncode(m)) as Map<String, Object?>)!;
    expect(w.thanhMap(), m);
    expect(w.ban.whereType<O>().map((o) => o.id).toSet().length, w.ban.whereType<O>().length, reason: 'mã ô không trùng');
    expect(w.tha(0) != null || w.cotDay(0), isTrue);
    expect(VanGhep.tuMap(const {}), isNull);
    expect(VanGhep.tuMap({...m, 'ban': [1, 2]}), isNull);
    expect(VanGhep.tuMap({...m, 'hang_doi': [1, 9, 1]}), isNull);
    expect(VanGhep.tuMap({...m, 'ban': [for (var i = 0; i < 25; i++) 1 + i % 2]}), isNull);
  });
}
