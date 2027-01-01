import 'package:material_ui/material_ui.dart';
import 'package:tsumind_game_kit/tsumind_game_kit.dart';

import 'giao_dien/man_phu.dart';

const thongTinGame = ThongTinGame(
  id: 'xin-chao-nui-cam',
  ten: 'Xin Chào Núi Cấm',
  moTa: 'Thả và ghép các ô cùng loại để khám phá bảy biểu tượng Núi Cấm, từ Lúa Núi Cấm tới Tượng Di Lặc. Dễ chơi, hợp cả trẻ em.',
  phienBan: '1.1.2',
  logo: 'assets/logo.png',
  mauNhan: Color(0xFF0B6E6E),
  trangWeb: 'game.tsumind.com/xin-chao-nui-cam/',
  cachChoi: [
    ('Chạm cột để thả', 'Chạm vào một cột, ô "Tiếp theo" rơi xuống chỗ trống thấp nhất của cột đó.', Icons.touch_app_rounded),
    ('Hai ô giống nhau thì ghép', 'Hai ô cùng loại nằm sát nhau sẽ ghép thành biểu tượng cấp cao hơn. Ghép nối tiếp được nhiều điểm hơn.', Icons.auto_awesome_rounded),
    ('Lên tới Tượng Di Lặc', 'Tượng Di Lặc là cấp cao nhất và nằm lại trên bàn - tạo càng nhiều tượng càng nhiều sao. Dùng ô Giữ để đổi ô, Hoàn tác khi lỡ tay. Đầy bàn là hết ván.', Icons.self_improvement_rounded),
  ],
);

Future<void> main() => chayGame(thongTin: thongTinGame, manDau: (_) => const ManChinh());
