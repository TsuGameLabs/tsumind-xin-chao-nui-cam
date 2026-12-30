/// Luật ghép ô Xin Chào Núi Cấm - Dart thuần, không phụ thuộc Flutter.
///
/// Giữ luật bản web (`web/game.js`): lưới 5x5, thả ô vào một cột, ô rơi xuống chỗ trống thấp nhất; mọi nhóm từ 2 ô cùng cấp
/// liền kề (trên/dưới/trái/phải) gộp thành MỘT ô cấp kế tiếp tại ô vừa thả (hoặc ô thấp nhất, trái nhất của nhóm), cộng
/// 2^cấp mới điểm, rồi các ô rơi xuống và xét gộp tiếp (chuỗi). Hàng đợi 3 ô (80% cấp 1, 20% cấp 2), ô giữ để đổi, hoàn tác.
/// Đầy lưới là hết ván. Ô cấp 7 (Tượng Di Lặc) không gộp tiếp và nằm lại trên bàn - chính nó làm ván có hồi kết.
///
/// Đã mô phỏng 40 ván mỗi kiểu (25/12/2026): thử cho Di Lặc "lên đỉnh" (rời bàn) thì chơi ngẫu nhiên kéo dài trung vị
/// ~1700 lượt, gần như vô tận - nên giữ luật bản web. Khác bản web: hoàn tác giới hạn 3 lần mỗi ván; sao tính theo số Tượng
/// Di Lặc tạo được (chơi ngẫu nhiên trung vị 2, chơi tham lam trung vị 5, cao nhất 8).
library;

import 'dart:math';

const kichThuoc = 5;
const capToiDa = 7;
const soHoanTac = 3;

int saoTheoDiLac(int n) => n >= 7 ? 3 : (n >= 4 ? 2 : (n >= 1 ? 1 : 0));

/// Tên 7 biểu tượng (giữ từ bản web).
const tenCap = ['Lúa Núi Cấm', 'Rượu Cà Na', 'Măng Mạnh Tông', 'Hồ Thanh Long', 'Hồ Thủy Liêm', 'Chùa Phật Lớn', 'Tượng Di Lặc'];

/// Một ô trên bàn. `id` giữ nguyên khi ô rơi hoặc lên cấp để giao diện làm hoạt ảnh.
class O {
  const O(this.id, this.cap);
  final int id;
  final int cap;

  @override
  bool operator ==(Object other) => other is O && other.id == id && other.cap == cap;

  @override
  int get hashCode => Object.hash(id, cap);
}

typedef Ban = List<O?>; // chỉ số = hàng * kichThuoc + cột, hàng 0 ở trên

int chiSo(int hang, int cot) => hang * kichThuoc + cot;

/// Một khung trong chuỗi diễn biến của một lần thả.
class Khung {
  const Khung({required this.ban, this.hut = const {}, this.diemCong = 0, this.diLac = false});

  final Ban ban;

  /// Ô bị gộp: id -> chỉ số ô đích (giao diện kéo ô về đích rồi mờ đi).
  final Map<int, int> hut;
  final int diemCong;

  /// Khung này vừa tạo ra Tượng Di Lặc.
  final bool diLac;
}

class KetQuaTha {
  const KetQuaTha({required this.khung, required this.soVongGop, required this.capMoiCaoNhat});

  /// Khung đầu: ô vừa rơi tới chỗ. Rồi mỗi vòng gộp hai khung: sau gộp (có `hut`), sau khi rơi.
  final List<Khung> khung;
  final int soVongGop;

  /// Cấp cao nhất vừa tạo ra trong lần thả (0 nếu không gộp).
  final int capMoiCaoNhat;
}

class _AnhChup {
  const _AnhChup(this.ban, this.diem, this.hangDoi, this.giu, this.capCaoNhat, this.soDiLac);
  final Ban ban;
  final int diem;
  final List<int> hangDoi;
  final int? giu;
  final int capCaoNhat;
  final int soDiLac;
}

class VanGhep {
  VanGhep({int? hatGiong}) : _r = Random(hatGiong) {
    while (hangDoi.length < 3) {
      hangDoi.add(_capMoi());
    }
  }

