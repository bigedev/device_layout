import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_layout/device_layout.dart';

LayoutResult resolveFor(
  PlatformSpec platform, {
  required double width,
  double height = 1000,
  double dpr = 1.0,
  WindowPosture posture = WindowPosture.notFoldable,
  int? rawPostureCode,
  double? hingeAngleDegrees,
  List<Rect> reservedRegions = const <Rect>[],
  SizeClass? sizeClass,
  DeviceFamily? formFactor,
  PlatformOverrides? overrides,
  double hysteresis = 8,
}) {
  final config = DeviceLayoutConfig(
    platform: platform,
    hysteresis: hysteresis,
    overrides: overrides,
  );
  return LayoutResolver(config: config).resolve(
        WindowMetrics(
          size: Size(width, height),
          posture: posture,
          rawPostureCode: rawPostureCode,
          hingeAngleDegrees: hingeAngleDegrees,
          reservedRegions: reservedRegions,
          devicePixelRatio: dpr,
          horizontalSizeClass: sizeClass,
          formFactor: formFactor,
        ),
      );
}

void main() {
  group('宽度档位边界（§9.1）', () {
    test('harmony 319/320/599/600/839/840/1439/1440', () {
      final p = PlatformSpecs.harmony;
      expect(p.widthClassFor(319), WindowWidthClass.xSmall);
      expect(p.widthClassFor(320), WindowWidthClass.compact);
      expect(p.widthClassFor(599), WindowWidthClass.compact);
      expect(p.widthClassFor(600), WindowWidthClass.medium);
      expect(p.widthClassFor(839), WindowWidthClass.medium);
      expect(p.widthClassFor(840), WindowWidthClass.expanded);
      expect(p.widthClassFor(1439), WindowWidthClass.expanded);
      expect(p.widthClassFor(1440), WindowWidthClass.extraLarge);
    });

    test('android 599/600/839/840/1199/1200/1599/1600', () {
      final p = PlatformSpecs.android;
      expect(p.widthClassFor(599), WindowWidthClass.compact);
      expect(p.widthClassFor(600), WindowWidthClass.medium);
      expect(p.widthClassFor(839), WindowWidthClass.medium);
      expect(p.widthClassFor(840), WindowWidthClass.expanded);
      expect(p.widthClassFor(1199), WindowWidthClass.expanded);
      expect(p.widthClassFor(1200), WindowWidthClass.large);
      expect(p.widthClassFor(1599), WindowWidthClass.large);
      expect(p.widthClassFor(1600), WindowWidthClass.extraLarge);
    });
  });

  group('维度能力（§9.1）', () {
    test('高宽比边界与反向实现校验（harmony）', () {
      final t = PlatformSpecs.harmony.aspect!;
      expect(t.of(0.799), WindowAspect.landscape);
      expect(t.of(0.8), WindowAspect.square);
      expect(t.of(1.199), WindowAspect.square);
      expect(t.of(1.2), WindowAspect.portrait);

      // 反向实现（高÷宽 < 0.8 判 portrait）必须在边界失败。
      expect(t.of(0.799) == WindowAspect.portrait, isFalse);
    });

    test('android 高度类 479/480/899/900', () {
      final t = PlatformSpecs.android.height!;
      expect(t.of(479), WindowHeightClass.compact);
      expect(t.of(480), WindowHeightClass.medium);
      expect(t.of(899), WindowHeightClass.medium);
      expect(t.of(900), WindowHeightClass.expanded);
    });

    test('缺失维度返回 null，不用最近的一家补', () {
      final android = resolveFor(PlatformSpecs.android, width: 800);
      expect(android.aspect, isNull);
      expect(android.heightClass, isNotNull);

      final harmony = resolveFor(PlatformSpecs.harmony, width: 800);
      expect(harmony.aspect, isNotNull);
      expect(harmony.heightClass, isNull);

      final apple = resolveFor(PlatformSpecs.apple, width: 768);
      expect(apple.aspect, isNull);
      expect(apple.heightClass, isNull);
    });
  });

  group('跨平台族不可比（§9.1）', () {
    test('1500：harmony → extraLarge，android → large', () {
      expect(resolveFor(PlatformSpecs.harmony, width: 1500).widthClass,
          WindowWidthClass.extraLarge);
      expect(resolveFor(PlatformSpecs.android, width: 1500).widthClass,
          WindowWidthClass.large);
    });

    test('768×1024：apple 读尺寸类别 regular；android 是 medium', () {
      final apple = resolveFor(PlatformSpecs.apple,
          width: 768, height: 1024, sizeClass: SizeClass.regular);
      final android = resolveFor(PlatformSpecs.android, width: 768, height: 1024);
      expect(apple.sizeClass, SizeClass.regular);
      expect(apple.widthClass, WindowWidthClass.expanded);
      expect(android.widthClass, WindowWidthClass.medium);
    });
  });

  group('设备族与标准组合（§9.1）', () {
    test('短边 599/600/899/900', () {
      expect(familyForShortSide(599), DeviceFamily.handset);
      expect(familyForShortSide(600), DeviceFamily.tablet);
      expect(familyForShortSide(899), DeviceFamily.tablet);
      expect(familyForShortSide(900), DeviceFamily.desktop);
    });

    test('转屏 374×827 ↔ 827×374：family 不变，aspect 翻转', () {
      final portrait = resolveFor(PlatformSpecs.harmony, width: 374, height: 827);
      final landscape = resolveFor(PlatformSpecs.harmony, width: 827, height: 374);
      expect(portrait.family, DeviceFamily.handset);
      expect(landscape.family, DeviceFamily.handset);
      expect(portrait.aspect, WindowAspect.portrait);
      expect(landscape.aspect, WindowAspect.landscape);
      expect(portrait.hasShortHeight, isFalse);
      expect(landscape.hasShortHeight, isTrue);
    });

    test('同一窗口 family 相同但标准按平台不同', () {
      final android = resolveFor(PlatformSpecs.android, width: 1000);
      final harmony = resolveFor(PlatformSpecs.harmony, width: 1000);
      expect(android.family, harmony.family);
      expect(android.standards.minTouchTarget, 48);
      expect(harmony.standards.minTouchTarget, 48);
      expect(resolveFor(PlatformSpecs.apple, width: 1000).standards.minTouchTarget, 44);
    });

    test('formFactor 覆盖短边推断：桌面窗口不再被叫成平板', () {
      // 1366×768 / 1024×768 的桌面窗口，短边 768 会被推成平板。
      expect(resolveFor(PlatformSpecs.android, width: 1366, height: 768).family,
          DeviceFamily.tablet);
      expect(
        resolveFor(PlatformSpecs.android,
                width: 1366, height: 768, formFactor: DeviceFamily.desktop)
            .family,
        DeviceFamily.desktop,
      );

      // 同一尺寸的 iPad 仍然是平板：几何分不开，只能靠外部声明。
      expect(
        resolveFor(PlatformSpecs.apple, width: 1024, height: 768).family,
        DeviceFamily.tablet,
      );
      expect(
        resolveFor(PlatformSpecs.apple,
                width: 1024, height: 768, formFactor: DeviceFamily.desktop)
            .family,
        DeviceFamily.desktop,
      );

      // 形态只改标签，不动档位 / 栅格 / 栏数。
      final hinted = resolveFor(PlatformSpecs.android,
          width: 1366, height: 768, formFactor: DeviceFamily.desktop);
      final guessed = resolveFor(PlatformSpecs.android, width: 1366, height: 768);
      expect(hinted.standards.widthClass, guessed.standards.widthClass);
      expect(hinted.standards.grid.columns, guessed.standards.grid.columns);
      expect(hinted.standards.recommendedPanes, guessed.standards.recommendedPanes);
    });
  });

  group('平台派生（§9.1）', () {
    test('specSource 说明数值来源，派生平台沿用父平台', () {
      expect(PlatformSpecs.harmony.specSource, 'harmony');
      expect(PlatformSpecs.android.specSource, 'material');
      expect(PlatformSpecs.apple.specSource, 'cupertino');
      expect(DerivedPlatforms.osta.specSource, 'harmony');
      expect(DerivedPlatforms.honor.specSource, 'material');
      expect(DerivedPlatforms.vivo.specSource, 'material');
    });

    test('osta 全继承 harmony（字段逐项相等）', () {
      expect(DerivedPlatforms.osta.rootId, 'harmony');
      expect(DerivedPlatforms.osta.widthThresholds,
          equals(PlatformSpecs.harmony.widthThresholds));
      expect(DerivedPlatforms.osta.widthBands,
          equals(PlatformSpecs.harmony.widthBands));
      expect(DerivedPlatforms.osta.supports,
          equals(PlatformSpecs.harmony.supports));
      expect(DerivedPlatforms.osta.gridFor(700),
          PlatformSpecs.harmony.gridFor(700));
    });

    test('honor / xiaomi / oppo 只改 quirks，阈值与栅格全继承 android', () {
      for (final derived in [
        DerivedPlatforms.honor,
        DerivedPlatforms.xiaomi,
        DerivedPlatforms.oppo,
      ]) {
        expect(derived.rootId, 'android');
        expect(derived.widthThresholds,
            equals(PlatformSpecs.android.widthThresholds));
        expect(derived.gridFor(700), PlatformSpecs.android.gridFor(700));
        expect(derived.supports, equals(PlatformSpecs.android.supports));
      }
      expect(DerivedPlatforms.honor.quirks.splitStatusBar,
          SplitStatusBarPolicy.hidden);
      expect(DerivedPlatforms.honor.quirks.maxSplitPanes, 2);
      expect(DerivedPlatforms.xiaomi.quirks.splitStatusBar,
          SplitStatusBarPolicy.unknown);
      expect(DerivedPlatforms.oppo.quirks.maxSplitPanes, 2);
      expect(DerivedPlatforms.oppo.quirks.supportsInAppDualPane, isTrue);
      expect(DerivedPlatforms.oppo.quirks.splitStatusBar,
          SplitStatusBarPolicy.unknown);
      expect(DerivedPlatforms.oppo.quirks.note, contains('OPPO'));

      // 端到端：派生平台经 resolver 解析后是 android 的标准 + oppo 的 quirks
      final resolved = resolveFor(DerivedPlatforms.oppo, width: 700);
      expect(resolved.platform.id, 'oppo');
      expect(resolved.platform.rootId, 'android');
      expect(resolved.standards.grid.columns, 8);
      expect(resolved.standards.grid, PlatformSpecs.android.gridFor(700));
      expect(resolved.standards.quirks.supportsInAppDualPane, isTrue);

      // 文档用法：基础平台 + derived 一起给，解析结果取派生平台
      final viaDerived = LayoutResolver(
        config: DeviceLayoutConfig(
          platform: PlatformSpecs.android,
          derived: DerivedPlatforms.oppo,
        ),
      ).resolve(
        const WindowMetrics(size: Size(700, 1000)),
      );
      expect(viaDerived.platform.id, 'oppo');
      expect(viaDerived.standards.grid.columns, 8);
      expect(DerivedPlatforms.byId('oppo'), same(DerivedPlatforms.oppo));
    });

    test('vivo 在 523/524 与 919/920 切列，android 不切', () {
      expect(DerivedPlatforms.vivo.gridFor(523).columns, 4);
      expect(DerivedPlatforms.vivo.gridFor(524).columns, 8);
      expect(DerivedPlatforms.vivo.gridFor(919).columns, 8);
      expect(DerivedPlatforms.vivo.gridFor(920).columns, 12);
      expect(DerivedPlatforms.vivo.widthThresholds,
          equals(PlatformSpecs.android.widthThresholds));
      expect(PlatformSpecs.android.gridFor(523).columns, 4);
      expect(PlatformSpecs.android.gridFor(524).columns, 4);
      expect(PlatformSpecs.android.gridFor(600).columns, 8);
    });

    test('覆写必须有出处（断言）', () {
      expect(
        () => DerivedPlatform(
          id: 'bad',
          parent: PlatformSpecs.android,
          widthThresholds: const <double>[600, 900, 1200, 1600],
          quirks: PlatformSpecs.android.quirks,
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('派生平台禁止跨族（parent 必须是 BasePlatform）', () {
      // 编译期约束：把 DerivedPlatform 传给 parent 无法通过静态类型检查。
      // 这里用运行时构造反向验证 parent 固定为 BasePlatform 语义。
      expect(DerivedPlatforms.vivo.parent, isA<BasePlatform>());
      expect(DerivedPlatforms.osta.parent, isA<BasePlatform>());
    });

    test('维度只减不增 + 收窄必须有出处', () {
      expect(
        () => DerivedPlatform(
          id: 'wide',
          parent: PlatformSpecs.harmony,
          supports: const <WindowDimension>{WindowDimension.heightClass},
          quirks: PlatformSpecs.harmony.quirks,
          source: '测试',
        ),
        throwsA(isA<AssertionError>()),
      );
      final narrowed = DerivedPlatform(
        id: 'narrow',
        parent: PlatformSpecs.apple,
        supports: const <WindowDimension>{WindowDimension.sizeClass},
        quirks: PlatformSpecs.apple.quirks,
        source: '测试',
      );
      expect(narrowed.supportsDimension(WindowDimension.hingeAngle), isFalse);
      expect(
        () => DerivedPlatform(
          id: 'narrow2',
          parent: PlatformSpecs.apple,
          supports: const <WindowDimension>{WindowDimension.sizeClass},
          quirks: PlatformSpecs.apple.quirks,
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('单位与 dpr（§9.1）', () {
    test('判定与 dpr 无关；换算可逆', () {
      for (final dpr in [1.0, 2.0, 3.0]) {
        final r = resolveFor(PlatformSpecs.harmony, width: 838, dpr: dpr);
        expect(r.widthClass, WindowWidthClass.medium);
        expect(r.standards.grid, PlatformSpecs.harmony.gridFor(838));
        expect(r.logicalPixelsToPhysical(16), 16 * dpr);
        expect(r.physicalPixelsToLogical(64 * dpr), 64);
      }
    });
  });

  group('空间滞回（§9.1）', () {
    test('834→838→842→838→834 只在 842 切一次', () {
      final resolver = WidthClassResolver(
        PlatformSpecs.harmony.widthThresholds,
        PlatformSpecs.harmony.widthBands,
        hysteresis: 8,
      );
      resolver.seed(WindowWidthClass.medium);
      final seen = <WindowWidthClass>[
        resolver.resolve(834),
        resolver.resolve(838),
        resolver.resolve(842),
        resolver.resolve(838),
        resolver.resolve(834),
      ];
      expect(seen, [
        WindowWidthClass.medium,
        WindowWidthClass.medium,
        WindowWidthClass.expanded,
        WindowWidthClass.expanded,
        WindowWidthClass.expanded,
      ]);
    });
  });

  group('姿态原值与角度（§9.1）', () {
    test('harmony 1/2/3/11/12/13/21/22/23', () {
      expect(postureFromHarmonyStatus(1), WindowPosture.unfolded);
      expect(postureFromHarmonyStatus(2), WindowPosture.folded);
      expect(postureFromHarmonyStatus(3), WindowPosture.halfOpened);
      for (final code in [11, 12, 13, 21, 22, 23]) {
        expect(postureFromHarmonyStatus(code), WindowPosture.combined);
      }
    });

    test('android / apple 与角度', () {
      expect(postureFromFoldingFeature(0), WindowPosture.unfolded);
      expect(postureFromFoldingFeature(1), WindowPosture.halfOpened);
      expect(postureFromHingeState('closed'), WindowPosture.folded);
      expect(postureFromHingeState('partiallyOpen'), WindowPosture.halfOpened);
      expect(postureFromHingeState('fullyOpen'), WindowPosture.unfolded);

      for (final angle in [0.0, 90.0, 179.0]) {
        final r = resolveFor(PlatformSpecs.apple,
            width: 800,
            posture: WindowPosture.halfOpened,
            hingeAngleDegrees: angle);
        expect(r.metrics.hingeAngleDegrees, angle);
        expect(r.widthClass, isNotNull);
      }
      final noAngle = resolveFor(PlatformSpecs.apple, width: 800);
      expect(noAngle.metrics.hingeAngleDegrees, isNull);
    });
  });

  group('栅格几何（§9.1）', () {
    test('harmony 内容上限 2220 与窄容器夹紧', () {
      final spec = HarmonyGrid.forWidth(2400);
      expect(spec.maxContentWidth, 2220);
      expect(spec.contentWidth(2400), 2220);
      expect(spec.contentWidth(4000), 2220);
      final narrow = HarmonyGrid.forWidth(340);
      expect(narrow.contentWidth(340), equals(308.0));
      expect(narrow.contentWidth(340, availableWidth: 300), 300);
    });

    test('分隔符：Rect 保留区原样可读', () {
      final rect = Rect.fromLTWH(0, 0, 10, 20);
      final r = resolveFor(PlatformSpecs.harmony,
          width: 800, reservedRegions: <Rect>[rect]);
      expect(r.metrics.reservedRegions, equals(<Rect>[rect]));
      expect(HingeSafeArea.insetsFor(const <Rect>[], const Size(800, 600),
          EdgeInsets.zero), EdgeInsets.zero);
    });
  });

  group('LayoutStandards 组合', () {
    test('(tablet, android) 与 (tablet, harmony) 各自符合平台', () {
      final android = resolveFor(PlatformSpecs.android, width: 1000, height: 800);
      final harmony = resolveFor(PlatformSpecs.harmony, width: 1000, height: 800);
      expect(android.family, DeviceFamily.tablet);
      expect(harmony.family, DeviceFamily.tablet);
      expect(android.standards.grid.columns, 12);
      expect(harmony.standards.grid.columns, 12);
      expect(android.standards.grid.maxContentWidth, isNull);
      expect(harmony.standards.grid.maxContentWidth, 2220);
      expect(android.standards.platform.id, 'android');
      expect(harmony.standards.platform.id, 'harmony');
    });
  });

  group('伴生包注入口（§7.1）', () {
    Widget host(Widget child) => MediaQuery(
          data: const MediaQueryData(size: Size(800, 1000)),
          child: child,
        );

    testWidgets('DeviceLayoutScope.formFactor 覆盖短边推断', (tester) async {
      LayoutResult? captured;
      await tester.pumpWidget(host(
        DeviceLayoutScope(
          config: const DeviceLayoutConfig(
            platform: PlatformSpecs.android,
            debounce: Duration.zero,
          ),
          formFactor: DeviceFamily.desktop,
          child: Builder(builder: (context) {
            captured = DeviceLayout.of(context);
            return const SizedBox();
          }),
        ),
      ));

      // 800×1000 短边 800 本来是平板。
      expect(captured!.metrics.formFactor, DeviceFamily.desktop);
      expect(captured!.family, DeviceFamily.desktop);
    });

    testWidgets('DeviceLayoutNativeFacts 写入姿态、原值与保留区', (tester) async {
      final regions = <Rect>[const Rect.fromLTWH(0, 300, 800, 10)];
      LayoutResult? captured;
      await tester.pumpWidget(host(
        DeviceLayoutNativeFacts(
          posture: WindowPosture.halfOpened,
          rawPostureCode: 3,
          reservedRegions: regions,
          child: DeviceLayoutScope(
            config: const DeviceLayoutConfig(
              platform: PlatformSpecs.harmony,
              debounce: Duration.zero,
            ),
            child: Builder(builder: (context) {
              captured = DeviceLayout.of(context);
              return const SizedBox();
            }),
          ),
        ),
      ));

      expect(captured!.metrics.posture, WindowPosture.halfOpened);
      expect(captured!.metrics.rawPostureCode, 3);
      expect(captured!.metrics.reservedRegions, regions);
    });

    testWidgets('没有伴生包时姿态退回 notFoldable', (tester) async {
      LayoutResult? captured;
      await tester.pumpWidget(host(
        DeviceLayoutScope(
          config: const DeviceLayoutConfig(
            platform: PlatformSpecs.harmony,
            debounce: Duration.zero,
          ),
          child: Builder(builder: (context) {
            captured = DeviceLayout.of(context);
            return const SizedBox();
          }),
        ),
      ));

      expect(captured!.metrics.posture, WindowPosture.notFoldable);
      expect(captured!.metrics.reservedRegions, isEmpty);
    });

    testWidgets('HingeSafeArea 随保留区更新重绘', (tester) async {
      final regions = ValueNotifier<List<Rect>>(const <Rect>[]);
      addTearDown(regions.dispose);

      await tester.pumpWidget(host(
        ValueListenableBuilder<List<Rect>>(
          valueListenable: regions,
          builder: (context, value, child) => DeviceLayoutNativeFacts(
            reservedRegions: value,
            child: child!,
          ),
          child: DeviceLayoutScope(
            config: const DeviceLayoutConfig(
              platform: PlatformSpecs.harmony,
              debounce: Duration.zero,
            ),
            child: const HingeSafeArea(child: SizedBox.expand()),
          ),
        ),
      ));

      expect(find.byType(Padding), findsNothing);

      regions.value = <Rect>[const Rect.fromLTWH(300, 0, 200, 20)];
      await tester.pump();

      final padding = tester.widget<Padding>(find.byType(Padding));
      expect(padding.padding, const EdgeInsets.only(top: 20));
    });
  });
}
