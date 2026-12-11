import 'platform/builtin.dart';
import 'platform/platform.dart';

/// 应用策略：平台定义与覆写、滞回、防抖都在这里，不污染 PlatformSpec（D3）。
class DeviceLayoutConfig {
  const DeviceLayoutConfig({
    this.platform = PlatformSpecs.auto,
    this.derived,
    this.hysteresis = 8,
    this.debounce = const Duration(milliseconds: 150),
    this.overrides,
  })  : assert(hysteresis >= 0, 'hysteresis 不能为负');

  /// 基础平台：默认探测结果由外部注入，核心库不 import dart:io（D5）。
  final PlatformSpec platform;
  /// 可选派生平台；null = 不派生。识别不到时外部应回退到 null。
  final PlatformSpec? derived;
  /// 空间滞回，逻辑像素；进入下一档需 ≥ 阈值，退回需 < 阈值 - hysteresis。
  final double hysteresis;
  /// 时间防抖（trailing）。
  final Duration debounce;
  /// 应用覆写，必须有出处。
  final PlatformOverrides? overrides;

  /// 解析后的平台：派生平台展开 + 应用覆写。rootId 始终是基础平台。
  PlatformSpec resolvePlatform() {
    final baseOrDerived = derived ?? platform;
    return ResolvedPlatform.of(baseOrDerived, overrides);
  }

  /// 仅供测试 / 外部探测结果替换使用：返回一份等价配置。
  DeviceLayoutConfig copyWith({
    PlatformSpec? platform,
    PlatformSpec? derived,
    double? hysteresis,
    Duration? debounce,
    PlatformOverrides? overrides,
  }) {
    return DeviceLayoutConfig(
      platform: platform ?? this.platform,
      derived: derived ?? this.derived,
      hysteresis: hysteresis ?? this.hysteresis,
      debounce: debounce ?? this.debounce,
      overrides: overrides ?? this.overrides,
    );
  }
}
