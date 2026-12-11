import '../metrics/enums.dart';
import '../standards/grid.dart';
import 'builtin.dart';
import 'platform.dart';
import 'quirks.dart';

/// 内置派生平台。全部是「继承 + 有出处的 quirks」；只有 vivo 覆写栅格（§4.2）。
abstract final class DerivedPlatforms {
  /// 星芒：预留示例，未声明任何差异，全部继承 harmony ⚠️。
  static final DerivedPlatform osta = DerivedPlatform(
    id: 'osta',
    parent: PlatformSpecs.harmony,
    quirks: WindowQuirks(
      maxSplitPanes: 2,
      supportsInAppDualPane: true,
      splitStatusBar: SplitStatusBarPolicy.always,
      mayBeForcedIntoMultiWindow: null,
      densityAffectsLayoutWidth: true,
      safeAreaIncludesSystemBars: true,
      postureApi: PostureApi.foldStatus,
      note: 'osta 为预留示例平台，尚无独立官方文档，全部继承 harmony，2026-12-09',
    ),
  );

  /// 荣耀：断点 / 栅格全继承 android，只声明多窗口事实。
  static final DerivedPlatform honor = DerivedPlatform(
    id: 'honor',
    parent: PlatformSpecs.android,
    quirks: WindowQuirks(
      maxSplitPanes: 2,
      supportsInAppDualPane: true,
      splitStatusBar: SplitStatusBarPolicy.hidden,
      mayBeForcedIntoMultiWindow: null,
      densityAffectsLayoutWidth: true,
      safeAreaIncludesSystemBars: false,
      postureApi: PostureApi.foldingFeature,
      note: '荣耀开发者平台·多窗口交互 / 多任务接口适配指导，2026-12-09 核对',
    ),
  );

  /// vivo：唯一有官方数值的覆写 —— gridFor（4/8/12 列切在 524/920）。
  static final DerivedPlatform vivo = DerivedPlatform(
    id: 'vivo',
    parent: PlatformSpecs.android,
    gridFor: VivoGrid.forWidth,
    source: 'vivo HIG·布局（栅格 524 / 920），2026-12-09 核对',
    quirks: WindowQuirks(
      maxSplitPanes: 4,
      supportsInAppDualPane: true,
      splitStatusBar: SplitStatusBarPolicy.topPaneOnly,
      mayBeForcedIntoMultiWindow: null,
      densityAffectsLayoutWidth: true,
      safeAreaIncludesSystemBars: false,
      postureApi: PostureApi.foldingFeature,
      note: 'vivo HIG·多窗口 / 分屏适配指南，2026-12-09 核对',
    ),
  );

  /// 小米：官方明确采用 Google 断点与 4/8/12 栅格，纯继承。
  static final DerivedPlatform xiaomi = DerivedPlatform(
    id: 'xiaomi',
    parent: PlatformSpecs.android,
    quirks: WindowQuirks(
      maxSplitPanes: 2,
      supportsInAppDualPane: true,
      splitStatusBar: SplitStatusBarPolicy.unknown,
      mayBeForcedIntoMultiWindow: null,
      densityAffectsLayoutWidth: true,
      safeAreaIncludesSystemBars: false,
      postureApi: PostureApi.foldingFeature,
      note: '小米澎湃OS·折叠屏适配说明 / 大屏应用 UX 设计指南，2026-12-09 核对',
    ),
  );

  /// OPPO：官方只给栏数（小屏 4 / 中屏 8 / 大屏 12），未公开阈值与 margin / gutter，
  /// 因此与 honor / xiaomi 一样纯继承 android（§4.2）。
  static final DerivedPlatform oppo = DerivedPlatform(
    id: 'oppo',
    parent: PlatformSpecs.android,
    quirks: WindowQuirks(
      maxSplitPanes: 2, // 官方「应用自分屏」只描述左右两个区域
      supportsInAppDualPane: true, // 平行视窗 / Activity embedding / 应用自分屏
      splitStatusBar: SplitStatusBarPolicy.unknown, // ⚠️ 官方未提
      mayBeForcedIntoMultiWindow: null, // ⚠️ 官方未提
      densityAffectsLayoutWidth: true, // 官方有「放大倍率与显示大小」章节
      safeAreaIncludesSystemBars: false, // ⚠️ 待真机核对
      postureApi: PostureApi.foldingFeature, // 折叠 / 半折经 FoldingFeature，另有自研悬停
      note: 'OPPO 开放平台·大屏适配指导书 / 平行视窗 / Activity embedding，2026-12-11 核对',
    ),
  );

  static final List<DerivedPlatform> all = <DerivedPlatform>[
    osta,
    honor,
    vivo,
    xiaomi,
    oppo,
  ];

  static DerivedPlatform? byId(String id) {
    for (final platform in all) {
      if (platform.id == id) return platform;
    }
    return null;
  }
}
