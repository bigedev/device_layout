import 'package:flutter/widgets.dart';

import 'device_layout.dart';

/// 按 reservedRegions 给子树插 padding；无保留区时零开销（直接返回 child）。
///
/// 只处理上下左右方向的遮挡矩形：折痕、铰链、摄像头。姿态不对应多套布局，
/// 本 widget 只避让几何，不决定栏数（§3.8）。
class HingeSafeArea extends StatelessWidget {
  const HingeSafeArea({
    required this.child,
    this.top = true,
    this.bottom = true,
    this.left = true,
    this.right = true,
    super.key,
  });

  final Widget child;
  final bool top;
  final bool bottom;
  final bool left;
  final bool right;

  @override
  Widget build(BuildContext context) {
    final regions =
        DeviceLayout.watch(context)?.metrics.reservedRegions ??
            const <Rect>[];
    if (regions.isEmpty) return child;

    final media = MediaQuery.of(context);
    final safe = _insetsFor(regions, media.size, media.viewPadding,
        top: top, bottom: bottom, left: left, right: right);
    if (safe == EdgeInsets.zero) return child;

    return Padding(padding: safe, child: child);
  }

  /// 计算需要额外补偿的边距：保留区与系统安全区不重复计入。
  static EdgeInsets insetsFor(
    List<Rect> regions,
    Size size,
    EdgeInsets viewPadding, {
    bool top = true,
    bool bottom = true,
    bool left = true,
    bool right = true,
  }) =>
      _insetsFor(regions, size, viewPadding,
          top: top, bottom: bottom, left: left, right: right);
}

EdgeInsets _insetsFor(
  List<Rect> regions,
  Size size,
  EdgeInsets viewPadding, {
  required bool top,
  required bool bottom,
  required bool left,
  required bool right,
}) {
  var t = 0.0;
  var b = 0.0;
  var l = 0.0;
  var r = 0.0;
  for (final rect in regions) {
    if (top && rect.top <= 0) t = _max(t, rect.bottom - viewPadding.top);
    if (bottom && rect.bottom >= size.height) {
      b = _max(b, size.height - rect.top - viewPadding.bottom);
    }
    if (left && rect.left <= 0) l = _max(l, rect.right - viewPadding.left);
    if (right && rect.right >= size.width) {
      r = _max(r, size.width - rect.left - viewPadding.right);
    }
  }
  return EdgeInsets.only(
    top: t > 0 ? t : 0,
    bottom: b > 0 ? b : 0,
    left: l > 0 ? l : 0,
    right: r > 0 ? r : 0,
  );
}

double _max(double a, double b) => a > b ? a : b;
