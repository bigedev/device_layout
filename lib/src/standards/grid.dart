import 'dart:math' as math;

/// 栅格规格。所有尺寸为逻辑像素（§3.7）。
class GridSpec {
  const GridSpec({
    required this.columns,
    required this.margin,
    required this.gutter,
    this.maxContentWidth,
  })  : assert(columns > 0),
        assert(margin >= 0),
        assert(gutter >= 0);

  final int columns;
  final double margin;
  final double gutter;
  final double? maxContentWidth;

  /// 内容区宽度 = min(窗口宽 - 2*margin, maxContentWidth, availableWidth)。
  /// 窄容器要再按 [availableWidth] 夹一次，避免 16+328+16 溢出（§3.7）。
  double contentWidth(double windowWidth, {double? availableWidth}) {
    final max = math.max(0.0, windowWidth - 2 * margin);
    var width = max;
    final limit = maxContentWidth;
    if (limit != null) width = math.min(width, limit);
    if (availableWidth != null) width = math.min(width, math.max(0.0, availableWidth));
    return width;
  }

  /// 单列宽度（扣掉 gutter），用于 LayoutGrid 计算。
  double columnWidth(double contentWidth) =>
      math.max(0.0, (contentWidth - gutter * (columns - 1)) / columns);

  @override
  bool operator ==(Object other) =>
      other is GridSpec &&
      other.columns == columns &&
      other.margin == margin &&
      other.gutter == gutter &&
      other.maxContentWidth == maxContentWidth;

  @override
  int get hashCode => Object.hash(columns, margin, gutter, maxContentWidth);

  @override
  String toString() =>
      'GridSpec(columns: $columns, margin: $margin, gutter: $gutter, maxContentWidth: $maxContentWidth)';
}

/// 8 网格 + 小图标 4 对齐的间距常量（§3.7）。
abstract final class LayoutSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// harmony 栅格：<600 四列、[600,840) 八列、≥840 十二列（§3.7）。
abstract final class HarmonyGrid {
  const HarmonyGrid._();

  static GridSpec forWidth(double width) {
    if (width < 600) {
      return const GridSpec(columns: 4, margin: 16, gutter: 8, maxContentWidth: 2220);
    }
    if (width < 840) {
      return const GridSpec(columns: 8, margin: 24, gutter: 12, maxContentWidth: 2220);
    }
    return const GridSpec(columns: 12, margin: 32, gutter: 16, maxContentWidth: 2220);
  }
}

/// android / Material 3 栅格：margin 16、gutter 16/24 ⚠️（R4）。
abstract final class AndroidGrid {
  const AndroidGrid._();

  static GridSpec forWidth(double width) {
    if (width < 600) return const GridSpec(columns: 4, margin: 16, gutter: 16);
    if (width < 840) return const GridSpec(columns: 8, margin: 16, gutter: 24);
    return const GridSpec(columns: 12, margin: 16, gutter: 24);
  }
}

/// vivo 覆写栅格：4 列 <524、8 列 [524,920)、12 列 ≥920（§3.7 / §4.2）。
/// 出处：vivo HIG·布局（栅格 524 / 920），2026-12-09 核对。
abstract final class VivoGrid {
  const VivoGrid._();

  static GridSpec forWidth(double width) {
    if (width < 524) return const GridSpec(columns: 4, margin: 16, gutter: 8);
    if (width < 920) return const GridSpec(columns: 8, margin: 16, gutter: 12);
    return const GridSpec(columns: 12, margin: 16, gutter: 16);
  }
}

/// apple 无公开栅格数值；阈值兜底为非官方推断 ⚠️（R3），8pt 基线。
abstract final class AppleGrid {
  const AppleGrid._();

  static GridSpec forWidth(double width) {
    if (width < 600) return const GridSpec(columns: 4, margin: 16, gutter: 8);
    if (width < 840) return const GridSpec(columns: 8, margin: 16, gutter: 8);
    return const GridSpec(columns: 12, margin: 16, gutter: 8);
  }
}
