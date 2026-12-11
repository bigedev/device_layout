# device_layout

[English](https://github.com/bigedev/device_layout/blob/main/README.md) | 简体中文

面向 `harmony` / `android` / `apple` 的窗口尺寸驱动布局标准库。同一套 API 回答「这个窗口适用哪套布局标准」——档位、栅格、栏数、最小触控尺寸与折叠几何，全部来自各平台官方规范的同一套事实。

## 为什么

三个平台族正在收敛到同一条原则：**布局的事实源是窗口，不是设备。**

- `harmony` 按窗口宽度与高宽比定义断点；分屏、悬浮窗下的窗口已经不等于屏幕。
- `android` 的 `WindowSizeClass` 基于窗口而非屏幕。
- `apple` 的 HIG 要求按尺寸类别与可用空间布局，并明确禁止用 `userInterfaceIdiom` 或尺寸类别反推机型。

因此窗口驱动的库能扛住转屏、分屏、拖窗口和新机型；设备驱动的库不能。

三套规范又存在无法取平均的差异：`harmony` 的 `xl` 起点是 1440vp，`android` 的 `extraLarge` 起点是 1600dp，`apple` 根本不公开数值阈值。所以本库不把它们合成一套「兼容」数值：明确选平台，保留各族阈值的原值，某平台族未定义的维度就返回缺失，不猜。

## 提供什么

- **一个决策对象。** 设备族（手机 / 平板 / PC）与解析后的平台组合，得到 `LayoutStandards`：宽度档位、栅格（列数 / margin / gutter / 内容上限）、建议栏数、最小触控尺寸与平台差异项。
- **形态可声明。** `family` 默认按短边推断，应用可以声明 `formFactor`——这是区分桌面窗口与同尺寸平板的唯一可靠办法。
- **两级平台派生。** 基础平台是 `harmony` / `android` / `apple`；派生平台（`osta` / `honor` / `vivo` / `xiaomi` / `oppo` 等）全继承，覆写必须有出处。派生平台的父级只能是基础平台，第三级在构造时直接失败。
- **只读窗口快照。** `WindowMetrics` 携带原始宽高、高宽比带、折叠姿态、连续铰链角度与保留区（折痕 / 铰链 / 摄像头遮挡）。
- **空间滞回与时间防抖**，避免窗口停在边界时布局来回跳，同时档位变化时组件树与状态保持不变。
- **全程逻辑像素。** vp / dp / pt 与 Flutter 逻辑像素数值 1:1；物理像素只出现在平台通道入口，以及显式的 `logicalPixelsToPhysical` / `physicalPixelsToLogical` 换算中。

## 不做什么

| 不做 | 理由 |
|---|---|
| 机型 → 布局映射 | 与「窗口才是事实源」冲突；Apple 也禁止用尺寸类别反推机型 |
| 机型数据库 | 机型只会越来越多；设备表属于测试矩阵，不进运行时判据 |
| 跨平台取交集 / 取最大阈值 | 不对应任何官方规范，出问题无从对照 |
| 每种折叠姿态写一套布局 | 栏数由宽度档位决定，姿态只驱动提示与特殊交互 |
| 像素缩放（`16.w` 那种） | 与固定逻辑像素 + 8 网格冲突；只提供纯单位换算 |
| 设备信息查询、UI 皮肤、输入模态适配 | 属于其它库，或与本库正交 |

## 安装

```bash
dart pub add device_layout
```

或手工加依赖：

```yaml
dependencies:
  device_layout: ^0.1.0
```

## 用法

在组件树顶部注入一次平台，下面都只读快照：

```dart
DeviceLayoutScope(
  config: const DeviceLayoutConfig(
    platform: PlatformSpecs.auto,        // 或 .harmony / .android / .apple
    derived: DerivedPlatforms.auto,       // 或 .osta / .honor / .oppo / null
    hysteresis: 8,                        // 逻辑像素
    debounce: Duration(milliseconds: 150),
  ),
  formFactor: null,                     // 桌面窗口传 DeviceFamily.desktop；null = 按短边推断
  child: MaterialApp(/* ... */),
);
```

读取当前窗口的标准：

```dart
final d = DeviceLayout.of(context);
d.family;                    // handset / tablet / desktop（声明优先，否则短边派生）
d.standards.widthClass;      // xSmall … extraLarge（仅族内可比）
d.standards.grid.columns;    // 按平台与窗口取 4 / 8 / 12
d.standards.recommendedPanes;// 1 / 2 / 3
d.standards.minTouchTarget;  // 48vp / 48dp / 44pt，平台建议下限，不代表本平台有触控
d.metrics.posture;           // 折叠姿态，或缺失
d.metrics.hingeAngleDegrees; // 连续角度，不支持时为 null
d.metrics.reservedRegions;   // 折痕 / 铰链 / 摄像头遮挡
d.metrics.formFactor;        // 声明的形态，未声明为 null
d.platform.id;               // 如 'osta'
d.platform.rootId;           // 如 'harmony'
d.platform.specSource;       // 'harmony' / 'material' / 'cupertino'：数值出自哪份规范
```

上面所有尺寸都是 Flutter 逻辑像素。伴生包（`device_layout_harmony`、`device_layout_apple`、`device_layout_android`）把折叠姿态、铰链角度与保留区数据喂进同一份快照；核心库无原生依赖，桌面 / iOS / Android / Web 都能编译。

### 桌面窗口

桌面应用用的是同一套窗口逻辑，只是数值来源不同。形态声明一次即可——纯几何分不开 iPad 与同尺寸的桌面窗口，不声明的话 1366×768 的窗口会落到 `tablet`：

```dart
DeviceLayoutScope(
  config: const DeviceLayoutConfig(platform: PlatformSpecs.auto),
  formFactor: DeviceFamily.desktop,
  child: MaterialApp(/* ... */),
);
```

`formFactor` 只改 `family` 这一个标签：档位、栅格、栏数仍按窗口宽度算，从 400 拖到 2400 的表现与不声明时完全一致。Windows / Linux 上 `PlatformSpecs.auto` 落到 `android`，它的 600 / 840 / 1200 / 1600 就是 Material 3 的窗口尺寸类别，也是跨平台最中性的桌面基线；要说明「这套数值出自哪里」读 `d.platform.specSource`（Windows / Linux 为 `material`，macOS 为 `cupertino`，鸿蒙为 `harmony`）。宽窗口还需要自己定内容上限——`android` 的栅格不带 `maxContentWidth`——写在 `PlatformOverrides.gridFor` 里并附 `source`。

0.1.0 刻意不提供独立的 `windows` 平台：Windows 有自己的官方断点（640 / 1008 epx，按应用窗口量），要对齐它应该是新增一个带这套官方数值的基础平台，而不是把桌面窗口套到 `apple` 那套非官方兜底阈值上。

## 示例

`example/` 是可运行应用：启动时按运行环境自动选平台（鸿蒙 `ohos` → `harmony`，安卓 → `android`，
iOS / macOS → `apple`），也可以用分段控件强制覆盖。列表是宽度样本（320 … 1920），每行显示该宽度在当前
平台下的档位与列数，点开详情是这一宽度的完整标准；事实面板展示当前窗口的解析结果，1 / 2 / 3 栏来自
`recommendedPanes`，备注输入、计数器与列表位置在每次切换后都保留。

示例同时依赖 `device_layout_harmony`，所以鸿蒙真机上事实面板会多出姿态、保留区、断点原值与
`channel live`；其他平台通道不可用，这几项显示为降级值。

## 许可

MIT — 见 [LICENSE](https://github.com/bigedev/device_layout/blob/main/LICENSE)。
