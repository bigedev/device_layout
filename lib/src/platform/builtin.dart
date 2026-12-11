import '../metrics/enums.dart';
import '../metrics/thresholds.dart';
import '../standards/grid.dart';
import 'platform.dart';
import 'quirks.dart';

/// 官方依据见文档 §4.1 / §12；数值单位一律逻辑像素（与 vp/dp/pt 1:1）。
abstract final class PlatformSpecs {
  /// harmony：320 / 600 / 840 / 1440vp；高宽比 0.8 / 1.2；
  /// 栅格含 2220vp 上限；最小触控 48vp ⚠️。
  static const BasePlatform harmony = BasePlatform(
    id: 'harmony',
    widthThresholds: <double>[320, 600, 840, 1440],
    widthBands: <WindowWidthClass>[
      WindowWidthClass.xSmall,
      WindowWidthClass.compact,
      WindowWidthClass.medium,
      WindowWidthClass.expanded,
      WindowWidthClass.extraLarge,
    ],
    aspect: AspectThresholds(landscapeMax: 0.8, squareMax: 1.2),
    gridFor: HarmonyGrid.forWidth,
    supports: <WindowDimension>{
      WindowDimension.aspect,
      WindowDimension.posture,
      WindowDimension.reservedRegions,
    },
    quirks: WindowQuirks.harmony,
    minTouchTarget: 48,
    specSource: 'harmony',
  );

  /// android：600 / 840 / 1200 / 1600dp；绝对高度类 480 / 900；
  /// 栅格 margin 16、gutter 16/24 ⚠️；最小触控 48dp。
  static const BasePlatform android = BasePlatform(
    id: 'android',
    widthThresholds: <double>[600, 840, 1200, 1600],
    widthBands: <WindowWidthClass>[
      WindowWidthClass.compact,
      WindowWidthClass.medium,
      WindowWidthClass.expanded,
      WindowWidthClass.large,
      WindowWidthClass.extraLarge,
    ],
    height: HeightThresholds(compactMax: 480, expandedMin: 900),
    gridFor: AndroidGrid.forWidth,
    supports: <WindowDimension>{
      WindowDimension.heightClass,
      WindowDimension.posture,
    },
    quirks: WindowQuirks.android,
    minTouchTarget: 48,
    specSource: 'material',
  );

  /// apple：官方无公开数值阈值，优先读尺寸类别；
  /// 下列阈值仅用于拿不到 size class 时兜底 ⚠️ 非官方（R3）。
  /// 最小触控 44pt；无高宽比 / 绝对高度类概念。
  static const BasePlatform apple = BasePlatform(
    id: 'apple',
    widthThresholds: <double>[600, 840, 1200],
    widthBands: <WindowWidthClass>[
      WindowWidthClass.compact,
      WindowWidthClass.medium,
      WindowWidthClass.expanded,
      WindowWidthClass.large,
    ],
    sizeClass: SizeClassSpec(),
    gridFor: AppleGrid.forWidth,
    supports: <WindowDimension>{
      WindowDimension.sizeClass,
      WindowDimension.posture,
      WindowDimension.hingeAngle,
      WindowDimension.reservedRegions,
    },
    quirks: WindowQuirks.apple,
    minTouchTarget: 44,
    specSource: 'cupertino',
  );

  /// 默认：探测失败或未指定时按 `android`——Material 3 的 600 / 840 / 1200 / 1600
  /// 是跨平台最中性的基线，栅格也没有 `harmony` 的 2220vp 内容上限。
  /// 探测在核心库外做（§3.9），这里只给「不知道就按谁算」的答案。
  static const BasePlatform auto = android;

  static const List<BasePlatform> all = <BasePlatform>[harmony, android, apple];

  static BasePlatform? byId(String id) {
    for (final platform in all) {
      if (platform.id == id) return platform;
    }
    return null;
  }
}
