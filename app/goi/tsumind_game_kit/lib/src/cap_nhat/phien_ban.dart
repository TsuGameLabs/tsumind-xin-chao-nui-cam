/// Phiên bản app game theo khuôn `a.b.c` toàn số (vd. `1.1.1`), khớp `VERSION_RE` của bản kê TsuMIND.
class PhienBan implements Comparable<PhienBan> {
  const PhienBan._(this.chu, this._a, this._b, this._c);

  static final _khuon = RegExp(r'^(0|[1-9]\d{0,3})\.(0|[1-9]\d{0,3})\.(0|[1-9]\d{0,3})$');

  final String chu;
  final int _a, _b, _c;

  /// `null` khi sai khuôn (vd. bản tự dựng): không biết thì không khoá.
  static PhienBan? thu(String? s) {
    final m = s == null ? null : _khuon.firstMatch(s);
    if (m == null) return null;
    return PhienBan._(s!, int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  }

  @override
  int compareTo(PhienBan other) => _a != other._a
      ? _a.compareTo(other._a)
      : _b != other._b
      ? _b.compareTo(other._b)
      : _c.compareTo(other._c);

  @override
  bool operator ==(Object other) => other is PhienBan && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(_a, _b, _c);

  @override
  String toString() => chu;
}
