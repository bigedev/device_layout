import 'package:flutter/foundation.dart';

/// 把 `defaultTargetPlatform` 映射成与 `Platform.operatingSystem` 同名的字符串。
///
/// 只在 Web 用得上（原生平台直接读 `dart:io`），单独放一个文件是为了能在
/// 单测里直接验证映射表。取不到具体系统时返回 `web`，交给调用方走兜底。
String nameForTargetPlatform(TargetPlatform platform) => switch (platform) {
  TargetPlatform.macOS => 'macos',
  TargetPlatform.iOS => 'ios',
  TargetPlatform.android => 'android',
  TargetPlatform.windows => 'windows',
  TargetPlatform.linux => 'linux',
  _ => 'web',
};
