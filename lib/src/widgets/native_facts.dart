import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../metrics/enums.dart';

/// 伴生包写入的原生窗口事实：姿态、平台原值、铰链角度、保留区。
///
/// 核心库不 import `dart:io`、也不直接调通道（D5）；`device_layout_harmony` 这类
/// 伴生包把读到的结果挂在这里，[DeviceLayoutScope] 组装 [WindowMetrics] 时取用。
/// 没有伴生包时树里不存在此 widget，行为与纯 Dart 一致。
class DeviceLayoutNativeFacts extends InheritedWidget {
  const DeviceLayoutNativeFacts({
    this.posture = WindowPosture.notFoldable,
    this.rawPostureCode,
    this.hingeAngleDegrees,
    this.reservedRegions = const <Rect>[],
    required super.child,
    super.key,
  });

  /// 折叠姿态；非折叠设备为 [WindowPosture.notFoldable]。
  final WindowPosture posture;

  /// 平台原值（harmony `FoldStatus`、android `FoldingFeature.state`）。
  final int? rawPostureCode;

  /// 连续铰链角度；不提供该能力的平台为 null。
  final double? hingeAngleDegrees;

  /// 必须避开的矩形（折痕 / 铰链 / 摄像头遮挡），逻辑像素。
  final List<Rect> reservedRegions;

  /// 就近读取；没有伴生包时为 null。
  static DeviceLayoutNativeFacts? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DeviceLayoutNativeFacts>();

  @override
  bool updateShouldNotify(DeviceLayoutNativeFacts old) =>
      old.posture != posture ||
      old.rawPostureCode != rawPostureCode ||
      old.hingeAngleDegrees != hingeAngleDegrees ||
      !listEquals(old.reservedRegions, reservedRegions);
}
