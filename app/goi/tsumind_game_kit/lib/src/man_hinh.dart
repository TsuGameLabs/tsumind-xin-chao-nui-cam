import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'cai_dat.dart';
import 'chu_de.dart';
import 'nen_tang.dart';
import 'ung_dung.dart';

/// Màn mở đầu: logo, tên, mô tả ngắn, nút chính lớn + các nút phụ. [nutChinh] thường là "Chơi tiếp" hoặc "Chơi".
class ManMoDau extends StatelessWidget {
  const ManMoDau({super.key, required this.nutChinh, required this.khiChoi, this.nutPhu = const [], this.dongTrangThai});

  final String nutChinh;
  final VoidCallback khiChoi;

  /// (nhãn, biểu tượng, hành động) - vd. "Chọn cấp", "Kỷ lục".
  final List<(String, IconData, VoidCallback)> nutPhu;

  /// Dòng nhỏ dưới mô tả, vd. "Đã có 12/21 sao".
  final String? dongTrangThai;

  @override
  Widget build(BuildContext context) {
    final dv = DichVuGame.cua(context);
    final t = dv.thongTin;
    final tt = Theme.of(context).textTheme;
    final mau = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Semantics(
                          label: 'Biểu tượng ${t.ten}',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(32),
                            child: Image.asset(t.logo, width: 132, height: 132, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(t.ten, style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w800), textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Text(t.moTa, style: tt.bodyLarge?.copyWith(color: mau.onSurfaceVariant), textAlign: TextAlign.center),
                        if (dongTrangThai != null) ...[
                          const SizedBox(height: 12),
                          Text(dongTrangThai!, style: tt.labelLarge?.copyWith(color: mau.primary), textAlign: TextAlign.center),
                        ],
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              dv.phanHoi.cham();
                              khiChoi();
                            },
                            icon: const Icon(Icons.play_arrow_rounded, size: 28),
                            label: Text(nutChinh),
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final (nhan, bieuTuong, hanhDong) in nutPhu) ...[
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                dv.phanHoi.cham();
                                hanhDong();
                              },
                              icon: Icon(bieuTuong),
                              label: Text(nhan),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              tooltip: 'Cách chơi',
                              onPressed: () => moHuongDan(context),
                              icon: const Icon(Icons.help_outline_rounded),
                            ),
                            IconButton(
                              tooltip: 'Cài đặt',
                              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ManCaiDat())),
                              icon: const Icon(Icons.settings_outlined),
                            ),
                            IconButton(
                              tooltip: 'Giới thiệu',
                              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ManGioiThieu())),
                              icon: const Icon(Icons.info_outline_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hướng dẫn cách chơi dạng trang lật; đánh dấu đã xem khi đóng.
Future<void> moHuongDan(BuildContext context) {
  final dv = DichVuGame.cua(context);
  return showModalBottomSheet<void>(
    context: context,
    barrierLabel: 'Đóng hướng dẫn', // bản tiếng Việt của Flutter để nguyên chữ "Scrim", trình đọc màn hình sẽ đọc ra
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _HuongDan(thongTin: dv.thongTin),
  ).whenComplete(() => dv.caiDat.daXemHuongDan = true);
}

class _HuongDan extends StatefulWidget {
  const _HuongDan({required this.thongTin});
  final ThongTinGame thongTin;

  @override
  State<_HuongDan> createState() => _HuongDanState();
}

class _HuongDanState extends State<_HuongDan> {
  final _trang = PageController();
  int _i = 0;

  @override
  void dispose() {
    _trang.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final buoc = widget.thongTin.cachChoi;
    final tt = Theme.of(context).textTheme;
    final cuoi = _i == buoc.length - 1;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Cách chơi', style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            SizedBox(
              // Chữ hệ thống lớn: cao thêm theo cỡ chữ (tối đa nửa màn), phần dư cuộn được.
              height: (MediaQuery.textScalerOf(context).scale(240)).clamp(240, MediaQuery.sizeOf(context).height * 0.5).toDouble(),
              child: PageView(
                controller: _trang,
                onPageChanged: (i) => setState(() => _i = i),
                children: [
                  for (final (tieuDe, noiDung, bieuTuong) in buoc)
                    Center(
                      child: SingleChildScrollView(
                        child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(bieuTuong, size: 64, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(height: 16),
                        Text(tieuDe, style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Text(noiDung, style: tt.bodyLarge, textAlign: TextAlign.center),
                      ],
                    ),
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var k = 0; k < buoc.length; k++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.all(4),
                    width: k == _i ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: k == _i ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outline,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                autofocus: laWindows,
                onPressed: () => cuoi
                    ? Navigator.of(context).pop()
                    : _trang.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                child: Text(cuoi ? 'Bắt đầu' : 'Tiếp'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lề để nội dung danh sách không rộng quá 720 dp và nằm giữa cửa sổ (máy tính, máy tính bảng ngang).
EdgeInsets _leGiua(BuildContext context, double doc, {double ngang = 0}) {
  final du = (MediaQuery.sizeOf(context).width - 720) / 2;
  return EdgeInsets.symmetric(vertical: doc, horizontal: du > ngang ? du : ngang);
}

class ManCaiDat extends StatelessWidget {
  const ManCaiDat({super.key, this.khiXoaTienDo});

  /// Có thì hiện mục "Xoá tiến độ" (hỏi lại trước khi xoá).
  final Future<void> Function()? khiXoaTienDo;

  @override
  Widget build(BuildContext context) {
    final dv = DichVuGame.cua(context);
    final cd = dv.caiDat;
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListenableBuilder(
        listenable: cd,
        builder: (context, _) => ListView(
          padding: _leGiua(context, 8),
          children: [
            SwitchListTile(
              title: const Text('Âm thanh'),
              secondary: const Icon(Icons.volume_up_outlined),
              value: cd.amThanh,
              onChanged: (v) => cd.amThanh = v,
            ),
            if (!laWindows) SwitchListTile(
              title: const Text('Rung khi chạm'),
              secondary: const Icon(Icons.vibration),
              value: cd.rung,
              onChanged: (v) => cd.rung = v,
            ),
            SwitchListTile(
              title: const Text('Giảm chuyển động'),
              subtitle: const Text('Tắt hoạt ảnh lật, rung lắc'),
              secondary: const Icon(Icons.motion_photos_off_outlined),
              value: cd.giamChuyenDong,
              onChanged: (v) => cd.giamChuyenDong = v,
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text('Giao diện', style: Theme.of(context).textTheme.titleSmall),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<CheDoSang>(
                segments: const [
                  ButtonSegment(value: CheDoSang.theoMay, label: Text('Theo máy'), icon: Icon(Icons.brightness_auto)),
                  ButtonSegment(value: CheDoSang.sang, label: Text('Sáng'), icon: Icon(Icons.light_mode_outlined)),
                  ButtonSegment(value: CheDoSang.toi, label: Text('Tối'), icon: Icon(Icons.dark_mode_outlined)),
                ],
                selected: {cd.cheDoSang},
                onSelectionChanged: (s) => cd.cheDoSang = s.first,
              ),
            ),
            if (khiXoaTienDo != null) ...[
              const SizedBox(height: 16),
              const Divider(),
              ListTile(
                leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                title: const Text('Xoá tiến độ và kỷ lục'),
                onTap: () async {
                  final dongY = await xacNhan(context,
                      tieuDe: 'Xoá tiến độ?', noiDung: 'Mọi sao, kỷ lục và cấp đã mở sẽ mất. Không hoàn tác được.', nutDongY: 'Xoá');
                  if (dongY && context.mounted) {
                    await khiXoaTienDo!();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xoá tiến độ')));
                    }
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ManGioiThieu extends StatelessWidget {
  const ManGioiThieu({super.key});

  @override
  Widget build(BuildContext context) {
    final t = DichVuGame.cua(context).thongTin;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Giới thiệu')),
      body: ListView(
        padding: _leGiua(context, 24, ngang: 24),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(t.logo, width: 96, height: 96),
            ),
          ),
          const SizedBox(height: 12),
          Text(t.ten, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800), textAlign: TextAlign.center),
          Text('Phiên bản ${t.phienBan}', style: tt.bodyMedium, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          Text(t.moTa, style: tt.bodyLarge),
          const SizedBox(height: 24),
          Text('Quyền riêng tư', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            'Chơi không cần mạng. Ứng dụng chỉ kết nối tsumind.com và game.tsumind.com để kiểm tra và tải bản cập nhật. '
            'Không quảng cáo, không thu thập dữ liệu, không tài khoản. Tiến độ và kỷ lục chỉ lưu trên máy của bạn; '
            '${laWindows ? 'gỡ trò chơi vẫn giữ lại, muốn xoá thì vào Cài đặt, chọn Xoá tiến độ và kỷ lục trước khi gỡ.' : 'gỡ trò chơi là xoá hết.'}',
            style: tt.bodyMedium,
          ),
          const SizedBox(height: 24),
          Text('Một sản phẩm của TsuMIND (TsuGameLabs)', style: tt.bodyMedium, textAlign: TextAlign.center),
          if (t.trangWeb != null) Text(t.trangWeb!, style: tt.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => showLicensePage(context: context, applicationName: t.ten, applicationVersion: t.phienBan),
              child: const Text('Giấy phép mã nguồn mở'),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> xacNhan(BuildContext context, {required String tieuDe, required String noiDung, String nutDongY = 'Đồng ý'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(tieuDe),
      content: Text(noiDung),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Huỷ')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(nutDongY)),
      ],
    ),
  );
  return r ?? false;
}

/// Hàng sao 0..3, có nhãn đọc màn hình.
class HangSao extends StatelessWidget {
  const HangSao({super.key, required this.sao, this.co = 28});
  final int sao;
  final double co;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$sao trên 3 sao',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Icon(i < sao ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: co, color: i < sao ? const Color(0xFFF5B301) : Theme.of(context).colorScheme.outline),
          ],
        ),
      ),
    );
  }
}

/// Ô số liệu nhỏ trên thanh trên (cấp, điểm, thời gian...).
class OSoLieu extends StatelessWidget {
  const OSoLieu({super.key, required this.nhan, required this.giaTri, this.bieuTuong});
  final String nhan;
  final String giaTri;
  final IconData? bieuTuong;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final mau = Theme.of(context).colorScheme;
    return Semantics(
      label: '$nhan $giaTri',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: mau.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: mau.outline)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                if (bieuTuong != null) ...[Icon(bieuTuong, size: 14, color: mau.onSurfaceVariant), const SizedBox(width: 4)],
                Text(nhan, style: tt.labelSmall?.copyWith(color: mau.onSurfaceVariant)),
              ]),
              Text(giaTri,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()])),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hộp thoại tạm dừng: Tiếp tục / Chơi lại / Về màn chính. Trả về lựa chọn.
enum LuaChonTamDung { tiepTuc, choiLai, veManChinh }

/// [ghiChu]: một dòng trên các nút, vd. "Ván này được giữ lại khi về màn chính".
Future<LuaChonTamDung> moTamDung(BuildContext context, {String? ghiChu}) async {
  final r = await showDialog<LuaChonTamDung>(
    context: context,
    barrierDismissible: false,
    builder: (c) => AlertDialog(
      scrollable: true,
      title: const Text('Tạm dừng', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ghiChu != null) ...[Text(ghiChu, textAlign: TextAlign.center), const SizedBox(height: 16)],
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              autofocus: laWindows,
              onPressed: () => Navigator.pop(c, LuaChonTamDung.tiepTuc),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Tiếp tục'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(c, LuaChonTamDung.choiLai),
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Chơi lại'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(c, LuaChonTamDung.veManChinh),
              icon: const Icon(Icons.home_outlined),
              label: const Text('Về màn chính'),
            ),
          ),
        ],
      ),
    ),
  );
  return r ?? LuaChonTamDung.tiepTuc;
}

/// Kết quả một lượt: sao, số liệu, kỷ lục mới; nút Chơi lại / Cấp tiếp (nếu có) / Về. [sao] null: lượt không chấm sao.
enum LuaChonKetQua { choiLai, capTiep, veManChinh }

/// Trên Windows, F5 hoặc Ctrl+R là Chơi lại. Không đặt tiêu điểm sẵn vào nút nào: người đang gõ dở sẽ lỡ tay bấm mất hộp kết quả.
Future<LuaChonKetQua> moKetQua(
  BuildContext context, {
  required String tieuDe,
  required int? sao,
  required List<(String, String)> soLieu,
  bool kyLucMoi = false,
  bool coCapTiep = false,
}) async {
  final r = await showDialog<LuaChonKetQua>(
    context: context,
    barrierDismissible: false,
    builder: (c) {
      final tt = Theme.of(c).textTheme;
      return AlertDialog(
        scrollable: true,
        title: Text(tieuDe, textAlign: TextAlign.center),
        content: PhimChoiLai(khiChoiLai: () => Navigator.pop(c, LuaChonKetQua.choiLai), tuTieuDiem: true, child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sao != null) HangSao(sao: sao, co: 44),
            if (kyLucMoi) ...[
              const SizedBox(height: 8),
              Text('Kỷ lục mới!', style: tt.titleMedium?.copyWith(color: TokenTsuMind.thanhCong, fontWeight: FontWeight.w800)),
            ],
            const SizedBox(height: 16),
            for (final (nhan, gt) in soLieu)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Expanded(child: Text(nhan, style: tt.bodyLarge)),
                  const SizedBox(width: 12),
                  Flexible(child: Text(gt, style: tt.titleMedium, textAlign: TextAlign.end)),
                ]),
              ),
            const SizedBox(height: 20),
            if (coCapTiep)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(c, LuaChonKetQua.capTiep),
                  icon: const Icon(Icons.skip_next_rounded),
                  label: const Text('Cấp tiếp theo'),
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: (coCapTiep ? OutlinedButton.icon : FilledButton.icon)(
                onPressed: () => Navigator.pop(c, LuaChonKetQua.choiLai),
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Chơi lại'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton(onPressed: () => Navigator.pop(c, LuaChonKetQua.veManChinh), child: const Text('Về màn chính')),
            ),
          ],
        )),
      );
    },
  );
  return r ?? LuaChonKetQua.veManChinh;
}

/// Phím tắt chơi lại trên Windows (F5, Ctrl+R) cho phần cây [child]; nền tảng khác thì trả nguyên [child].
class PhimChoiLai extends StatelessWidget {
  const PhimChoiLai({super.key, required this.khiChoiLai, required this.child, this.tuTieuDiem = false});
  final VoidCallback khiChoiLai;
  final Widget child;

  /// Nhận phím ngay cả khi chưa nút nào trong [child] có tiêu điểm (hộp thoại).
  final bool tuTieuDiem;

  @override
  Widget build(BuildContext context) {
    if (!laWindows) return child;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f5, includeRepeats: false): khiChoiLai,
        const SingleActivator(LogicalKeyboardKey.keyR, control: true, includeRepeats: false): khiChoiLai,
      },
      child: tuTieuDiem ? Focus(autofocus: true, skipTraversal: true, child: child) : child,
    );
  }
}

/// Định dạng giây thành `m:ss`.
String dinhDangGiay(int giay) => '${giay ~/ 60}:${(giay % 60).toString().padLeft(2, '0')}';
