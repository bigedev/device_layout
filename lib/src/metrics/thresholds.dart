import 'enums.dart';

/// harmony 的高宽比断点：`高 ÷ 宽` ≤ [landscapeMax] 为 landscape，
/// ≤ [squareMax] 为 square，否则 portrait（§3.3）。
class AspectThresholds {
  const AspectThresholds({required this.landscapeMax, required this.squareMax})
      : assert(landscapeMax > 0, 'landscapeMax 必须为正'),
        assert(squareMax > landscapeMax, 'squareMax 必须大于 landscapeMax');

  final double landscapeMax;
  final double squareMax;

  WindowAspect of(double heightToWidthRatio) {
    if (heightToWidthRatio < landscapeMax) return WindowAspect.landscape;
    if (heightToWidthRatio < squareMax) return WindowAspect.square;
    return WindowAspect.portrait;
  }
}

/// android 的绝对高度类（§3.3）。
class HeightThresholds {
  const HeightThresholds({required this.compactMax, required this.expandedMin})
      : assert(compactMax > 0),
        assert(expandedMin > compactMax);

  final double compactMax;
  final double expandedMin;

  WindowHeightClass of(double height) {
    if (height < compactMax) return WindowHeightClass.compact;
    if (height < expandedMin) return WindowHeightClass.medium;
    return WindowHeightClass.expanded;
  }
}

/// apple 的尺寸类别语义。horizontal 决定宽度档；vertical 是额外维度。
/// 官方无数值阈值，调用方从伴生包读到 size class 后注入；缺失时用阈值兜底。
class SizeClassSpec {
  const SizeClassSpec({this.defaultHorizontal = SizeClass.regular});

  final SizeClass defaultHorizontal;
}
