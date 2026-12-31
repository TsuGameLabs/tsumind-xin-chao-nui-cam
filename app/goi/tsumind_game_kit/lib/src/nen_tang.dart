import 'package:flutter/foundation.dart';

/// App đang chạy trên Windows (ADR-0004). Theo `defaultTargetPlatform` để test giao diện đổi được nền tảng.
bool get laWindows => defaultTargetPlatform == TargetPlatform.windows;