  final Random _r;
  Ban ban = List<O?>.filled(kichThuoc * kichThuoc, null);
  final List<int> hangDoi = [];
  int? giu;
  int diem = 0;
  int capCaoNhat = 1;
  int soDiLac = 0;
  int hoanTacCon = soHoanTac;
  int _idKe = 0;
  final List<_AnhChup> _lichSu = [];

  int get ke => hangDoi.first;
  bool get het => !ban.contains(null);
  bool get coTheHoanTac => hoanTacCon > 0 && _lichSu.isNotEmpty;

  /// Sao của ván theo số Tượng Di Lặc tạo được: 1 tượng một sao, 4 tượng hai sao, 7 tượng ba sao.
  int get sao => saoTheoDiLac(soDiLac);

  int _capMoi() => _r.nextDouble() < 0.8 ? 1 : 2;

  bool cotDay(int cot) => ban[chiSo(0, cot)] != null;

  void _chup() {
    _lichSu.add(_AnhChup(List.of(ban), diem, List.of(hangDoi), giu, capCaoNhat, soDiLac));
    if (_lichSu.length > soHoanTac) _lichSu.removeAt(0);
  }

  /// Thả ô kế tiếp vào cột. Null nếu cột đầy hoặc ván đã hết.
  KetQuaTha? tha(int cot) {
    if (het || cotDay(cot)) return null;
    _chup();
    final cap = hangDoi.removeAt(0);
    hangDoi.add(_capMoi());
    var hang = kichThuoc - 1;
    while (ban[chiSo(hang, cot)] != null) {
      hang--;
    }
    final vuaTha = chiSo(hang, cot);
    ban[vuaTha] = O(_idKe++, cap);
    final khung = <Khung>[Khung(ban: List.of(ban))];
    var vong = 0, capMoi = 0;
    int? uuTien = vuaTha;
    while (true) {
      final nhom = _timNhom();
      if (nhom.isEmpty) break;
      vong++;
      final hut = <int, int>{};
      var cong = 0;
      var diLac = false;
      for (final n in nhom) {
        // Đích: ô vừa thả nếu thuộc nhóm, không thì ô thấp nhất rồi trái nhất (giống bản web).
        final dich = n.contains(uuTien) ? uuTien! : (n.toList()..sort((a, b) => b ~/ kichThuoc != a ~/ kichThuoc ? b ~/ kichThuoc - a ~/ kichThuoc : a % kichThuoc - b % kichThuoc)).first;
        final goc = ban[dich]!;
        for (final i in n) {
          if (i != dich) {
            hut[ban[i]!.id] = dich;
            ban[i] = null;
          }
        }
        final moi = goc.cap + 1;
        capMoi = max(capMoi, moi);
        capCaoNhat = max(capCaoNhat, moi);
        cong += 1 << moi;
        ban[dich] = O(goc.id, moi);
        if (moi == capToiDa) {
          soDiLac++;
          diLac = true;
        }
      }
      diem += cong;
      khung.add(Khung(ban: List.of(ban), hut: hut, diemCong: cong, diLac: diLac));
      _roi();
      khung.add(Khung(ban: List.of(ban)));
      uuTien = null;
    }
    return KetQuaTha(khung: khung, soVongGop: vong, capMoiCaoNhat: capMoi);
  }

  /// Các nhóm (≥ 2 ô, cấp < 7) liền kề cùng cấp, không chồng nhau.
  List<Set<int>> _timNhom() {
    final daXet = <int>{};
    final kq = <Set<int>>[];
    for (var i = 0; i < ban.length; i++) {
      final o = ban[i];
      if (o == null || daXet.contains(i) || o.cap >= capToiDa) continue;
      final nhom = <int>{i};
      final ngan = [i];
      while (ngan.isNotEmpty) {
        final k = ngan.removeLast();
        final h = k ~/ kichThuoc, c = k % kichThuoc;
        for (final (dh, dc) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
          final nh = h + dh, nc = c + dc;
          if (nh < 0 || nh >= kichThuoc || nc < 0 || nc >= kichThuoc) continue;
          final j = chiSo(nh, nc);
          if (!nhom.contains(j) && ban[j]?.cap == o.cap) {
            nhom.add(j);
            ngan.add(j);
          }
        }
      }
      daXet.addAll(nhom);
      if (nhom.length >= 2) kq.add(nhom);
    }
    return kq;
  }

