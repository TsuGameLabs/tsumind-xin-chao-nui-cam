import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../nen_tang.dart';
import 'cong.dart';

/// Lớp phủ của cổng cập nhật, đặt trong `MaterialApp.builder`. Khi bị khoá thì GỠ HẲN cây game (dừng mọi bộ đếm, vòng chơi, tiếng)
/// và chỉ hiện modal với hai nút - không có nút bỏ qua (APP_INTEGRITY 2.2, 2.2.1, 2.3). Bấm Quay lại thì thoát app như bình thường.
class LopCongCapNhat extends StatefulWidget {
  const LopCongCapNhat({super.key, required this.cong, required this.child});
  final CongCapNhat cong;
  final Widget child;

  @override
  State<LopCongCapNhat> createState() => _LopCongCapNhatState();
}

class _LopCongCapNhatState extends State<LopCongCapNhat> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.cong.batDau();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.cong.dung();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) widget.cong.khiQuayLai();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.cong,
    builder: (context, _) => widget.cong.daKhoa ? ManKhoa(cong: widget.cong) : _PhamViCong(
            cong: widget.cong,
            child: AbsorbPointer(absorbing: widget.cong.dangGhi, child: widget.child),
          ),
  );
}

class _PhamViCong extends InheritedWidget {
  const _PhamViCong({required this.cong, required super.child});
  final CongCapNhat cong;

  @override
  bool updateShouldNotify(_PhamViCong old) => cong != old.cong;
}

/// Đặt quanh màn chơi: khi [ban] là `true` thì màn khoá cập nhật chờ tới hết ván (tối đa [CongCapNhat.hoanToiDa]). [ban] phải còn `true`
/// tới khi kỷ lục đã ghi và hộp kết quả đã đóng, vì khoá là gỡ cả màn chơi. [ghi] lưu kết quả và tiến độ của ván dở khi hết hạn hoãn
/// (chờ tối đa [CongCapNhat.choGhiToiDa]). Không có cổng (test, bản tự dựng) thì không làm gì.
class GiuVan extends StatefulWidget {
  const GiuVan({super.key, required this.ban, this.ghi, required this.child});
  final bool ban;
  final Future<void> Function()? ghi;
  final Widget child;

  @override
  State<GiuVan> createState() => _GiuVanState();
}

class _GiuVanState extends State<GiuVan> {
  CongCapNhat? _cong;

  // Cổng báo lại cho lớp phủ nên không gọi ngay trong lúc dựng cây.
  void _bao(CongCapNhat? c, bool ban) {
    if (c != null) scheduleMicrotask(() => c.datBan(this, ban && mounted, ghi: _ghi));
  }

  Future<void> _ghi() async {
    if (mounted) await widget.ghi?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final c = context.dependOnInheritedWidgetOfExactType<_PhamViCong>()?.cong;
    if (c == _cong) return;
    _bao(_cong, false);
    _cong = c;
    _bao(c, widget.ban);
  }

  @override
  void didUpdateWidget(GiuVan old) {
    super.didUpdateWidget(old);
    if (old.ban != widget.ban) _bao(_cong, widget.ban);
  }

  @override
  void dispose() {
    _bao(_cong, false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Modal khoá. "Phiên bản không chính thức" ưu tiên hơn "Cần cập nhật" (bản bị sửa không nên được mời cập nhật tự động).
class ManKhoa extends StatelessWidget {
  const ManKhoa({super.key, required this.cong});
  final CongCapNhat cong;

  @override
  Widget build(BuildContext context) {
    final khongCT = cong.khongChinhThuc;
    final b = cong.buoc;
    final dangLam = b == BuocCapNhat.kiemTra || b == BuocCapNhat.dangTai || b == BuocCapNhat.dangCai;
    final tieuDe = khongCT ? 'Phiên bản không chính thức' : 'Cần cập nhật ứng dụng';
    final than = khongCT
        ? 'Ứng dụng này đã bị sửa đổi hoặc không được tải từ nguồn chính thức nên không thể kết nối với hệ thống TsuMIND. Hãy tải bản chính thức tại tsumind.com.'
        : 'Đã có phiên bản ${cong.canLen}. Để bảo vệ an toàn cho bạn và hệ thống, phiên bản ${cong.dangChay} không còn được sử dụng. Vui lòng cập nhật lên phiên bản mới nhất.';
    final chinh = khongCT ? 'Tải bản chính thức' : (cong.coTheCaiMotCham ? 'Cập nhật ngay' : 'Tải thủ công');
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Semantics(
                container: true,
                label: tieuDe,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(khongCT ? Icons.gpp_maybe_outlined : Icons.system_update_outlined, size: 48, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 16),
                    Text(tieuDe, style: tt.headlineSmall, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    Text(than, style: tt.bodyLarge, textAlign: TextAlign.center),
                    if (!khongCT && b == BuocCapNhat.dangTai) ...[
                      const SizedBox(height: 16),
                      LinearProgressIndicator(value: cong.tienDo),
                      const SizedBox(height: 8),
                      Text('Đang tải bản mới…', textAlign: TextAlign.center, style: tt.bodyMedium),
                    ],
                    if (!khongCT && (b == BuocCapNhat.kiemTra || b == BuocCapNhat.dangCai)) ...[
                      const SizedBox(height: 16),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 8),
                      Text(b == BuocCapNhat.dangCai ? (laWindows ? 'Đang cài đặt… trò chơi sẽ tự mở lại.' : 'Đang cài đặt… hãy xác nhận khi hệ thống hỏi.') : 'Đang kiểm tra…', textAlign: TextAlign.center, style: tt.bodyMedium),
                    ],
                    if (!khongCT && b == BuocCapNhat.canQuyenCai) ...[
                      const SizedBox(height: 16),
                      Text('Hãy cho phép ứng dụng này cài đặt ứng dụng trong màn hình hệ thống vừa mở, rồi quay lại và bấm Cập nhật ngay.', textAlign: TextAlign.center, style: tt.bodyMedium),
                    ],
                    if (!khongCT && cong.loi != null) ...[
                      const SizedBox(height: 16),
                      Text(cong.loi!, textAlign: TextAlign.center, style: tt.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: dangLam && !khongCT
                          ? null
                          : () => khongCT || !cong.coTheCaiMotCham ? cong.taiThuCong() : cong.capNhatNgay(),
                      child: Text(chinh),
                    ),
                    if (!khongCT && cong.coTheCaiMotCham && cong.loi != null) ...[
                      const SizedBox(height: 8),
                      TextButton(onPressed: cong.taiThuCong, child: const Text('Tải thủ công')),
                    ],
                    if (!khongCT && b == BuocCapNhat.dangTai) ...[
                      const SizedBox(height: 8),
                      TextButton(onPressed: cong.huyTai, child: const Text('Huỷ tải')),
                    ],
                    const SizedBox(height: 8),
                    OutlinedButton(onPressed: () => cong.xuatDuLieu(), child: const Text('Xuất dữ liệu')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
