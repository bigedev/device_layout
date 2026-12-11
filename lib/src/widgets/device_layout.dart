import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../config.dart';
import '../metrics/enums.dart';
import '../metrics/metrics.dart';
import '../resolver.dart';
import 'native_facts.dart';

/// 对外主入口。从 [BuildContext] 读取当前窗口的解析结果。
/// 平台在 [DeviceLayoutScope] 顶部注入一次，往下只读快照。
abstract final class DeviceLayout {
  static LayoutResult of(BuildContext context) {
    final inherited =
        context.dependOnInheritedWidgetOfExactType<_DeviceLayoutInherited>();
    assert(inherited != null, 'DeviceLayout.of() 需要上方有 DeviceLayoutScope');
    return inherited!.result;
  }

  /// 只读取一次、不因窗口变化建立依赖。
  static LayoutResult? maybeOf(BuildContext context) {
    final element =
        context.getElementForInheritedWidgetOfExactType<_DeviceLayoutInherited>();
    return (element?.widget as _DeviceLayoutInherited?)?.result;
  }

  /// 读取并订阅变化；上方没有 [DeviceLayoutScope] 时返回 null。
  ///
  /// 需要随姿态 / 保留区更新重绘的组件（如 [HingeSafeArea]）用这个，
  /// 只在单帧内做判断、不关心后续变化的用 [maybeOf]。
  static LayoutResult? watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DeviceLayoutInherited>()?.result;
}

class _DeviceLayoutInherited extends InheritedWidget {
  const _DeviceLayoutInherited({required this.result, required super.child});

  final LayoutResult result;

  @override
  bool updateShouldNotify(_DeviceLayoutInherited old) =>
      old.result.widthClass != result.widthClass ||
      old.result.family != result.family ||
      old.result.aspect != result.aspect ||
      old.result.heightClass != result.heightClass ||
      old.result.platform.id != result.platform.id ||
      old.result.standards.grid != result.standards.grid ||
      old.result.metrics.size != result.metrics.size ||
      old.result.metrics.posture != result.metrics.posture ||
      old.result.metrics.rawPostureCode != result.metrics.rawPostureCode ||
      old.result.metrics.hingeAngleDegrees !=
          result.metrics.hingeAngleDegrees ||
      !listEquals(
          old.result.metrics.reservedRegions, result.metrics.reservedRegions);
}

/// 伴生包写入 apple 尺寸类别的载体；核心库只在解析时读取，不依赖 dart:io。
class DeviceLayoutSizeClass extends InheritedWidget {
  const DeviceLayoutSizeClass({
    required this.horizontal,
    required this.vertical,
    required super.child,
    super.key,
  });

  final SizeClass? horizontal;
  final SizeClass? vertical;

  /// 就近读取；没有时为 null，退阈值兜底（R3）。
  static SizeClass? horizontalOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<DeviceLayoutSizeClass>()
      ?.horizontal;

  static SizeClass? verticalOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<DeviceLayoutSizeClass>()
      ?.vertical;

  @override
  bool updateShouldNotify(DeviceLayoutSizeClass old) =>
      old.horizontal != horizontal || old.vertical != vertical;
}

/// 顶层注入：把窗口事实 + 策略合成为向下只读的快照。
/// trailing 防抖作用于所有派生指标更新，把一次开合的多次事件压到 1–2 次。
class DeviceLayoutScope extends StatefulWidget {
  const DeviceLayoutScope({
    required this.config,
    required this.child,
    this.formFactor,
    super.key,
  });

  final DeviceLayoutConfig config;
  final Widget child;

  /// 形态提示：桌面应用传 [DeviceFamily.desktop]，其余留 null 按短边推断。
  ///
  /// 几何分不开「iPad 1024×768」与「桌面 1024×768 的窗口」，所以桌面形态
  /// 只能由应用声明（§3.5）；传了就以它为准。
  final DeviceFamily? formFactor;

  @override
  State<DeviceLayoutScope> createState() => _DeviceLayoutScopeState();
}

class _DeviceLayoutScopeState extends State<DeviceLayoutScope> {
  LayoutResult? _result;
  Timer? _debounce;
  WindowWidthClass? _lastWidthClass;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _apply(WindowMetrics metrics, {required bool notify}) {
    final next = LayoutResolver(config: widget.config)
        .resolve(metrics, previousWidthClass: _lastWidthClass);
    _lastWidthClass = next.widthClass;
    if (!mounted) return;
    if (notify) {
      setState(() => _result = next);
    } else {
      // 零防抖时在 build 期间直接更新，避免 build 中 setState。
      _result = next;
    }
  }

  void _schedule(WindowMetrics metrics) {
    final delay = widget.config.debounce;
    _debounce?.cancel();
    if (delay == Duration.zero) {
      _apply(metrics, notify: false);
      return;
    }
    _debounce = Timer(delay, () => _apply(metrics, notify: true));
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final native = DeviceLayoutNativeFacts.maybeOf(context);
    final metrics = WindowMetrics(
      size: media.size,
      safeArea: media.viewPadding,
      orientation: media.orientation,
      devicePixelRatio: media.devicePixelRatio,
      posture: native?.posture ?? WindowPosture.notFoldable,
      rawPostureCode: native?.rawPostureCode,
      hingeAngleDegrees: native?.hingeAngleDegrees,
      reservedRegions: native?.reservedRegions ?? const <Rect>[],
      horizontalSizeClass: DeviceLayoutSizeClass.horizontalOf(context),
      verticalSizeClass: DeviceLayoutSizeClass.verticalOf(context),
      formFactor: widget.formFactor,
    );

    if (_result == null) {
      _result = LayoutResolver(config: widget.config).resolve(metrics);
      _lastWidthClass = _result!.widthClass;
    } else {
      _schedule(metrics);
    }

    return _DeviceLayoutInherited(result: _result!, child: widget.child);
  }
}

/// 逻辑像素 ↔ 物理像素的纯换算（§3.1）。
/// 结果不参与布局计算，只用于截图 / 位图 / 埋点 / 原生传参。
extension DeviceLayoutConversions on LayoutResult {
  double logicalPixelsToPhysical(double logicalPixels) =>
      logicalPixels * metrics.devicePixelRatio;

  double physicalPixelsToLogical(double physicalPixels) =>
      physicalPixels / metrics.devicePixelRatio;
}

/// 构建器：同一棵树，只改布局参数（不替换子树）。
class DeviceLayoutBuilder extends StatelessWidget {
  const DeviceLayoutBuilder({
    required this.builder,
    super.key,
  });

  final Widget Function(BuildContext context, LayoutResult layout) builder;

  @override
  Widget build(BuildContext context) => builder(context, DeviceLayout.of(context));
}
