import 'package:flutter/foundation.dart';

import 'os_name_map.dart';

/// Web 上没有 `dart:io`，改用 `defaultTargetPlatform` 取**宿主系统**：
/// macOS / iOS 上的浏览器按 `apple` 算，Android 上的按 `android` 算，
/// Windows / Linux 上的继续落到兜底平台。取不到就给 `web`，同样走兜底。
String get operatingSystemName => nameForTargetPlatform(defaultTargetPlatform);
