import '../metrics/enums.dart';
import '../platform/platform.dart';
import '../platform/quirks.dart';
import 'grid.dart';

/// 设备族由短边派生：`< 600 / [600,900) / ≥ 900` ⚠️ 经验值（§3.5）。
/// 转屏、分屏、拖窗口都不改变它。
DeviceFamily familyForShortSide(double shortSide) {
  if (shortSide < 600) return DeviceFamily.handset;
  if (shortSide < 900) return DeviceFamily.tablet;
  return DeviceFamily.desktop;
}

/// 对外核心交付物：(设备族, 平台, 窗口档位) → 一套布局标准（§3.5）。
class LayoutStandards {
  const LayoutStandards({
    required this.family,
    required this.platform,
    required this.widthClass,
    required this.grid,
    required this.recommendedPanes,
    required this.minTouchTarget,
    required this.quirks,
  });

  final DeviceFamily family;
  final PlatformSpec platform;
  final WindowWidthClass widthClass;
  final GridSpec grid;
  final int recommendedPanes;
  /// 逻辑像素：harmony 48 / android 48 / apple 44。
  final double minTouchTarget;
  final WindowQuirks quirks;

  LayoutStandards copyWith({
    DeviceFamily? family,
    PlatformSpec? platform,
    WindowWidthClass? widthClass,
    GridSpec? grid,
    int? recommendedPanes,
    double? minTouchTarget,
    WindowQuirks? quirks,
  }) {
    return LayoutStandards(
      family: family ?? this.family,
      platform: platform ?? this.platform,
      widthClass: widthClass ?? this.widthClass,
      grid: grid ?? this.grid,
      recommendedPanes: recommendedPanes ?? this.recommendedPanes,
      minTouchTarget: minTouchTarget ?? this.minTouchTarget,
      quirks: quirks ?? this.quirks,
    );
  }

  @override
  String toString() =>
      'LayoutStandards(family: $family, platform: ${platform.id}, '
      'widthClass: $widthClass, panes: $recommendedPanes)';
}
