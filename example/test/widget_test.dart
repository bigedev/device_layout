import 'package:device_layout/device_layout.dart';
import 'package:device_layout_example/main.dart';
import 'package:device_layout_example/os_name_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('平台探测：认识的系统按各自平台，其余按 android', () {
    expect(detectPlatform('ohos'), same(PlatformSpecs.harmony));
    expect(detectPlatform('android'), same(PlatformSpecs.android));
    expect(detectPlatform('ios'), same(PlatformSpecs.apple));
    expect(detectPlatform('macos'), same(PlatformSpecs.apple));
    expect(detectPlatform('windows'), same(PlatformSpecs.android));
    expect(detectPlatform('linux'), same(PlatformSpecs.android));
    expect(detectPlatform('web'), same(PlatformSpecs.android));
  });

  test('Web 上按宿主系统取平台', () {
    expect(nameForTargetPlatform(TargetPlatform.macOS), 'macos');
    expect(nameForTargetPlatform(TargetPlatform.iOS), 'ios');
    expect(nameForTargetPlatform(TargetPlatform.android), 'android');
    expect(nameForTargetPlatform(TargetPlatform.windows), 'windows');
    expect(nameForTargetPlatform(TargetPlatform.linux), 'linux');
    expect(nameForTargetPlatform(TargetPlatform.fuchsia), 'web');

    // 串起来：浏览器跑在 macOS 上 → apple，跑在 Windows 上 → 兜底 android。
    expect(
      detectPlatform(nameForTargetPlatform(TargetPlatform.macOS)),
      same(PlatformSpecs.apple),
    );
    expect(
      detectPlatform(nameForTargetPlatform(TargetPlatform.windows)),
      same(PlatformSpecs.android),
    );
  });
  Future<void> pumpAt(
    WidgetTester tester,
    Size size, {
    BasePlatform platform = PlatformSpecs.android,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ExampleApp(initialPlatform: platform));
    await tester.pumpAndSettle();
  }

  testWidgets('宽窗口：宽度样本列表 + 选中宽度的详情', (tester) async {
    await pumpAt(tester, const Size(800, 1400));

    expect(find.text('device_layout'), findsOneWidget);
    expect(find.byType(ListTile), findsWidgets);

    // 默认选中 320：列表一行标题、详情一栏标题。
    expect(find.text('320'), findsOneWidget);
    expect(find.text('320 wide'), findsOneWidget);
    // 每一行的副标题就是该宽度在当前平台下的档位与列数。
    expect(find.text('compact · 4 col'), findsWidgets);
  });

  testWidgets('点另一行后详情跟着换', (tester) async {
    await pumpAt(tester, const Size(800, 1400));

    // 列表只占 320 高，先把 700 那一行滚进视野。
    await tester.drag(find.byType(ListView).last, const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.text('700'));
    await tester.pumpAndSettle();

    expect(find.text('700 wide'), findsOneWidget);
    expect(find.text('320 wide'), findsNothing);
    // android 在 700 宽是 medium / 8 列，与 320 的 compact / 4 列不同。
    expect(find.text('medium · 8 col'), findsWidgets);
  });

  testWidgets('窄窗口：只有列表一栏，点开进详情页', (tester) async {
    await pumpAt(tester, const Size(360, 1400));

    expect(find.text('320'), findsOneWidget);
    expect(find.text('320 wide'), findsNothing);
    expect(find.byType(VerticalDivider), findsNothing);

    await tester.tap(find.text('320'));
    await tester.pumpAndSettle();

    // 压栈后的详情页：标题栏是 'width sample'，卡片标题是宽度。
    expect(find.text('width sample'), findsOneWidget);
    expect(find.text('320 wide'), findsOneWidget);
  });

  testWidgets('三栏：栅格预览跟随选中宽度', (tester) async {
    await pumpAt(tester, const Size(1400, 1400));

    expect(find.byType(VerticalDivider), findsNWidgets(2));
    expect(find.text('Grid · 320 → 4 columns'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -240));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('1440'));
    await tester.pumpAndSettle();

    // android 在 1440 宽是 large / 12 列。
    expect(find.text('Grid · 1440 → 12 columns'), findsOneWidget);
  });

  testWidgets('切换平台与派生平台不丢页面状态', (tester) async {
    await pumpAt(
      tester,
      const Size(900, 1400),
      platform: PlatformSpecs.harmony,
    );

    await tester.enterText(find.byKey(const Key('note')), 'hello');
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('counter 1'), findsOneWidget);

    await tester.tap(find.text('android'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('hello'), findsOneWidget);
    expect(find.text('counter 1'), findsOneWidget);

    await tester.tap(find.text('derived: none'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('derived: vivo').last);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('hello'), findsOneWidget);
  });
}
