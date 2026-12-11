import '../metrics/enums.dart';

/// 平台差异的唯一表达面，只放可观察事实，不含阈值（§3.2）。
/// 每一条差异都必须写清出处与日期；没有出处的差异不进库（§4.3）。
class WindowQuirks {
  const WindowQuirks({
    required this.maxSplitPanes,
    required this.supportsInAppDualPane,
    required this.splitStatusBar,
    required this.mayBeForcedIntoMultiWindow,
    required this.densityAffectsLayoutWidth,
    required this.safeAreaIncludesSystemBars,
    required this.postureApi,
    required this.note,
  }) : assert(note.length > 0, 'quirks.note 必须写出处与日期');

  /// 多应用分屏上限；0 = 不支持。
  final int maxSplitPanes;
  /// 单应用双窗口：平行视界 / 应用多窗 / 平行视窗。
  final bool supportsInAppDualPane;
  /// 分屏态状态栏的布局后果（补偿方向因平台而异）。
  final SplitStatusBarPolicy splitStatusBar;
  /// 系统可能未经用户操作把应用拉进多窗口；null = 未核实，不是 false。
  final bool? mayBeForcedIntoMultiWindow;
  /// 显示大小是否改变逻辑宽度。
  final bool densityAffectsLayoutWidth;
  /// viewPadding 是否已含信号栏 / 导航条。
  final bool safeAreaIncludesSystemBars;
  final PostureApi postureApi;
  /// 出处与日期，强制填写。
  final String note;

  static const WindowQuirks harmony = WindowQuirks(
    maxSplitPanes: 2,
    supportsInAppDualPane: true, // 平行视界 / 智慧多窗
    splitStatusBar: SplitStatusBarPolicy.always,
    mayBeForcedIntoMultiWindow: null,
    densityAffectsLayoutWidth: true, // 显示缩放改变 vp → 可跨档
    safeAreaIncludesSystemBars: true,
    postureApi: PostureApi.foldStatus,
    note: 'HarmonyOS 窗口/折叠/显示适配官方指导，2026-12-09 核对',
  );

  static const WindowQuirks android = WindowQuirks(
    maxSplitPanes: 2,
    supportsInAppDualPane: false,
    splitStatusBar: SplitStatusBarPolicy.always,
    mayBeForcedIntoMultiWindow: null,
    densityAffectsLayoutWidth: true, // 显示大小改变 dp
    safeAreaIncludesSystemBars: true,
    postureApi: PostureApi.foldingFeature,
    note: 'Android WindowSizeClass / androidx.window 官方文档，2026-12-09 核对',
  );

  static const WindowQuirks apple = WindowQuirks(
    maxSplitPanes: 2,
    supportsInAppDualPane: true, // Stage Manager / 台前调度
    splitStatusBar: SplitStatusBarPolicy.always,
    mayBeForcedIntoMultiWindow: null,
    densityAffectsLayoutWidth: false, // Dynamic Type 只改字号
    safeAreaIncludesSystemBars: true,
    postureApi: PostureApi.hinge,
    note: 'Apple HIG / UIHingeInteraction / ReservedRegion 官方文档，2026-12-09 核对',
  );
}
