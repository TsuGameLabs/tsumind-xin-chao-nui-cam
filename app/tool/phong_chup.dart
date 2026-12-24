// Nạp phông thật cho ảnh chụp app dựng trong `flutter test` (không cần giả lập Android).
// Dùng: flutter test --update-goldens tool/chup_anh_test.dart  -> tool/anh/*.png
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

Future<void> napPhong() async {
  final goc = '${Platform.environment['HOME']}/tools/flutter/bin/cache/artifacts/material_fonts';
  Future<void> nap(String ho, List<String> tep) async {
    final l = FontLoader(ho);
    for (final t in tep) {
      final f = File(t.startsWith('/') ? t : '$goc/$t');
      if (f.existsSync()) l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
  }

  await nap('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']);
  await nap('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

/// Giải mã trước mọi ảnh đang hiển thị (asset cần I/O thật, `pump` thường không chờ).
Future<void> choAnh(dynamic t) async {
  // ignore: avoid_dynamic_calls
  await t.runAsync(() async {
    // ignore: avoid_dynamic_calls
    for (final el in (t.allElements as Iterable<Element>).where((e) => e.widget is Image).toList()) {
      await precacheImage((el.widget as Image).image, el);
    }
  });
  // ignore: avoid_dynamic_calls
  await t.pumpAndSettle();
}
