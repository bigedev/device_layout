import 'package:device_layout/device_layout.dart';
import 'package:device_layout_harmony/device_layout_harmony.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';

import 'os_name.dart';

void main() => runApp(ExampleApp(initialPlatform: detectPlatform()));

/// 平台探测：核心库不 import `dart:io`（决策 D5），探测只决定默认平台。
/// 原生平台读 `Platform.operatingSystem`（鸿蒙版 Flutter 返回 `ohos`）；
/// Web 上没有 `dart:io`，改读 `defaultTargetPlatform` 取宿主系统。
/// [osName] 只给测试注入，运行时不传。
BasePlatform detectPlatform([String? osName]) {
  switch (osName ?? operatingSystemName) {
    case 'ohos':
      return PlatformSpecs.harmony;
    case 'android':
      return PlatformSpecs.android;
    case 'ios':
    case 'macos':
      return PlatformSpecs.apple;
    default:
      // 只剩 Windows / Linux（原生或浏览器里）与取不到宿主的情况：
      // 按 android 算——Material 3 的断点是跨平台最中性的基线，
      // 也没有 harmony 的 2220vp 内容上限（§3.9）。
      return PlatformSpecs.android;
  }
}

/// 列表里的样本宽度：三套规范的断点（320 / 600 / 840 / 1200 / 1440 / 1600）
/// 都落在其中，所以每一行的档位与列数都会随平台变化。
const List<double> _sampleWidths = <double>[
  320,
  375,
  390,
  420,
  600,
  700,
  840,
  900,
  1024,
  1200,
  1440,
  1600,
  1920,
];

/// 用当前平台配置解析「窗口宽 [width] 时」的标准。纯函数，不读 widget 树。
LayoutResult _resolveWidth({
  required BasePlatform platform,
  required DerivedPlatform? derived,
  required double width,
  required double height,
}) {
  return LayoutResolver(
    config: DeviceLayoutConfig(platform: platform, derived: derived),
  ).resolve(WindowMetrics(size: Size(width, height)));
}

/// 平台与策略在顶层注入一次；页面以下只读快照。
class ExampleApp extends StatefulWidget {
  const ExampleApp({this.initialPlatform, this.initialDerived, super.key});

  /// 测试注入用；null = 按运行环境探测（[detectPlatform]）。
  final BasePlatform? initialPlatform;
  final DerivedPlatform? initialDerived;

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  late BasePlatform _platform = widget.initialPlatform ?? detectPlatform();
  late DerivedPlatform? _derived = widget.initialDerived;

  List<DerivedPlatform> get _derivedOptions => DerivedPlatforms.all
      .where((derived) => derived.parent.id == _platform.id)
      .toList();

  void _selectPlatform(BasePlatform platform) {
    setState(() {
      _platform = platform;
      _derived = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DeviceLayoutHarmonyScope(
      child: DeviceLayoutScope(
        config: DeviceLayoutConfig(
          platform: _platform,
          derived: _derived,
          debounce: const Duration(milliseconds: 120),
        ),
        child: MaterialApp(
          title: 'device_layout',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          ),
          home: DemoPage(
            platform: _platform,
            derived: _derived,
            derivedOptions: _derivedOptions,
            onPlatformChanged: _selectPlatform,
            onDerivedChanged: (derived) => setState(() => _derived = derived),
          ),
        ),
      ),
    );
  }
}

class DemoPage extends StatefulWidget {
  const DemoPage({
    required this.platform,
    required this.derived,
    required this.derivedOptions,
    required this.onPlatformChanged,
    required this.onDerivedChanged,
    super.key,
  });

  final BasePlatform platform;
  final DerivedPlatform? derived;
  final List<DerivedPlatform> derivedOptions;
  final ValueChanged<BasePlatform> onPlatformChanged;
  final ValueChanged<DerivedPlatform?> onDerivedChanged;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final TextEditingController _note = TextEditingController();
  int _counter = 0;
  int _selected = 0;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = DeviceLayout.of(context);
    final facts = HarmonyFactsScope.of(context);
    final parent = layout.platform.parent;
    final inheritsParent =
        parent == null ||
        (listEquals(layout.platform.widthThresholds, parent.widthThresholds) &&
            layout.platform.gridFor(layout.metrics.width).columns ==
                parent.gridFor(layout.metrics.width).columns &&
            setEquals(layout.platform.supports, parent.supports));

