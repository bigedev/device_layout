import '../metrics/enums.dart';
import '../metrics/thresholds.dart';
import '../standards/grid.dart';
import 'quirks.dart';

/// 平台规范：基础平台定义官方数值；派生平台只继承 + 有出处的覆写（D6）。
sealed class PlatformSpec {
  const PlatformSpec();

  /// harmony / android / apple / osta / ...
  String get id;
  /// null = 基础平台。
  PlatformSpec? get parent;
  /// 所属基础平台 id。
  String get rootId;
  /// 合并后一定非空；按升序，长度 = [widthBands].length - 1。
  List<double> get widthThresholds;
  /// 每个阈值区间对应的档位标签，长度 = 阈值数 + 1。
  /// 六档枚举是共享标签集，各平台只用自己的子集：harmony 跳过 large，android 跳过 xSmall（§3.3）。
  List<WindowWidthClass> get widthBands;
  /// 按窗口宽度取栅格，不按档位（§3.7）。
  GridSpec Function(double width) get gridFor;
  Set<WindowDimension> get supports;
  WindowQuirks get quirks;
  /// 最小触控目标，逻辑像素（harmony 48 / android 48 / apple 44）。
  double get minTouchTarget;
  /// 数值来源的规范名（展示与埋点用，不参与判定）：`material` / `cupertino` / `harmony`。
  ///
  /// Windows / Linux 的 Flutter 应用默认是 Material，数值按 `android` 走，
  /// 这里就能如实说明「平台 id 是 android，规范来源是 Material 3」。
  String get specSource;
  AspectThresholds? get aspect => null;
  HeightThresholds? get height => null;
  SizeClassSpec? get sizeClass => null;

  /// 宽度 → 档位。阈值来自平台，枚举只是标签（D7）。
  WindowWidthClass widthClassFor(double width) {
    var index = 0;
    for (final threshold in widthThresholds) {
      if (width < threshold) break;
      index++;
    }
    final bands = widthBands;
    return bands[index.clamp(0, bands.length - 1)];
  }

  bool supportsDimension(WindowDimension dimension) => supports.contains(dimension);
}

/// 基础平台：三套官方数值的唯一定义处。
class BasePlatform extends PlatformSpec {
  const BasePlatform({
    required this.id,
    required this.widthThresholds,
    required this.widthBands,
    required this.gridFor,
    required this.supports,
    required this.quirks,
    required this.minTouchTarget,
    required this.specSource,
    this.aspect,
    this.height,
    this.sizeClass,
  })  : assert(widthThresholds != const <double>[], '宽度阈值不能为空'),
        assert(widthBands != const <WindowWidthClass>[], '档位标签不能为空'),
        assert(minTouchTarget > 0);

  @override
  final String id;
  @override
  final List<double> widthThresholds;
  @override
  final List<WindowWidthClass> widthBands;
  @override
  final GridSpec Function(double width) gridFor;
  @override
  final Set<WindowDimension> supports;
  @override
  final WindowQuirks quirks;
  @override
  final double minTouchTarget;
  @override
  final String specSource;
  @override
  final AspectThresholds? aspect;
  @override
  final HeightThresholds? height;
  @override
  final SizeClassSpec? sizeClass;

  @override
  PlatformSpec? get parent => null;

  @override
  String get rootId => id;
}

/// 派生平台。非 const：运行期断言校验「覆写出处 / 维度只减不增」。
/// parent 类型是 [BasePlatform]，第三级派生在编译期就通不过（D6 / R16）。
class DerivedPlatform extends PlatformSpec {
  DerivedPlatform({
    required this.id,
    required this.parent,
    required this.quirks,
    List<double>? widthThresholds,
    List<WindowWidthClass>? widthBands,
    GridSpec Function(double width)? gridFor,
    Set<WindowDimension>? supports,
    this.source,
  })  : _widthThresholds = widthThresholds,
        _widthBands = widthBands,
        _gridFor = gridFor,
        _supports = supports,
        assert(
          (widthThresholds == null &&
                  widthBands == null &&
                  gridFor == null &&
                  supports == null) ||
              (source != null && source.isNotEmpty),
          '覆写标准或收窄维度必须有出处（官方文档 + 日期），否则只能继承',
        ),
        assert(
          supports == null || parent.supports.containsAll(supports),
          '派生平台只能删维度，不能新增父平台没有的维度',
        );

  @override
  final String id;
  @override
  final BasePlatform parent;
  @override
  final WindowQuirks quirks;
  final List<double>? _widthThresholds;
  final List<WindowWidthClass>? _widthBands;
  final GridSpec Function(double width)? _gridFor;
  final Set<WindowDimension>? _supports;
  /// 覆写阈值 / 栅格或收窄维度时必填（官方文档 + 日期）。
  final String? source;

  @override
  String get rootId => parent.id;

  @override
  List<double> get widthThresholds => _widthThresholds ?? parent.widthThresholds;

  @override
  List<WindowWidthClass> get widthBands => _widthBands ?? parent.widthBands;

  @override
  GridSpec Function(double width) get gridFor => _gridFor ?? parent.gridFor;

  @override
  Set<WindowDimension> get supports => _supports ?? parent.supports;

  @override
  double get minTouchTarget => parent.minTouchTarget;

  @override
  String get specSource => parent.specSource;

  @override
  AspectThresholds? get aspect => parent.aspect;

  @override
  HeightThresholds? get height => parent.height;

  @override
  SizeClassSpec? get sizeClass => parent.sizeClass;
}

/// 应用覆写：字段与派生平台可覆写项一致，出处同样必填（§3.6）。
class PlatformOverrides {
  const PlatformOverrides({
    this.widthThresholds,
    this.widthBands,
    this.gridFor,
    required this.source,
  })  : assert(source.length > 0, '覆写必须有出处'),
        assert(
          widthBands == null ||
              widthThresholds == null ||
              widthBands.length == widthThresholds.length + 1,
          'widthBands 长度必须等于阈值数 + 1',
        );

  final List<double>? widthThresholds;
  final List<WindowWidthClass>? widthBands;
  final GridSpec Function(double width)? gridFor;
  final String source;
}

/// 应用覆写后的平台视图：只替换有出处的字段，其余（rootId / quirks / 维度）全部委托。
/// 与 [DerivedPlatform] 一样是 sealed 层内的子类，保持两级派生不变。
class ResolvedPlatform extends PlatformSpec {
  const ResolvedPlatform._(this._base, this._overrides);

  final PlatformSpec _base;
  final PlatformOverrides _overrides;

  static PlatformSpec of(PlatformSpec base, PlatformOverrides? overrides) {
    if (overrides == null) return base;
    return ResolvedPlatform._(base, overrides);
  }

  @override
  String get id => _base.id;

  @override
  PlatformSpec? get parent => _base.parent;

  @override
  String get rootId => _base.rootId;

  @override
  List<double> get widthThresholds =>
      _overrides.widthThresholds ?? _base.widthThresholds;

  @override
  List<WindowWidthClass> get widthBands =>
      _overrides.widthBands ?? _base.widthBands;

  @override
  GridSpec Function(double width) get gridFor => _overrides.gridFor ?? _base.gridFor;

  @override
  Set<WindowDimension> get supports => _base.supports;

  @override
  WindowQuirks get quirks => _base.quirks;

  @override
  double get minTouchTarget => _base.minTouchTarget;

  @override
  String get specSource => _base.specSource;

  @override
  AspectThresholds? get aspect => _base.aspect;

  @override
  HeightThresholds? get height => _base.height;

  @override
  SizeClassSpec? get sizeClass => _base.sizeClass;
}