  void _roi() {
    for (var c = 0; c < kichThuoc; c++) {
      var dich = kichThuoc - 1;
      for (var h = kichThuoc - 1; h >= 0; h--) {
        final o = ban[chiSo(h, c)];
        if (o != null) {
          ban[chiSo(h, c)] = null;
          ban[chiSo(dich--, c)] = o;
        }
      }
    }
  }

  /// Đổi ô kế tiếp với ô giữ (lần đầu: cất ô kế tiếp vào chỗ giữ).
  void doiGiu() {
    if (het) return;
    final dau = hangDoi.removeAt(0);
    if (giu == null) {
      hangDoi.add(_capMoi());
    } else {
      hangDoi.insert(0, giu!);
    }
    giu = dau;
  }

  bool hoanTac() {
    if (!coTheHoanTac) return false;
    final a = _lichSu.removeLast();
    ban = List.of(a.ban);
    diem = a.diem;
    hangDoi
      ..clear()
      ..addAll(a.hangDoi);
    giu = a.giu;
    capCaoNhat = a.capCaoNhat;
    soDiLac = a.soDiLac;
    hoanTacCon--;
    return true;
  }

  /// Trạng thái đủ để chơi tiếp sau khi đóng app (không giữ lịch sử hoàn tác, chỉ giữ số lượt còn).
  Map<String, Object?> thanhMap() => {
        'ban': [for (final o in ban) o?.cap ?? 0],
        'hang_doi': List.of(hangDoi),
        'giu': giu,
        'diem': diem,
        'cap': capCaoNhat,
        'di_lac': soDiLac,
        'hoan_tac': hoanTacCon,
      };

  /// Dựng lại ván đã lưu; null nếu dữ liệu không hợp lệ hoặc ván đã hết.
  static VanGhep? tuMap(Map<String, Object?> m, {int? hatGiong}) {
    bool cap(Object? c, {int tu = 1}) => c is int && c >= tu && c <= capToiDa;
    bool khongAm(Object? n) => n is int && n >= 0;
    final b = m['ban'], h = m['hang_doi'], g = m['giu'];
    if (b is! List || b.length != kichThuoc * kichThuoc || !b.every((c) => cap(c, tu: 0))) return null;
    if (h is! List || h.length != 3 || !h.every(cap)) return null;
    if (g != null && !cap(g)) return null;
    if (!khongAm(m['diem']) || !cap(m['cap']) || !khongAm(m['di_lac']) || !khongAm(m['hoan_tac'])) return null;
    final v = VanGhep(hatGiong: hatGiong);
    for (var i = 0; i < b.length; i++) {
      final c = b[i] as int;
      v.ban[i] = c == 0 ? null : O(v._idKe++, c);
    }
    v.hangDoi
      ..clear()
      ..addAll(h.cast<int>());
    v
      ..giu = g as int?
      ..diem = m['diem']! as int
      ..capCaoNhat = m['cap']! as int
      ..soDiLac = m['di_lac']! as int
      ..hoanTacCon = min(soHoanTac, m['hoan_tac']! as int);
    return v.het ? null : v;
  }

  /// Cho test và khôi phục: đặt bàn từ ma trận cấp (0 = trống).
  void datBan(List<List<int>> m) {
    for (var h = 0; h < kichThuoc; h++) {
      for (var c = 0; c < kichThuoc; c++) {
        ban[chiSo(h, c)] = m[h][c] == 0 ? null : O(_idKe++, m[h][c]);
      }
    }
  }

  List<List<int>> get maTran => [
        for (var h = 0; h < kichThuoc; h++) [for (var c = 0; c < kichThuoc; c++) ban[chiSo(h, c)]?.cap ?? 0],
      ];
}