    LayoutResult resolveSample(double width) => _resolveWidth(
      platform: widget.platform,
      derived: widget.derived,
      width: width,
      height: layout.metrics.height,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('device_layout')),
      body: SafeArea(
        child: HingeSafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            children: <Widget>[
              _Controls(
                platform: widget.platform,
                derived: widget.derived,
                derivedOptions: widget.derivedOptions,
                onPlatformChanged: widget.onPlatformChanged,
                onDerivedChanged: widget.onDerivedChanged,
                note: _note,
                counter: _counter,
                onIncrement: () => setState(() => _counter++),
              ),
              const SizedBox(height: 8),
              _Facts(
                layout: layout,
                facts: facts,
                inheritsParent: inheritsParent,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 320,
                child: _Panes(
                  layout: layout,
                  widths: _sampleWidths,
                  selected: _selected,
                  onSelect: (index) => setState(() => _selected = index),
                  resolve: resolveSample,
                ),
              ),
              const SizedBox(height: 8),
              _EdgeCases(layout: layout),
            ],
          ),
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.platform,
    required this.derived,
    required this.derivedOptions,
    required this.onPlatformChanged,
    required this.onDerivedChanged,
    required this.note,
    required this.counter,
    required this.onIncrement,
  });

  final BasePlatform platform;
  final DerivedPlatform? derived;
  final List<DerivedPlatform> derivedOptions;
  final ValueChanged<BasePlatform> onPlatformChanged;
  final ValueChanged<DerivedPlatform?> onDerivedChanged;
  final TextEditingController note;
  final int counter;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            SegmentedButton<BasePlatform>(
              segments: const <ButtonSegment<BasePlatform>>[
                ButtonSegment<BasePlatform>(
                  value: PlatformSpecs.harmony,
                  label: Text('harmony'),
                ),
                ButtonSegment<BasePlatform>(
                  value: PlatformSpecs.android,
                  label: Text('android'),
                ),
                ButtonSegment<BasePlatform>(
                  value: PlatformSpecs.apple,
                  label: Text('apple'),
                ),
              ],
              selected: <BasePlatform>{platform},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  onPlatformChanged(selection.first),
            ),
            DropdownButton<DerivedPlatform?>(
              value: derived,
              hint: const Text('derived: none'),
              items: <DropdownMenuItem<DerivedPlatform?>>[
                const DropdownMenuItem<DerivedPlatform?>(
                  child: Text('derived: none'),
                ),
                for (final option in derivedOptions)
                  DropdownMenuItem<DerivedPlatform?>(
                    value: option,
                    child: Text('derived: ${option.id}'),
                  ),
              ],
              onChanged: onDerivedChanged,
            ),
            SizedBox(
              width: 200,
              child: TextField(
                key: const Key('note'),
                controller: note,
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'state survives switches',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'counter ${counter.toString()}',
                  key: const Key('counter'),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onIncrement,
                  icon: const Icon(Icons.add),
                  tooltip: 'increment',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 同一棵树，只改宽度与显隐：1 栏只有列表，2 栏加详情，3 栏再加栅格。
class _Panes extends StatelessWidget {
  const _Panes({
    required this.layout,
    required this.widths,
    required this.selected,
    required this.onSelect,
    required this.resolve,
  });

  final LayoutResult layout;
  final List<double> widths;
  final int selected;
  final ValueChanged<int> onSelect;
  final LayoutResult Function(double width) resolve;

  @override
  Widget build(BuildContext context) {
    final panes = layout.standards.recommendedPanes;
    final selectedWidth = widths[selected];
    final sample = resolve(selectedWidth);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          flex: panes == 1 ? 1 : 2,
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: ListView.builder(
              // 稳定 Key：换栏数 / 切平台后滚动位置不丢。
              key: const PageStorageKey<String>('device_layout_samples'),
              itemCount: widths.length,
              itemBuilder: (context, index) {
                final width = widths[index];
                final standard = resolve(width);
                return ListTile(
                  selected: index == selected,
                  title: Text(width.toStringAsFixed(0)),
                  subtitle: Text(
                    '${standard.standards.widthClass.name} · '
                    '${standard.standards.grid.columns} col',
                  ),
                  onTap: () {
                    onSelect(index);
                    // 单栏放不下详情，改为压栈；同一块 _SampleDetail 在两栏里直接并排。
                    if (panes == 1) {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('width sample')),
                            body: ListView(
                              padding: const EdgeInsets.all(12),
                              children: <Widget>[
                                _SampleDetail(
                                  layout: layout,
                                  width: width,
                                  sample: standard,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }
                  },
                );
              },
            ),
          ),
        ),
        if (panes >= 2) ...<Widget>[
          const VerticalDivider(width: 1),
          Expanded(
            flex: 3,
            child: _SampleDetail(
              layout: layout,
              width: selectedWidth,
              sample: sample,
            ),
          ),
        ],
        if (panes >= 3) ...<Widget>[
          const VerticalDivider(width: 1),
          Expanded(
            flex: 3,
            child: _GridPreview(width: selectedWidth, sample: sample),
          ),
        ],
      ],
    );
  }
}

/// 详情栏：选中宽度的完整标准。每换一行，这里的三行数值都会变。
class _SampleDetail extends StatelessWidget {
  const _SampleDetail({
    required this.layout,
    required this.width,
    required this.sample,
  });

