import 'package:flutter/widgets.dart';

import '../standards/grid.dart';

/// 栅格中的一个单元；[span] 为跨越列数，默认 1。
class LayoutGridTile extends StatelessWidget {
  const LayoutGridTile({
    required this.span,
    required this.child,
    super.key,
  });

  final int span;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// 按 [GridSpec] 排列子节点的栅格容器。
///
/// 约束无界时回退到 MediaQuery 的窗口宽度，不抛异常。
/// 内容宽度按 margin / maxContentWidth / availableWidth 逐层夹紧（§3.7）。
class LayoutGrid extends StatelessWidget {
  const LayoutGrid({
    required this.spec,
    required this.children,
    this.gutter,
    super.key,
  });

  final GridSpec spec;
  final List<Widget> children;
  /// 覆盖 spec.gutter（布局微调用）；null 时用 spec 的值。
  final double? gutter;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final g = gutter ?? spec.gutter;
        final content = spec.contentWidth(width);
        final column = spec.columnWidth(content);

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: spec.margin),
          child: Wrap(
            spacing: g,
            runSpacing: g,
            children: [
              for (final child in children)
                SizedBox(
                  width: _spanOf(child) == spec.columns
                      ? content
                      : column * _spanOf(child) + g * (_spanOf(child) - 1),
                  child: child,
                ),
            ],
          ),
        );
      },
    );
  }

  int _spanOf(Widget child) =>
      child is LayoutGridTile ? child.span.clamp(1, spec.columns) : 1;
}
