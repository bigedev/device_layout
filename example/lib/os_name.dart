import 'os_name_stub.dart' if (dart.library.io) 'os_name_io.dart' as impl;

/// 运行环境名，取值与 `dart:io` 的 `Platform.operatingSystem` 一致
/// （鸿蒙版 Flutter 返回 `ohos`）。Web 无 `dart:io`，走 stub 返回 `web`。
///
/// 探测放在示例内：核心库本身不 import `dart:io`（决策 D5）。
String get operatingSystemName => impl.operatingSystemName;