  final LayoutResult layout;
  final double width;
  final LayoutResult sample;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grid = sample.standards.grid;
    final entries = <String, String>{
      'width class': sample.standards.widthClass.name,
      'columns': grid.columns.toString(),
      'margin / gutter':
          '${grid.margin.toStringAsFixed(0)} / ${grid.gutter.toStringAsFixed(0)}',
      'max content': grid.maxContentWidth?.toStringAsFixed(0) ?? '—',
      'panes': sample.standards.recommendedPanes.toString(),
      'touch': sample.standards.minTouchTarget.toStringAsFixed(0),
    };

    return Card(
      child: Padding(
        padding: EdgeInsets.all(grid.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${width.toStringAsFixed(0)} wide',
              style: theme.textTheme.headlineSmall,
            ),
            Text(
              'actual window ${layout.metrics.width.toStringAsFixed(0)} × '
              '${layout.metrics.height.toStringAsFixed(0)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            for (final entry in entries.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: _Fact(label: entry.key, value: entry.value),
              ),
          ],
        ),
      ),
    );
  }
}

/// 第三栏：选中宽度的栅格预览。
class _GridPreview extends StatelessWidget {
  const _GridPreview({required this.width, required this.sample});

  final double width;
  final LayoutResult sample;

  @override
  Widget build(BuildContext context) {
    final grid = sample.standards.grid;
    final span = (grid.columns / 3).ceil();
    return Card(
      child: Padding(
        padding: EdgeInsets.all(grid.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Grid · ${width.toStringAsFixed(0)} → ${grid.columns} columns',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: LayoutGrid(
                  spec: grid,
                  children: <Widget>[
                    for (var i = 0; i < 6; i++)
                      LayoutGridTile(
                        span: span,
                        child: Container(
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('${i + 1}'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({
    required this.layout,
    required this.facts,
    required this.inheritsParent,
  });

  final LayoutResult layout;
  final HarmonyWindowFacts facts;
  final bool inheritsParent;

  @override
  Widget build(BuildContext context) {
    final metrics = layout.metrics;
    final grid = layout.standards.grid;
    final quirks = layout.standards.quirks;
    final entries = <String, String>{
      'platform': layout.platform.id,
      'spec': layout.platform.specSource,
      'root': layout.platform.rootId,
      'parent': layout.platform.parent?.id ?? '—',
      'inherits parent': inheritsParent ? 'yes' : 'no',
      'window':
          '${metrics.width.toStringAsFixed(0)} × '
          '${metrics.height.toStringAsFixed(0)} @'
          '${metrics.devicePixelRatio.toStringAsFixed(1)}x',
      'width class': layout.standards.widthClass.name,
      'family': layout.family.name,
      'form factor': metrics.formFactor?.name ?? '—',
      'panes': layout.standards.recommendedPanes.toString(),
      'columns': grid.columns.toString(),
      'margin / gutter':
          '${grid.margin.toStringAsFixed(0)} / '
          '${grid.gutter.toStringAsFixed(0)}',
      'max content': grid.maxContentWidth?.toStringAsFixed(0) ?? '—',
      'touch': layout.standards.minTouchTarget.toStringAsFixed(0),
      'aspect': layout.aspect?.name ?? '—',
      'height class': layout.heightClass?.name ?? '—',
      'size class': layout.sizeClass?.name ?? '—',
      'split panes': quirks.maxSplitPanes.toString(),
      'in-app dual': quirks.supportsInAppDualPane ? 'yes' : 'no',
      'split status bar': quirks.splitStatusBar.name,
      'posture api': quirks.postureApi.name,
      'posture':
          '${metrics.posture.name}'
          '${metrics.rawPostureCode == null ? '' : ' (${metrics.rawPostureCode})'}',
      'reserved': '${metrics.reservedRegions.length}',
      'width bp': '${facts.widthBreakpoint ?? '—'}',
      'height bp': '${facts.heightBreakpoint ?? '—'}',
      'display mode': '${facts.displayMode ?? '—'}',
      'channel': facts.available ? 'live' : 'unavailable',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Wrap(
          spacing: 16,
          runSpacing: 6,
          children: <Widget>[
            for (final entry in entries.entries)
              _Fact(label: entry.key, value: entry.value),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RichText(
      text: TextSpan(
        style: theme.textTheme.bodySmall,
        children: <InlineSpan>[
          TextSpan(
            text: '$label ',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// 两个边界条件：无界约束回退 MediaQuery、窄容器按可用宽度夹紧。
class _EdgeCases extends StatelessWidget {
  const _EdgeCases({required this.layout});

  final LayoutResult layout;

  @override
  Widget build(BuildContext context) {
    final grid = layout.standards.grid;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Unbounded width → MediaQuery fallback',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 44,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: LayoutGrid(
                  spec: grid,
                  children: <Widget>[
                    for (var i = 0; i < 4; i++)
                      LayoutGridTile(
                        span: (grid.columns / 2).ceil(),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          color: Theme.of(
                            context,
                          ).colorScheme.secondaryContainer,
                          child: Text('tile ${i + 1}'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'contentWidth(300) = ${grid.contentWidth(300).toStringAsFixed(0)}'
              ' · contentWidth(4000) = ${grid.contentWidth(4000).toStringAsFixed(0)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
