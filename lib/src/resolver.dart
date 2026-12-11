import 'config.dart';
import 'metrics/enums.dart';
import 'metrics/metrics.dart';
import 'platform/platform.dart';
import 'standards/standards.dart';

/// 有状态的宽度档位解析器：空间滞回作用在阈值上（D3）。
///
/// 进入下一档：宽度 ≥ 阈值；退回上一档：宽度 < 阈值 - hysteresis。
/// 默认 8 逻辑像素，避免 834→838→842→838 在 840 边界来回翻档。
class WidthClassResolver {
  WidthClassResolver(this.thresholds, this.bands, {this.hysteresis = 8});

  final List<double> thresholds;
  final List<WindowWidthClass> bands;
  final double hysteresis;
  int? _currentIndex;

  WindowWidthClass? get current => _currentIndex == null
      ? null
      : bands[_currentIndex!.clamp(0, bands.length - 1)];

  /// 用已知的上一档初始化状态（供 [LayoutResolver] 跨帧延续）。
  void seed(WindowWidthClass previous) {
    _currentIndex = bands.indexOf(previous);
    if (_currentIndex! < 0) _currentIndex = 0;
  }

  /// 用当前宽度推进档位；首次调用直接取原始档位（无历史可滞回）。
  WindowWidthClass resolve(double width) {
    final raw = _rawIndex(width);
    final previous = _currentIndex;
    if (previous == null) {
      return _set(raw);
    }
    if (raw > previous) {
      // 上升：越过阈值即进档。
      if (width >= thresholds[previous]) {
        return _set(raw);
      }
    } else if (raw < previous) {
      // 下降：必须低于「当前档下边界 - 滞回」才退档。
      final lowerBoundary = thresholds[previous - 1];
      if (width < lowerBoundary - hysteresis) {
        return _set(raw);
      }
    }
    return bands[previous.clamp(0, bands.length - 1)];
  }

  WindowWidthClass _set(int index) {
    _currentIndex = index;
    return bands[index.clamp(0, bands.length - 1)];
  }

  int _rawIndex(double width) {
    var index = 0;
    for (final threshold in thresholds) {
      if (width < threshold) break;
      index++;
    }
    return index;
  }
}

/// 一次解析结果：对外暴露的事实与标准（只读）。
class LayoutResult {
  const LayoutResult({
    required this.metrics,
    required this.platform,
    required this.widthClass,
    required this.family,
    required this.aspect,
    required this.heightClass,
    required this.sizeClass,
    required this.standards,
  });

  final WindowMetrics metrics;
  final PlatformSpec platform;
  final WindowWidthClass widthClass;
  final DeviceFamily family;
  /// 平台不支持该维度时为 null（D8）。
  final WindowAspect? aspect;
  final WindowHeightClass? heightClass;
  /// apple 的尺寸类别（语义）；其它平台为 null。
  final SizeClass? sizeClass;
  final LayoutStandards standards;

  /// 经验值 480 矮屏标记，任何平台可用（§3.4）。
  bool get hasShortHeight => metrics.height < 480;
}

/// 纯函数解析：把窗口事实 + 平台规范合成一套标准（不依赖 Flutter widget 树）。
class LayoutResolver {
  const LayoutResolver({required this.config});

  final DeviceLayoutConfig config;

  LayoutResult resolve(
    WindowMetrics metrics, {
    WindowWidthClass? previousWidthClass,
  }) {
    final platform = config.resolvePlatform();

    // apple 首选官方语义（compact / regular），拿不到才用阈值兜底（R3）。
    final sizeClass = platform.supportsDimension(WindowDimension.sizeClass)
        ? metrics.horizontalSizeClass
        : null;
    late final WindowWidthClass sizeClassWidth;
    if (sizeClass != null) {
      sizeClassWidth = sizeClass == SizeClass.regular
          ? WindowWidthClass.expanded
          : WindowWidthClass.compact;
    }

    // 滞回：有上一档时用带状态的解析器，否则直接取原始档位。
    late final WindowWidthClass widthClass;
    if (sizeClass != null) {
      widthClass = sizeClassWidth;
    } else if (previousWidthClass == null) {
      widthClass = platform.widthClassFor(metrics.width);
    } else {
      final hysteresisResolver = WidthClassResolver(
        platform.widthThresholds,
        platform.widthBands,
        hysteresis: config.hysteresis,
      );
      // 用上一档初始化内部状态，再喂当前宽度。
      hysteresisResolver.seed(previousWidthClass);
      widthClass = hysteresisResolver.resolve(metrics.width);
    }

    final aspect = platform.supportsDimension(WindowDimension.aspect) &&
            platform.aspect != null
        ? platform.aspect!.of(metrics.heightToWidthRatio)
        : null;
    final heightClass = platform.supportsDimension(WindowDimension.heightClass) &&
            platform.height != null
        ? platform.height!.of(metrics.height)
        : null;

    // 形态优先读外部声明：几何分不开 iPad 与同尺寸的桌面窗口（§3.5）。
    final family = metrics.formFactor ?? familyForShortSide(metrics.shortSide);
    final grid = platform.gridFor(metrics.width);

    final standards = LayoutStandards(
      family: family,
      platform: platform,
      widthClass: widthClass,
      grid: grid,
      recommendedPanes: _recommendedPanes(widthClass),
      minTouchTarget: platform.minTouchTarget,
      quirks: platform.quirks,
    );

    return LayoutResult(
      metrics: metrics,
      platform: platform,
      widthClass: widthClass,
      family: family,
      aspect: aspect,
      heightClass: heightClass,
      sizeClass: sizeClass,
      standards: standards,
    );
  }

  static int _recommendedPanes(WindowWidthClass widthClass) {
    switch (widthClass) {
      case WindowWidthClass.xSmall:
      case WindowWidthClass.compact:
        return 1;
      case WindowWidthClass.medium:
        return 2;
      case WindowWidthClass.expanded:
      case WindowWidthClass.large:
      case WindowWidthClass.extraLarge:
        return 3;
    }
  }
}
