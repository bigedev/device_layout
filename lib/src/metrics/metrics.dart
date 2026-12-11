import 'dart:math' as math;
import 'dart:ui' show Rect, Size;

import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/widgets.dart' show Orientation;

import 'enums.dart';

/// 不可变的窗口事实快照。所有尺寸一律 Flutter 逻辑像素；只放事实不放配置（D9）。
class WindowMetrics {
  const WindowMetrics({
    required this.size,
    this.safeArea = EdgeInsets.zero,
    this.orientation = Orientation.portrait,
    this.posture = WindowPosture.notFoldable,
    this.rawPostureCode,
    this.hingeAngleDegrees,
    this.reservedRegions = const <Rect>[],
    this.devicePixelRatio = 1.0,
    this.horizontalSizeClass,
    this.verticalSizeClass,
    this.formFactor,
  }) : assert(devicePixelRatio > 0, 'devicePixelRatio 必须为正');

  /// 窗口尺寸（不是屏幕）；来自 MediaQuery.sizeOf / LayoutBuilder。
  final Size size;
  /// 逻辑像素；MediaQuery.viewPadding，含信号栏 / 导航条 / 挖孔。
  final EdgeInsets safeArea;
  final Orientation orientation;
  final WindowPosture posture;
  /// 平台原值：harmony FoldStatus 0/1/2/3/11..23、android FoldingFeature state。
  final int? rawPostureCode;
  /// 连续铰链角度；仅提供该能力的平台有值。
  final double? hingeAngleDegrees;
  /// 必须避开的矩形（折痕 / 铰链 / 摄像头遮挡），逻辑像素。
  final List<Rect> reservedRegions;
  final double devicePixelRatio;
  /// apple 伴生包注入的尺寸类别；null = 未读取到，退阈值兜底（R3）。
  final SizeClass? horizontalSizeClass;
  final SizeClass? verticalSizeClass;
  /// 形态提示：应用或伴生包声明「这是一个桌面窗口」时填 [DeviceFamily.desktop]。
  ///
  /// null = 按短边推断。纯几何分不开「iPad 1024×768」与「桌面 1024×768 的窗口」，
  /// 所以桌面形态只能由外部声明，不能靠短边猜（§3.5）。
  final DeviceFamily? formFactor;

  double get width => size.width;
  double get height => size.height;
  double get shortSide => math.min(width, height);
  double get heightToWidthRatio => height / width;

  WindowMetrics copyWith({
    Size? size,
    EdgeInsets? safeArea,
    Orientation? orientation,
    WindowPosture? posture,
    int? rawPostureCode,
    double? hingeAngleDegrees,
    List<Rect>? reservedRegions,
    double? devicePixelRatio,
    SizeClass? horizontalSizeClass,
    SizeClass? verticalSizeClass,
    DeviceFamily? formFactor,
  }) {
    return WindowMetrics(
      size: size ?? this.size,
      safeArea: safeArea ?? this.safeArea,
      orientation: orientation ?? this.orientation,
      posture: posture ?? this.posture,
      rawPostureCode: rawPostureCode ?? this.rawPostureCode,
      hingeAngleDegrees: hingeAngleDegrees ?? this.hingeAngleDegrees,
      reservedRegions: reservedRegions ?? this.reservedRegions,
      devicePixelRatio: devicePixelRatio ?? this.devicePixelRatio,
      horizontalSizeClass: horizontalSizeClass ?? this.horizontalSizeClass,
      verticalSizeClass: verticalSizeClass ?? this.verticalSizeClass,
      formFactor: formFactor ?? this.formFactor,
    );
  }
}
