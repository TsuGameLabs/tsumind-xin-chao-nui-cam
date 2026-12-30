import 'kho_luu.dart';

/// Một lượt chơi đã xong của một cấp/chặng.
class KetQuaLuot {
  const KetQuaLuot({required this.diem, required this.sao, required this.giay, required this.luot, required this.ngay});

  final int diem;
  final int sao; // 0..3
  final int giay;
  final int luot;
  final DateTime ngay;

  Map<String, Object?> toJson() =>
      {'diem': diem, 'sao': sao, 'giay': giay, 'luot': luot, 'ngay': ngay.toIso8601String()};

  static KetQuaLuot? tuJson(Object? o) {
    if (o is! Map<String, Object?>) return null;
    final diem = o['diem'], sao = o['sao'], giay = o['giay'], luot = o['luot'], ngay = o['ngay'];
    if (diem is! int || sao is! int || giay is! int || luot is! int || ngay is! String) return null;
    final d = DateTime.tryParse(ngay);
    if (d == null) return null;
    return KetQuaLuot(diem: diem, sao: sao.clamp(0, 3), giay: giay, luot: luot, ngay: d);
  }

  /// Tốt hơn: điểm cao hơn; bằng điểm thì nhanh hơn, rồi ít lượt hơn.
  bool totHon(KetQuaLuot k) {
    if (diem != k.diem) return diem > k.diem;
    if (giay != k.giay) return giay < k.giay;
    return luot < k.luot;
  }
}

/// Kỷ lục theo cấp + mở khoá cấp. Cấp đánh số từ 0; cấp n mở khi cấp n - 1 đạt ít nhất 1 sao.
class SoKyLuc {
  SoKyLuc(NoiLuu noi, String tienTo, {this.soTopMoiCap = 10})
      : _kho = KhoLuu(noi: noi, tienTo: '$tienTo.ky-luc', phienBan: 1) {
    final d = _kho.doc();
    final c = d['cap'];
    if (c is Map<String, Object?>) {
      c.forEach((k, v) {
        final i = int.tryParse(k);
        if (i == null || v is! List<Object?>) return;
        _cap[i] = v.map(KetQuaLuot.tuJson).whereType<KetQuaLuot>().toList();
      });
    }
  }

  final KhoLuu _kho;
  final int soTopMoiCap;
  final Map<int, List<KetQuaLuot>> _cap = {};

  List<KetQuaLuot> top(int cap) => List.unmodifiable(_cap[cap] ?? const []);
  KetQuaLuot? tot(int cap) => (_cap[cap]?.isNotEmpty ?? false) ? _cap[cap]!.first : null;
  int sao(int cap) => _cap[cap]?.fold<int>(0, (m, k) => k.sao > m ? k.sao : m) ?? 0;
  int tongSao(int soCap) => [for (var i = 0; i < soCap; i++) sao(i)].fold(0, (a, b) => a + b);
  bool daMo(int cap) => cap == 0 || sao(cap - 1) > 0;

  /// Ghi kết quả; trả về true nếu là kỷ lục mới của cấp. Lượt không điểm, không sao thì không vào bảng.
  Future<bool> ghi(int cap, KetQuaLuot k) async {
    if (k.diem <= 0 && k.sao == 0) return false;
    final ds = [...?_cap[cap], k]..sort((a, b) => a.totHon(b) ? -1 : (b.totHon(a) ? 1 : 0));
    final moi = identical(ds.first, k);
    _cap[cap] = ds.take(soTopMoiCap).toList();
    await _kho.ghi({
      'cap': {for (final e in _cap.entries) '${e.key}': e.value.map((x) => x.toJson()).toList()},
    });
    return moi;
  }

  Future<void> xoaHet() async {
    _cap.clear();
    await _kho.xoaHet();
  }
}
