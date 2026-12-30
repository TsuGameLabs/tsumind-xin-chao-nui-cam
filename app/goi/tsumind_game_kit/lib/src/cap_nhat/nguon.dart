import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'ban_ke.dart';

/// Bản kê và chữ ký, chưa kiểm.
typedef BanKeChuaKiem = ({Uint8List noiDung, String chuKy});

abstract interface class NguonBanKe {
  Future<BanKeChuaKiem> tai();
}

/// Tải một tệp nhỏ qua HTTPS: không theo chuyển hướng, không cookie, có trần kích thước (APP_INTEGRITY 2.1).
Future<Uint8List> taiNho(HttpClient c, Uri u, int toiDa) async {
  if (u.scheme != 'https') throw HttpException('không phải https', uri: u);
  final rq = await c.getUrl(u);
  rq.followRedirects = false;
  final rs = await rq.close();
  if (rs.statusCode != HttpStatus.ok) throw HttpException('mã ${rs.statusCode}', uri: u);
  final ra = BytesBuilder(copy: false);
  await for (final b in rs) {
    ra.add(b);
    if (ra.length > toiDa) throw HttpException('quá lớn', uri: u);
  }
  return ra.takeBytes();
}

/// Một GET bản kê `tsumind.com` và một GET chữ ký (E1 của `network-egress.json`).
class NguonBanKeHttp implements NguonBanKe {
  NguonBanKeHttp({HttpClient Function()? khach, Uri? url}) : _khach = khach ?? HttpClient.new, _url = url ?? Uri.parse(duongDan);

  /// Đường dẫn là hợp đồng vĩnh viễn (XD-0062).
  static const duongDan = 'https://tsumind.com/.well-known/tsudev/versions.json'; // TMNC-EXCEPTION: XD-0062
  static const hetHan = Duration(seconds: 5);

  final HttpClient Function() _khach;
  final Uri _url;

  @override
  Future<BanKeChuaKiem> tai() async {
    final c = _khach()..connectionTimeout = hetHan;
    try {
      return await () async {
        final nd = await taiNho(c, _url, BanKe.toiDaByte);
        final ky = await taiNho(c, _url.replace(path: '${_url.path}.sig'), 1024);
        return (noiDung: nd, chuKy: ascii.decode(ky));
      }().timeout(hetHan);
    } finally {
      c.close(force: true);
    }
  }
}
