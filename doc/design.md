# device_layout 设计文档

> 状态：**草案 v0.12**（2026-12-11）｜ 包名 / 仓库名：`device_layout` ｜ 目标仓库：`atomgit.com/eltoro/device_layout` ｜ 首个版本：`0.1.0`
>
> 本文档是决策文档，不是 API 手册。带 ⚠️ 的条目表示**没有官方依据或未经真机验证**，实施前必须复核。当前只维护中文版；对外发布时再按社区规范拆中英双份。
>
> **v0.12 相对 v0.11 的变化**：补上桌面窗口的两处缺口。① `specSource`：`id` 是平台身份、`specSource` 是数值来源的规范名（`harmony` / `material` / `cupertino`），桌面窗口上两者正好不同（Windows / Linux 是 `android` + `material`），界面与埋点不再把平台 id 当规范名用；② `WindowMetrics.formFactor` 与 `DeviceLayoutScope(formFactor: ...)`：形态可以由应用声明，null 才按短边推断——纯几何分不开 iPad 与同尺寸桌面窗口。新增 §3.10 说明桌面应用的接法、内容上限与「为什么不为桌面单开平台」。
>
> **v0.11 相对 v0.10 的变化**：更正 `apple` 的触控口径。触控自 MacBook Pro（PROLED XDR 显示屏，M5 Pro / M5 Max）起成为**机型能力**：同一份官方机型对比里，PROLED XDR 机型写「触控屏」、mini-LED 机型写「触控屏不适用」，两者跑同一个 macOS。因此 `minTouchTarget: 44` 保持为平台建议下限，不新增 `touch` 维度，也不从 `apple` 派生 `ios` / `ipados` / `macos`——按系统拆分会让平台对其中一条产品线必然写错。
>
> **v0.10 相对 v0.9 的变化**：补入 `oppo`（ColorOS）派生平台，依据 OPPO 开放平台的大屏适配指导书、自研平行视窗、Activity embedding、竖折外屏四份文档。结论与 `honor` / `xiaomi` 同类：**断点与栅格全部继承 `android`**（官方只给「小屏 4 栏 / 中屏 8 栏 / 大屏 12 栏」的栏数，没有公开自有阈值，也没有 margin / gutter 数值），差异只落在 quirks——平行视窗 + 应用自分屏、全景自由窗、悬停「上部内容、下部操作」。至此 IDC 口径下的国内前六品牌（华为 / 苹果 / OPPO / vivo / 小米 / 荣耀）全部有落点，`vivo` 仍是唯一需要覆写栅格的派生平台。
>
> **v0.9 相对 v0.8 的变化**：补齐 `vivo` / `xiaomi` 的官方依据并做三家对照。结论是派生模型成立，但暴露两处抽象不够：① **栅格改为按窗口宽度取**（`gridFor(double width)`），因为 `vivo` 的列数分界是 524 / 920，与统一档位的 600 / 840 不对齐，按档位取表达不出来；② `WindowQuirks` 的布尔字段升级为可量化字段：`maxSplitPanes`（分屏上限）、`supportsInAppDualPane`（单应用双窗口）、`splitStatusBar`（枚举：`always / topPaneOnly / hidden / unknown`）。`honor` 与 `xiaomi` 仍是纯继承 + quirks，`vivo` 是唯一需要覆写栅格的派生平台。
>
> **v0.8 相对 v0.7 的变化**：补齐 `honor` 的官方依据——荣耀明确要求响应式适配、**反对按厂商/机型分支**，且不公开自有断点表，因此 `honor` 保持 `android` 全继承，只在 quirks 里记多窗口事实（分屏 / 平行视界 / 分屏态隐藏状态栏）。
>
> **v0.7 相对 v0.6 的变化**：明确**单位口径（决策 D9）**——库内一切尺寸一律 Flutter 逻辑像素（logical pixels），与 vp / dp / pt 数值 1:1；物理像素只出现在平台通道入口，并提供 `logicalPixelsToPhysical` / `physicalPixelsToLogical` 一对纯换算方法（只换算、不缩放）。派生链固定**两级**：`DerivedPlatform.parent` 的类型收窄为 `BasePlatform`，三级派生编译期即失败。顺带修正 `PlatformSpec` 类层次、补上 `WindowDimension` 枚举与 `PlatformOverrides`，把「平台事实」与「应用策略（滞回 / 防抖 / 覆写）」分开。
>
> **v0.6 相对 v0.5 的变化**：取消「厂商」这一层，改为**平台派生**——只有平台概念，基础平台 `harmony` / `android` / `apple`，其余平台一律由基础平台派生（例如新品牌可从 `harmony` 派生出 `osta` 平台）。派生只允许继承与有出处的覆写，不允许跨族派生。
>
> **v0.5**：平台名统一为抽象名；文档不引用任何具体应用或工程。
>
> **v0.4**：折叠形态成为三个平台的共同事实，`apple` 的尺寸类别 / 铰链 / 保留区 API 纳入设计。
>
> **v0.3**：从「单一系统布局规范翻译库」扩为跨平台的设备族布局标准库。

---

## 0. 一页速览

| 项 | 结论 |
|---|---|
| 是什么 | 把 `harmony` / `android` / `apple` 三套**窗口尺寸规范**翻译成 Flutter 可用的纯 Dart 库，外加可选的平台通道包（姿态、保留区、密度） |
| 对外承诺 | **按平台给出标准，按设备族标注形态，按窗口尺寸做决策** |
| 不是什么 | 不是设备信息库、不是像素缩放库、不是 UI 皮肤库；**不做「机型 → 布局」映射** |
| 核心判断 | 布局事实源是**窗口尺寸**，不是设备类型，也不是平台名。三个平台族都在往这个方向收敛 |
| 单位 | 一律 **Flutter 逻辑像素**（logical pixels）。与 vp / dp / pt 数值 1:1；物理像素只在通道入口与 `logicalPixelsToPhysical()` 这类显式换算中出现（§3.1） |
| 平台怎么扩展 | 只有平台概念：三个基础平台 + 由它们**派生**的平台，最多两级（基础 → 派生）。派生默认全继承，覆写必须有官方出处（决策 D6） |
| 统一档位 | 六档 `xSmall / compact / medium / expanded / large / extraLarge`，各平台只用到其中一部分；**跨平台族的档位名不可比**（决策 D7） |
| 桌面窗口 | 形态声明 `formFactor: desktop`；平台走 `android`（Material 3 窗口尺寸类别），`specSource` 如实报 `material`；不新增 `desktop` 平台（§3.10） |
| 分层 | `device_layout`（纯 Dart）+ `device_layout_harmony`（折叠/折痕/密度）+ `device_layout_apple`（尺寸类别/铰链/保留区）+ `device_layout_android`（折叠/多窗口，⚠️ 待选型） |
| 最大风险 | 三套规范数值不同、平台差异主要体现在「窗口如何被系统改变」；折叠机、平板、2in1 多数无真机 |
| 形态覆盖 | 手机 / 折叠机（内折、外折、三折、阔折叠）/ 平板 / 2in1 / 桌面 |

---

## 1. 背景

### 1.1 三个平台族都在从「设备」转向「窗口」

| 基础平台 | 事实源 | 官方表述要点 |
|---|---|---|
| `harmony` | 窗口宽度 + 高宽比 | 断点只由窗口决定；2in1 支持窗口宽高实时监听；分屏/悬浮窗时窗口 ≠ 屏幕 |
| `android` | 窗口尺寸类 | `WindowSizeClass` 基于**窗口**而非屏幕；多窗口、自由窗口、桌面模式、折叠机都会改变窗口 |
| `apple` | 尺寸类别 + 可用空间 | HIG 用 `compact / regular` 语义；折叠形态起，官方明确要求**按尺寸类别与可用空间布局**，并列出禁止项（见 §1.1.1） |

结论：**窗口驱动的库天然跨平台，机型驱动的库天然不可移植。** 这是本库不绑定任何单一系统的根本理由，也是唯一不随新机增多的抽象。

**术语（全文统一）**

- **基础平台**：`harmony` / `android` / `apple`，各自构成一个平台族，是全部标准数值的唯一定义处。
- **派生平台**：从某个基础平台派生而来，只声明与父平台不同的事实（例如某个新品牌从 `harmony` 派生出 `osta`）。
- **平台族**：一个基础平台及其全部派生平台。
- 具体机型只出现在测试矩阵，**不进入任何运行时判据**。

#### 1.1.1 折叠形态已经成为三个平台族的共同事实

折叠屏不再属于某一家：`harmony` 有双折、三折、阔折叠；`android` 生态有内折、外折、竖折；`apple` 于 2026-09 推出首款折叠 iPhone（内折，外屏 + 内屏，支持分屏多任务与半折使用）。

`apple` 官方适配指引给出的规则，与本库的设计原则几乎逐条对应：

| 官方要求 | 与本库原则的对应 |
|---|---|
| 停止用主屏幕（`UIScreen.main`）取尺寸，改用视图/窗口尺寸，并在尺寸变化时重新读取 | §3.1「窗口 ≠ 屏幕」 |
| 不要用设备方向（`UIDevice.orientation` / `interfaceOrientation`）决定布局 | §3.3「方向不是判据，尺寸类别才是」 |
| 不要用 `userInterfaceIdiom` 或尺寸类别反推机型；「常规宽度」不等于平板 | §2.2「不做机型映射」、§3.5「设备族只是标签」 |
| 「不要为每种姿态单独画一套界面，做一套会自己适应的布局」 | §3.8「姿态不对应多套布局」 |
| 用模拟器的姿态控制工具验证开合与半折 | §9.2 设备矩阵 |

尺寸类别锚点（官方）：折叠机外屏竖屏 = Regular 垂直 + **Compact 水平**；外屏横屏 = Compact 垂直 + Compact 水平；内屏 = **Regular / Regular**。

同一台设备用不同版本的 SDK 构建，在内屏的表现不同，升级 SDK 本身就是一次界面回归：旧 SDK → 内屏居中、四周留白；次新 SDK → 填满大部分、避开侧边状态栏；最新 SDK → 用满整屏，工具栏/标签栏改为竖排。

### 1.2 三套规范的数值并不一致

| 维度 | `harmony` | `android`（Material 3） | `apple`（HIG） |
|---|---|---|---|
| 横向档位 | 5 档 `xs/sm/md/lg/xl`，阈值 **320 / 600 / 840 / 1440vp** | 5 档，阈值 **600 / 840 / 1200 / 1600dp** | `compact / regular`，**无公开数值阈值**；官方只给锚点（折叠机外屏 Compact 水平、内屏 Regular 水平） |
| 纵向维度 | 官方 `HeightBreakpoint`，按**高 ÷ 宽**分 `0.8 / 1.2` | `heightClass`，按**绝对高度**分 `480 / 900` | `verticalSizeClass`（`compact` / `regular`），按可用空间语义 |
| 栅格 | 4 / 8 / 12 列；margin 16/24/32；gutter 8/12/16/20；内容上限 **2220vp** | 4 / 8 / 12 列；margin 16dp；gutter 16 / 24dp ⚠️ | 无公开栅格；8pt 基线 ⚠️ |
| 折叠姿态 | 官方 `FoldStatus`（含双轴组合值）+ `FoldDisplayMode` | `FoldingFeature`（state / orientation / occlusion） | 铰链状态 + **连续角度**；`ReservedRegion` 给出折痕与摄像头遮挡 |
| 密度影响 | 显示缩放改变 vp → 可跨档 | 「显示大小」改变 dp → 可跨档 | 无（Dynamic Type 只改字号） |

表中 vp / dp / pt 是各家官方文档的单位，**数值与 Flutter 逻辑像素 1:1**；本库对外只讲逻辑像素（见 §3.1）。

四点必须写进 API 设计，不能含糊：

1. **不能取平均、取交集或「兼容最大值」**。混出来的阈值不对应任何一家官方规范，出问题无从对照。→ 必须由平台明确选一套。
2. **维度不是对称的**。高宽比只有 `harmony` 有官方定义；绝对高度类只有 `android` 有；`apple` 只有语义化尺寸类别。→ 缺失维度返回 `null`，不猜（决策 D8）。
3. **同名不同义**。`harmony` 的 `xl` 起点 1440，`android` 的 `extraLarge` 起点 1600；1500vp 在两者下不同档。iPad 竖屏 768pt 在 `apple` 里是 `regular`，在 `android` 里只算 `medium`。
4. **三家的「高度」是三个概念**。`harmony` 的 `HeightBreakpoint` 按**高宽比**分（纵向断点）；`android` 的 `heightClass` 按**绝对高度**分；`apple` 的 `verticalSizeClass` 是**语义**。三者都叫「高度」，绝不可互相代入——这也是本库把 `harmony` 那一路命名为 `aspect` 的原因。

### 1.3 平台派生：为什么必要，又为什么危险

**必要**：同一个平台族里，不同平台的系统行为确实不同 —— 折叠机的平行视界 / 智慧多窗 / 工作台、平板的多窗口策略、是否强制分屏、显示大小档位、安全区与挖孔口径。官方文档也承认「个别产品会通过产品化配置调整断点阈值」。这些差异需要一个落点。

**危险**：一旦把平台名写进布局判据，就退化成机型 `if-else`。新机永远追不完；更致命的是用户拖窗口、分屏、旋转时平台判据完全失效，而窗口尺寸始终有效。

**结论（决策 D6）**：平台派生只能**继承 + 有出处的覆写**，不能成为「加机型分支」的入口。派生平台继承父平台的全部标准；确需覆写时，必须给出来源，否则构造直接失败。**层级固定两级**：派生平台的父平台只能是基础平台，再往下就是机型分支，不允许。

### 1.4 生态现状

| 能力 | 现有载体 | 缺口 |
|---|---|---|
| 设备类型枚举 / 型号 | `device_info_plus`（含鸿蒙适配） | 只有枚举，没有布局语义；**不参与布局决策才对** |
| 屏幕分辨率 / DPI | `display_metrics` | 「屏幕」口径，不是「窗口」口径 |
| 容器约束 → 列表详情 | `tablet_adaptive` | 只做容器断点，无规范数值、无姿态 |
| 单一平台断点 | `flutter_adaptive_scaffold` | 只有一套平台口径，无另外两家的数值与上限 |
| Web 断点 | `responsive_framework` | Web 口径，分界值与移动端规范无关 |
| 像素缩放 | `flutter_screenutil` | 与「固定逻辑像素 + 8 网格」语义冲突，本库不碰 |
| 三档换 widget | `adaptive_layout`（0.1.7，2022-02 停更） | 只有 `small/medium/large` 三档、按**屏幕**宽度挑一个 widget；无设备族、无栅格、无折叠、无滞回；SDK 约束 `<3.0.0`，Dart 3 下装不上 |
| 折叠感知抽象 | 部分跨端框架已内置铰链状态 / 保留区抽象 ⚠️ 第三方 | 绑定各自框架；Flutter 侧无对应物 |
| 多平台 + 派生 + 姿态 | **无** | 本库要填的空 |

命名说明：pub 上 `adaptive_layout` 已被上述停更包永久占用（pub 包名不释放），故取名 **`device_layout`**；`adaptive_layouts` 复数虽可规避占用，但与停更包仅差一个字母，容易被误认为其续作，放弃。

### 1.5 来自实践的五条经验

以下五条来自真实设备的适配过程，是本库必须先解决、否则必然重犯的问题：

1. **同一个数值可以有多种语义**。480 既可能是「顶栏折两行」的宽度阈值，也可能是「弹窗转紧凑排版」的高度阈值；420 既可能是按钮组压缩阈值，也可能是表单换行阈值。把它们合成一个 `breakpoint` 枚举，必然出现「调了一个忘了另一个」。
2. **「是不是手机」和「高度够不够」是两个问题**。手机竖屏高度很够，但顶栏仍必须和横屏一样压扁 —— 所以要按**短边**判形态、按**高度**判垂直空间、按**高宽比**判官方纵向断面，三者不能合并。
3. **1~2 逻辑像素抖动会翻档**。实测手机横屏宽度可能落在 838，距 840 只差 2，转屏或系统栏变化就会反复翻档。阈值必须带滞回；折叠过渡约 300ms，还必须带 100–200ms 时间防抖。
4. **高宽比方向极易写反**。既有实现里出现过「第一版写宽÷高、第二版比值改对但返回值两臂没换」的连环错误。本库用 `heightToWidthRatio` 单入口 + 反向断言钉死。
5. **绝对上限不是必然值**。既有实现里出现过「328 是上限，但 340 的容器里 16+328+16 直接溢出 20」。算出目标宽后必须再按可用宽度夹一次。

---

## 2. 目标与非目标

### 2.1 目标

1. 用**一套 API** 表达「设备族 × 平台 → 布局标准」：`DeviceFamily`（手机 / 平板 / PC）默认由短边派生、可由应用声明形态覆盖，平台（`harmony` / `android` / `apple` 及其派生平台）决定标准，两者组合输出该设备族在该平台下的标准（档位、栅格、栏数、最小触控尺寸、内容上限）；
2. 纯 Dart 层**零平台依赖**：桌面 / iOS / Android / Web 都能编译，判定逻辑 100% 单测；
3. 平台差异收敛为**继承与有出处的覆写**，不进入布局判据（D6）；
4. 折叠姿态、铰链角度、保留区、密度**只作为输入**，不内建「折叠了就该双栏」这类判断；
5. 所有阈值可覆写，默认值就是对应规范的官方值；经验值（480 矮屏、短边 600/900）明确标注；
6. 提供**可迁移路径**：应用能把散落在各页的私有常量逐步收敛到本库，且每个档位的行为可解释、可对照官方来源；
7. 断点变化时**保住状态与组件树**，只改布局参数。

### 2.2 非目标

| 不做 | 理由 |
|---|---|
| 机型 → 布局映射 | 与「窗口才是事实源」冲突；用户拖窗口、分屏、折叠展开都不改机型。`apple` 官方也明确禁止用 idiom / 尺寸类别反推机型 |
| 机型数据库 | 机型只会越来越多；设备表只用于**测试矩阵**，不是运行时判据 |
| 「多平台取交集 / 取最大」的兼容阈值 | 不对应任何官方规范，出问题无法对照 |
| 按每种折叠姿态写一套布局 | 栏数交给宽度档位，姿态只驱动提示与特殊交互 |
| 像素缩放（`16.w` 那种） | 与「固定逻辑像素 + 8 网格」语义冲突；库只提供逻辑像素 ↔ 物理像素的纯换算，不提供按 dpr 缩放布局数值的 API |
| 设备信息查询（型号、序列号、系统版本） | `device_info_plus` 已有 |
| UI 皮肤 / 完整组件库 | 组件库的领域；本库只给决策与几何 |
| 输入模态适配（hover / 鼠标 / 手柄） | 与窗口尺寸正交，另起专题；0.1.0 不做 |

---

## 3. 核心模型

### 3.1 只读快照 `WindowMetrics` 与单位口径（**核心决策 D9**）

**单位口径（全文唯一口径）：一律 Flutter 逻辑像素（logical pixels）。** 库内所有 `double` 尺寸直接来自 `MediaQuery.sizeOf` / `LayoutBuilder.constraints` / `RenderBox.size`，**布局计算路径上不做任何单位换算**；`devicePixelRatio` 只用于需要物理像素的场合（截图、位图、埋点上报），以及下面那对显式换算方法。

- 逻辑像素与 `harmony` 的 **vp**、`android` 的 **dp**、`apple` 的 **pt** 数值上 **1:1** —— 四者都是「与设备密度无关的逻辑单位」，只是各家叫法不同。本文档引用官方规范时沿用官方单位（vp / dp / pt），落到本库 API 时一律是逻辑像素，数值相等、不需要乘系数。
- **物理像素（px）只出现在平台通道入口与显式换算**：ArkTS 的 `windowSizeChange`、Swift 的 Scene 几何给的都是 px，进入 Dart 前必须除以 `devicePixelRatio`（ArkTS 侧即 `display.densityPixels`、`apple` 侧即 `UIScreen.scale`）转成逻辑像素。核心库的判定逻辑永远不接收 px。
- **提供一对纯换算方法，不做缩放**：`logicalPixelsToPhysical(v)` = `v * dpr`，`physicalPixelsToLogical(v)` = `v / dpr`。是 `DeviceLayout.of(context)` 上的实例方法（依赖当前窗口的 `devicePixelRatio`，不做全局静态值），只用于截图、位图、埋点上报、给原生侧传参这类确实需要物理像素的场合；返回的数值不得回流到布局计算。
- 不提供 `16.w` / `16.h` 这类**按 dpr 缩放设计稿数值**的 API（与纯换算的区别见 §2.2「非目标」）：换算不改变布局取值，缩放会，两者不能混为一谈。

```dart
// 纯换算：需要物理像素时用，结果不参与布局
final d = DeviceLayout.of(context);
final px = d.logicalPixelsToPhysical(16);   // 16 → 32（dpr = 2.0）
final lp = d.physicalPixelsToLogical(64);   // 64 → 32
d.standards.grid.gutter;                    // 始终是逻辑像素，不受 dpr 影响
```

一切判断的输入，构造后不可变。字段只放**事实**，不放配置：

```dart
class WindowMetrics {
  final Size size;                 // 逻辑像素；MediaQuery.sizeOf —— 窗口，不是屏幕
  final EdgeInsets safeArea;       // 逻辑像素；viewPadding，含信号栏 / 导航条 / 挖孔
  final Orientation orientation;
  final WindowPosture posture;     // 姿态抽象；不可折叠 → notFoldable
  final int? rawPostureCode;       // 平台原值：FoldStatus 0/1/2/3/11..23、FoldingFeature state
  final double? hingeAngleDegrees; // 连续铰链角度；仅提供该能力的平台，其余为 null
  final List<Rect> reservedRegions;// 逻辑像素；必须避开的矩形：折痕、铰链、摄像头遮挡
  final double devicePixelRatio;   // 唯一换算系数：物理像素 = 逻辑像素 × dpr
  final DeviceFamily? formFactor;  // 形态声明；null = 按短边推断（§3.5、§3.10）

  double get width => size.width;
  double get height => size.height;
  double get shortSide => math.min(width, height);
  double get heightToWidthRatio => height / width; // 「高宽比」唯一入口
}
```

**唯一由外部声明的字段是 `formFactor`**：它描述窗口的实际形态（桌面窗口还是平板），系统 API 拿不到，只能由应用注入（§3.10）。它不是策略——不改变任何阈值、栅格或栏数，只影响 `family` 这一个标签（§3.5）。

**关键约束：`size` 必须来自窗口。** 分屏、悬浮窗、2in1 自由拖拽、平板分屏与台前调度、折叠机开合下，窗口 ≠ 屏幕；用屏幕尺寸会得到错误档位。这条现在有官方背书：`apple` 的适配指引要求把主屏幕尺寸换成视图/窗口尺寸，并在尺寸变化时重新读取。

**显示缩放也是输入变化：** `harmony` 的显示缩放、`android` 的「显示大小」都会改变逻辑宽度（官方示例里同一机型可从 374vp 变到 440/319vp，足以跨 `xs/sm` 边界）。策略二选一并写进 README：跟随系统则监听密度事件，不跟随则应用侧固定。

### 3.2 平台模型：基础平台 + 派生平台（**核心决策 D6**）

只有平台概念，没有「厂商」这一层。平台分两种：

| 类型 | 谁定义 | 能决定什么 | 不能决定什么 |
|---|---|---|---|
| **基础平台** | 库内置 `harmony` / `android` / `apple` | 断点阈值、栅格数值、提供哪些维度、档位名称、quirks | 具体应用阈值 |
| **派生平台** | 库内置或应用注册，必须声明一个**基础平台**作为父平台 | 只声明与父平台不同的事实：quirks、以及**有出处**的阈值/栅格覆写 | 新增维度、跨族继承、无出处覆写、再往下派生 |
| **应用** | 使用方 | 覆写任意阈值、自定义语义命名 | 改变官方默认值 |

```dart
sealed class PlatformSpec {
  String get id;                      // 'harmony' / 'android' / 'apple' / 'osta' / ...
  PlatformSpec? get parent;           // null = 基础平台
  String get rootId;                  // 所属基础平台 id
  List<double> get widthThresholds;   // 合并后一定非空
  GridSpec gridFor(double width);     // 按窗口宽度取栅格，不按档位（见 3.7）
  Set<WindowDimension> get supports;
  WindowQuirks get quirks;
  double get minTouchTarget;          // 平台建议的最小命中区
  String get specSource;              // 数值来源的规范名：harmony / material / cupertino
}

class BasePlatform extends PlatformSpec {
  const BasePlatform({
    required this.id,
    required this.widthThresholds,
    this.aspect, this.height, this.sizeClass,
    required this.gridFor,
    required this.supports,
    required this.quirks,
  });
  final String id;
  final List<double> widthThresholds;
  final AspectThresholds? aspect;
  final HeightThresholds? height;
  final SizeClassSpec? sizeClass;
  final GridSpec Function(double width) gridFor;
  final Set<WindowDimension> supports;
  final WindowQuirks quirks;

  PlatformSpec? get parent => null;
  String get rootId => id;
}

class DerivedPlatform extends PlatformSpec {
  const DerivedPlatform({
    required this.id,
    required this.parent,            // BasePlatform：只接受基础平台，三级派生编译期就通不过
    List<double>? widthThresholds,   // null = 完整继承父平台
    GridSpec Function(double width)? gridFor,
    Set<WindowDimension>? supports,  // null = 完整继承；只能收窄，不能扩维
    required this.quirks,
    this.source,                     // 覆写阈值/栅格或收窄维度时必填
  })  : _widthThresholds = widthThresholds,
        _gridFor = gridFor,
        _supports = supports,
        assert(
          (widthThresholds == null && gridFor == null && supports == null) ||
              (source != null && source.isNotEmpty),
          '覆写标准或收窄维度必须有出处（官方文档 + 日期），否则只能继承',
        );

  final String id;
  final BasePlatform parent;
  final WindowQuirks quirks;
  final String? source;
  final List<double>? _widthThresholds;
  final GridSpec Function(double width)? _gridFor;
  final Set<WindowDimension>? _supports;

  String get rootId => parent.id;                                      // 父平台就是基础平台
  List<double> get widthThresholds => _widthThresholds ?? parent.widthThresholds;
  GridSpec gridFor(double width) => _gridFor?.call(width) ?? parent.gridFor(width);
  Set<WindowDimension> get supports => _supports ?? parent.supports;
}
```

派生规则（七条，全部可测）：

| 规则 | 说明 |
|---|---|
| 单继承 | 一个派生平台只有一个父平台，不做多继承、不做 mixin |
| **最多两级** | 只有「基础平台 → 派生平台」一层。`parent` 的类型是 `BasePlatform`，写 `DerivedPlatform(parent: 另一个派生平台)` 直接编译不过，不需要运行期检查 |
| 同族派生 | `osta` 只能派生自 `harmony`，不可跨到 `android` / `apple` |
| 默认全继承 | 未显式声明的字段一律取父平台的值 |
| 覆写要出处 | 覆写阈值、栅格，或收窄维度，都必须给 `source`（官方文档 + 日期），否则构造断言失败 |
| 不新增维度 | 维度能力由基础平台定义，派生平台只能收窄，不能扩维 |
| 合并只一层 | 取值 = 自己的覆写 ?? 父平台的值，一次 getter 完成，无递归、无需缓存，也不做动态探测 |

**`id` 与 `specSource` 分开**：`id` 是平台身份（`android` / `osta`），`specSource` 是这套数值出自哪份规范（`harmony` / `material` / `cupertino`）。两者大多一致，桌面窗口是例外——Windows / Linux 上的 Flutter 应用跑的是 Material，平台 id 仍是 `android`，`specSource` 如实写 `material`（§3.10）。派生平台与应用覆写都委托父平台的 `specSource`：它描述数值来源，不是平台身份。`specSource` 只用于展示与埋点，不参与任何判定。

**为什么两级就够**：真实场景只有「某个系统 → 这个系统上的某个平台」这一层（`harmony` → `osta`、`android` → `honor`）。再往下派生出来的东西必然是**机型 / 产品系列**（`honor` → 某型号），那正是本库明确拒绝的「机型分支」（§1.3）——机型差异应该落在 `quirks` 或应用层覆写，而不是再开一层平台。三级除了增加回溯成本，还会让「这个值到底来自谁」变得无法追溯，与 D6 的出处约束直接冲突。

`WindowQuirks` 是平台差异的**唯一**表达面，只放可观察事实：

```dart
enum SplitStatusBarPolicy { always, topPaneOnly, hidden, unknown }

class WindowQuirks {
  final int maxSplitPanes;                 // 多应用分屏上限；0 = 不支持
  final bool supportsInAppDualPane;        // 单应用双窗口：平行视界 / 应用多窗 / 平行视窗
  final SplitStatusBarPolicy splitStatusBar;
  final bool? mayBeForcedIntoMultiWindow;  // 系统可能未经用户操作把应用拉进多窗口；null = 未核实
  final bool densityAffectsLayoutWidth;    // 显示大小是否改变逻辑宽度
  final bool safeAreaIncludesSystemBars;   // viewPadding 是否已含信号栏/导航条
  final PostureApi postureApi;             // foldStatus / foldingFeature / hinge / none
  final String? note;                      // 出处与日期，强制填写
}
```

字段必须按「能力」和「后果」分开，不能压成一个布尔：

- `maxSplitPanes` 是**数量**，`vivo` 折叠屏/平板能四分屏、`honor` 与 `xiaomi` 是两分屏 —— 一个 `bool` 表达不了「窗口可能只剩 1/4 宽」。
- `supportsInAppDualPane` 是**单应用双窗口**能力（`honor` 平行视界、`vivo` 应用多窗、`xiaomi` 平行视窗、`oppo` 平行视窗 + Activity embedding + 应用自分屏），与多应用分屏是两件事。
- `splitStatusBar` 是**布局后果**，各家口径不同：`honor` 分屏直接隐藏状态栏、要求应用补高；`vivo` 只有位于顶部的窗口才有状态栏、其余从窗口顶部开始布局；`xiaomi` / `oppo` 官方未提，留 `unknown`。用一个 `bool` 会把前两种情况混成一种，补偿方向正好相反。
- `mayBeForcedIntoMultiWindow` 单独留 `bool?`：四家都只说「系统提供能力 / 用户可触发 / 应用可调用」，没有一家承诺「会替用户强制」。没查到 ≠ 不存在，所以用 `null`。

派生平台的典型形态：新品牌「星芒」从 `harmony` 派生出 `osta`，只声明 `id` 与 `parent`，其余全部继承；等官方文档出现差异（例如它自己的断点调整说明），再用 `source` 覆写对应字段。

### 3.3 统一档位枚举与「跨平台族不可比」（**核心决策 D7**）

```dart
enum WindowWidthClass { xSmall, compact, medium, expanded, large, extraLarge }
enum WindowHeightClass { compact, medium, expanded }
enum WindowAspect { landscape, square, portrait }   // 高÷宽：<0.8 / [0.8,1.2) / ≥1.2
```

各平台只用到其中一部分（下表阈值全部为逻辑像素；官方文档分别写作 vp / dp，数值相同）：

| 枚举值 | `harmony` 阈值 | `android` 阈值 | `apple` |
|---|---|---|---|
| `xSmall` | `[0, 320)` | 不使用 | 不使用 |
| `compact` | `[320, 600)` | `[0, 600)` | `compact` 尺寸类别（语义） |
| `medium` | `[600, 840)` | `[600, 840)` | — |
| `expanded` | `[840, 1440)` | `[840, 1200)` | `regular` 尺寸类别（语义）⚠️ |
| `large` | 不使用 | `[1200, 1600)` | — |
| `extraLarge` | `[1440, +∞)` | `[1600, +∞)` | — |

**必须写进文档与断言的两条**：

1. 档位枚举是**标签**，阈值来自平台。`WindowWidthClass.expanded` 在 `harmony` 是 840–1439，在 `android` 是 840–1199。
2. **跨平台族的档位名不可比**。1500vp 在 `harmony` 是 `extraLarge`、在 `android` 是 `large`；iPad 竖屏 768pt 在 `apple` 是 `regular`、在 `android` 只算 `medium`。业务代码里 `if (widthClass.index >= 4)` 只在**同一平台族内**有意义。

### 3.4 维度能力（**核心决策 D8**）

不是所有平台都提供所有维度。缺失时必须能区分「这个规范没有这个概念」和「值算不出来」：

```dart
final m = WindowMetrics.of(context);
m.widthClass;                  // 永远有
m.aspect;                      // harmony 的 HeightBreakpoint；其他平台返回 null
m.heightClass;                 // android 的绝对高度类；其他平台返回 null
m.hasShortHeight;              // ⚠️ 经验值 480，任何平台都可用（App 层语义）
m.family;                      // DeviceFamily，短边判据，任何平台都可用（⚠️ 经验值）
```

规则：**官方没有的维度返回 `null`，不要用「最接近的那家」补上。** 应用若需要，自己覆写并标注来源。这样 API 的返回 `null` 本身就是一条信息：「你在用 `harmony` 规范问高宽比以外的问题」。

「提供哪些维度」是平台声明，用同一份枚举表达（`PlatformSpec.supports`）：

```dart
enum WindowDimension { aspect, heightClass, sizeClass, posture, hingeAngle, reservedRegions }
```

`widthClass` 不在此列 —— 所有平台都有，不需要声明。派生平台只能从父平台的集合里**删**，不能加（D6 的「不新增维度」由此变成一条可测断言）。

### 3.5 设备族与布局标准（**对外主 API**）

设备族是**标签**，不是判据 —— 默认由短边派生，因此转屏、分屏、拖窗口都不会改变它：

```dart
enum DeviceFamily { handset, tablet, desktop }   // 短边 < 600 / [600, 900) / ≥ 900 ⚠️
```

短边是默认判据，**不是唯一判据**：`WindowMetrics.formFactor`（或 `DeviceLayoutScope(formFactor: ...)`）给了值就以它为准，为 null 才按短边推断。纯几何分不开「iPad 1024×768」与「1024×768 的桌面窗口」——短边同为 768，前者是平板、后者是 PC 窗口。桌面应用因此只需要声明一次形态，不必改阈值、栅格或平台（§3.10）。

组合 `(DeviceFamily, PlatformSpec)` 得到一套标准，这是库对外的核心交付物：

```dart
class LayoutStandards {
  final DeviceFamily family;         // 手机 / 平板 / PC
  final PlatformSpec platform;       // 解析后的平台（派生平台已展开为完整标准）
  final WindowWidthClass widthClass; // 当前窗口档位
  final GridSpec grid;               // 列数 / margin / gutter / 内容上限
  final int recommendedPanes;        // 1 / 2 / 3
  final double minTouchTarget;       // 逻辑像素：48（官方 48vp）/ 48（48dp）/ 44（44pt），平台建议下限
  final WindowQuirks quirks;         // 平台差异项，不含阈值
}
```

要点：

- `family` 只回答「这是哪一类设备」，**不回答「该怎么排」**；怎么排看 `widthClass` + `grid`；
- `minTouchTarget` 是「标准」里最容易被忽略、又最影响体验的一项，三个平台数值不同，必须按平台取；
- 同一台平板分屏后 `family` 仍是 `tablet`，但 `widthClass` 会掉到 `compact`；折叠机合上是 `handset`、展开可能落 `tablet` —— 这正是「标签与判据分离」的意义；
- 形态是**唯一**需要应用声明的输入（`formFactor`），平台、档位、栅格全部由库算；桌面应用的接法见 §3.10。

### 3.6 覆写 + 空间滞回 + 时间防抖（**决策 D3**）

```dart
// 平台定义（库内置）：只放平台事实，不放应用策略
const PlatformSpec harmony = BasePlatform(
  id: 'harmony',
  widthThresholds: [320, 600, 840, 1440],  // 逻辑像素（官方 320/600/840/1440vp）
  aspect: AspectThresholds(landscapeMax: 0.8, squareMax: 1.2),
  gridFor: HarmonyGrid.forWidth,
  supports: {WindowDimension.aspect, WindowDimension.posture},
  quirks: WindowQuirks.harmony,          // 四个事实 + note，见 3.2
);

// 应用配置：滞回、防抖、覆写都在这一层，不污染平台定义
DeviceLayoutConfig(
  platform: PlatformSpecs.harmony,
  hysteresis: 8,                          // ⚠️ 自定，逻辑像素
  debounce: Duration(milliseconds: 150),  // ⚠️ 100–200ms 区间内取值
  overrides: PlatformOverrides(           // 覆写必须有出处，与 D6 同一条规矩
    widthThresholds: [320, 600, 900, 1440],  // lg 起点 840 → 900
    source: '产品规范 2026-08，规避 838 逻辑像素转屏抖动',
  ),
);

// 应用覆写：字段与 DerivedPlatform 的可覆写项一致，出处同样必填
class PlatformOverrides {
  final List<double>? widthThresholds;
  final GridSpec Function(double width)? gridFor;
  final String source;            // 空串即断言失败
}
```

- **空间滞回**：进入下一档需超过阈值，退回需低于 `阈值 - hysteresis`。默认 8 逻辑像素。
- **时间防抖**：窗口尺寸在折叠过渡约 300ms 内连续变化，默认 150ms trailing debounce，把一次开合的布局重算压到 1–2 次。
- 滞回作用于宽度阈值；防抖作用于所有派生指标更新。短边判形态不需要滞回（转屏时短边不变），但仍走防抖。
- 应用层覆写的典型场景：把 `lg` 起点从 840 提到 900，给 838 这类边界值留出余量，避免转屏抖动翻档；覆写必须带注释说明依据。
- **平台定义与覆写分开**：`hysteresis` / `debounce` / `overrides` 属于应用策略，只存在于 `DeviceLayoutConfig`，不进 `PlatformSpec`。这样同一份平台定义可以被多个 App 以不同策略复用，也不会有人把「本 App 的 8 逻辑像素」误读成官方值。

### 3.7 栅格

栅格按**窗口宽度**取，不按档位取：

```dart
class GridSpec {
  final int columns;             // 4 / 8 / 12
  final double margin;           // 逻辑像素：16 / 24 / 32
  final double gutter;           // 逻辑像素：8 / 12 / 16 / 20
  final double? maxContentWidth; // 逻辑像素：harmony 2220；其他平台由 App 定 ⚠️
}

// PlatformSpec 上的签名
GridSpec gridFor(double width);
```

**为什么参数是宽度而不是 `WindowWidthClass`**：栅格的列数分界与断点分界并不总是同一条线。`vivo` 的 HIG 规定「`0 ≤ 宽度 < 524` 用 4 列、`524 ≤ 宽度 < 920` 用 8 列、`≥ 920` 用 12 列」，而统一档位的分界是 600 / 840 —— 524 落在 `compact` 内部，840 又落在 `expanded` 内部。用档位做参数，`compact` 只能返回一套栅格，vivo 的 4→8 列切换点根本表达不出来。改成按宽度取值后，任何平台都能在自己的分界上切，档位枚举只负责业务判断。

各平台栅格（数值与分界）：

| 平台 | 4 列 | 8 列 | 12 列 | margin / gutter |
|---|---|---|---|---|
| `harmony` | `< 600` | `[600, 840)` | `≥ 840` | 16 / 24 / 32；8 / 12 / 16（宽松档 20） |
| `android` | `< 600` | `[600, 840)` | `≥ 840` | 16；16 / 24 ⚠️ |
| `vivo` | `< 524` | `[524, 920)` | `≥ 920` | 官方 HIG 有「默认 / 宽松」两档，具体数值待补 ⚠️ |
| `xiaomi` | `< 600` | `[600, 840)` | `≥ 840` | 沿用 Material 3；分屏时按**窗口**实际宽度取列数 |

- 内容区宽度 = `min(窗口宽 - 2*margin, maxContentWidth, availableWidth)`，全部为逻辑像素；
- **上限不是必然值**：容器 340 时 `16 + 328 + 16` 会溢出 20，必须再按 `availableWidth` 夹一次；
- 另提供 `LayoutSpace`（4 / 8 / 16 / 24 / 32 / 48）常量，落实「8 网格 + 小图标 4 对齐」。

`vivo` 是「派生平台覆写栅格」的唯一实证：它的断点没有官方数值（只给「紧凑 / 扩展 / 沉浸」三档语义），但栅格分界写得很具体，所以只覆写 `gridFor`、不覆写 `widthThresholds`，并在 `source` 里挂 HIG 链接与日期。这正是 D6「继承 + 有出处的覆写」想要的形态 —— 不需要为它新增第三层平台。

### 3.8 姿态（折叠）

```dart
enum WindowPosture { notFoldable, folded, unfolded, halfOpened, combined, unknown }
```

| 平台族 | 来源 | 映射 |
|---|---|---|
| `harmony` | `display.getFoldStatus()`；`11/12/13/21/22/23` 为双轴组合值；配合 `getFoldDisplayMode()` | `1→unfolded`、`2→folded`、`3→halfOpened`、组合值 → `combined`，原值存 `rawPostureCode` |
| `android` | `androidx.window` 的 `FoldingFeature`（state `FLAT` / `HALF_OPENED`，含 orientation / occlusion）⚠️ 需伴生包 | `FLAT→unfolded`、`HALF_OPENED→halfOpened`，方向与遮挡信息并入 `reservedRegions` |
| `apple` | 铰链 API：`onHingeChange`（SwiftUI）/ `UIHingeInteraction`（UIKit），状态 `closed` / `partiallyOpen` / `fullyOpen`，另给**连续角度** | `closed→folded`、`partiallyOpen→halfOpened`、`fullyOpen→unfolded`；角度写入 `hingeAngleDegrees` |

三条要点：

- 官方不给「双折 / 三折」设备形态枚举，本库也不编造。形态由 `reservedRegions.length` + 展开态宽度自行判断；
- **姿态不对应多套布局**：栏数只看宽度档位，姿态只驱动提示、转轴避让、特殊交互。`harmony` 官方明确「布局适配应优先基于响应式断点，而非设备折叠状态」，`apple` 也要求「不要为每种姿态单独画一套界面」——两家口径一致；
- **一次开合会连发多个事件**：`harmony` 的顺序是「悬停态变化 → 折叠状态 → 显示模式 → 窗口尺寸」，`apple` 的铰链回调在开合过程中连续触发。这是 150ms 防抖的直接依据，不是凭感觉定的。
- **不可折叠设备上原值恒为 0**：`display.getFoldStatus()` 在非折叠设备上返回 `0`（unknown），照原值映射会得到 `unknown`。所以伴生包把 `display.isFoldable()` 一并上报为三态 `foldable`（`true` / `false` / `null` 未读到），`posture` 先看它：`false` → `notFoldable`；`null` 且原值为 0 才保留 `unknown`（折叠机上读不到状态时不猜）。真机核对：平板 `MLR-AL00` 上报 `foldable=false`、原值 0，`posture` 为 `notFoldable`。

### 3.9 探测与降级

```dart
DeviceLayoutConfig(
  platform: PlatformSpecs.auto,   // 未探测到→android；探测到则 鸿蒙→harmony、安卓→android、iOS/iPadOS/macOS→apple
  derived: DerivedPlatforms.auto,// 可选：识别到具体平台时用派生平台，识别不到就用基础平台
  // hysteresis / debounce / overrides 见 3.6，同属这一个配置对象
)
```

- **探测只选默认平台，不参与布局计算**；任何探测失败都退化到所属基础平台，不抛异常、不刷日志；
- **探测不到时按 `android` 算**（`PlatformSpecs.auto == android`）：会走到这一步的只有桌面窗口与 Web，而 `android` 的 600 / 840 / 1200 / 1600 就是 Material 3 的窗口尺寸类别，是跨平台最中性的基线；`harmony` 的 320 起点与 2220vp 内容上限是鸿蒙特有口径，拿来当桌面兜底会凭空多出一个 `xSmall` 档和一条内容上限；
- **示例里的探测表**（探测在核心库外，这里是参考实现）：`ohos → harmony`、`android → android`、`ios / macos → apple`，其余 → `android`。Web 上没有 `dart:io`，改用 `defaultTargetPlatform` 取**宿主系统**：浏览器跑在 macOS / iOS 上按 `apple` 算，跑在 Android 上按 `android` 算，跑在 Windows / Linux 上仍是兜底；
- **不把 Windows / Linux 映射成 `apple`**：Apple 的 macOS 断点在库里本来就是 ⚠️ 非官方兜底值，拿最不确定的一套数值去覆盖最大的一类窗口，比用 Material 3 基线更难解释；而且 Windows 有官方断点（640 / 1008）、Flutter 在桌面端默认也是 Material 主题。真要对齐 Windows，正确形态是新增 `windows` 基础平台（§4.1 加一套官方数值），不是借用 `apple` 的 id；
- 探测结果必须可被强制覆盖（测试、以及「我就要某套数值」的显式诉求）；
- `derived` 探测依赖 `device_info_plus`（可选依赖，Web 不可用则退回基础平台）；基础平台探测在核心库外用条件导入，核心库本身不 import `dart:io`（决策 D5）；
- 强制在调试构建里输出一行 `platform=<id> parent=<id> family=<id>`，避免「以为在用官方值、其实用了派生平台」的隐性错配（见 R1/R2）。

### 3.10 桌面应用（Windows / Linux / macOS 窗口）

桌面是「同一套窗口逻辑、不同数值来源」的场景：窗口能拖到任意尺寸，屏幕尺寸完全不可用，而各家桌面系统的断点又不一致。桌面应用接入本库主要是两件事，后面三条是随之而来的边界。

**一、声明形态**。纯几何分不开平板与桌面窗口，所以形态由应用声明一次：

```dart
DeviceLayoutScope(
  config: DeviceLayoutConfig(
    platform: PlatformSpecs.auto,   // Windows / Linux 落到 android（Material 3 窗口尺寸类别）
    derived: null,                 // 桌面没有厂商派生平台
  ),
  formFactor: DeviceFamily.desktop, // 声明的形态：这是窗口，不是平板
  child: MaterialApp(/* ... */),
);
```

- 不声明也能跑，但 1366×768 的窗口会按短边 768 落到 `tablet`；声明后 `family` 恒为 `desktop`。
- 声明只改 `family` 这一项标签：`widthClass`、`grid`、`recommendedPanes` 仍按窗口宽度算——桌面窗口从 400 拖到 2400，布局该怎么变还是怎么变。
- 形态不随缩放变化，注入一次即可，不需要按尺寸重算或加条件分支。

**二、如实报告数值来源**。界面或埋点要写「这套数值出自哪份规范」时读 `specSource`，不要拿 `id` 当规范名：

| 运行环境 | `platform.id` | `platform.specSource` |
|---|---|---|
| Windows / Linux 原生 | `android` | `material` |
| macOS 原生 | `apple` | `cupertino` |
| 浏览器（宿主 macOS） | `apple` | `cupertino` |
| 浏览器（宿主 Windows / Linux） | `android` | `material` |

`specSource` 只用于展示与上报，不参与判定；派生平台与应用覆写都继承父平台的值（§3.2）。

**三、宽窗口还要自己定内容上限**。`android` 的栅格不带 `maxContentWidth`（只有 `harmony` 给了 2220），1920 以上的窗口如果 12 列铺满，行宽会超过可读范围。桌面应用用应用层覆写补一条，出处必填：

```dart
overrides: PlatformOverrides(
  gridFor: (width) {
    final spec = AndroidGrid.forWidth(width);
    // 列数 / margin / gutter 沿用 Material 3，只补一条内容上限。
    return GridSpec(
      columns: spec.columns,
      margin: spec.margin,
      gutter: spec.gutter,
      maxContentWidth: 1600,
    );
  },
  source: '产品规范 2026-12，宽窗口正文上限 1600 逻辑像素',
),
```

**四、不把 `desktop` 做成平台，也不借用 `apple`**。`desktop` 是形态，与平台正交（§3.2）；Windows 有官方断点（640 / 1008 epx，按应用窗口量），与 Material 3 的 600 / 840 / 1200 / 1600 不同——真要对齐它，正确形态是新增 `windows` 基础平台并逐条落官方数值，而不是把最大的一类桌面窗口塞进 `apple` 那套 ⚠️ 兜底阈值（§3.9）。0.1.0 不提供 `windows`，桌面一律走 Material 3 基线。

**五、鼠标不构成新维度**。`minTouchTarget`（48 / 44）是建议的最小命中区，桌面用鼠标时它只是宽松一点，不产生错误布局；不要按输入设备分支，也不要据此再派生平台（与 §4.1 的触控口径一致）。

---

## 4. 平台族谱系

### 4.1 基础平台三套默认值

| 基础平台 | 断点 | 其他维度 | `specSource` | 状态 |
|---|---|---|---|---|
| `harmony` | 320 / 600 / 840 / 1440vp | `HeightBreakpoint` 高宽比 0.8 / 1.2；栅格含 2220vp 上限；`FoldStatus` + `FoldDisplayMode`；最小触控 48vp ⚠️ | `harmony` | 有官方依据，已核对 |
| `android` | 600 / 840 / 1200 / 1600dp | 高度类 480 / 900；栅格 margin 16；最小触控 48dp；`FoldingFeature` | `material` | 有官方依据，栅格数值 ⚠️ 实施前复核 |
| `apple` | 无公开数值阈值 → **优先读尺寸类别**（compact / regular），缺失时才用阈值兜底并标注「非官方」 | `verticalSizeClass`；铰链状态 + 角度；`ReservedRegion`；最小触控 44pt（触控为机型能力，非平台维度）；无高宽比概念 | `cupertino` | 有官方语义锚点，数值仍 ⚠️ |

表内数值沿用各家官方单位（vp / dp / pt），**写进库时一律是逻辑像素，数值不变**（见 §3.1）。三种单位与逻辑像素都是 1:1，因此不需要在代码里出现 `vp` / `dp` / `pt` 这类命名，也不做任何乘除换算。

`apple` 的处理原则：**有官方语义就用语义，没有官方数值就不编造数值**。官方只公开「折叠机外屏 Compact 水平、内屏 Regular 水平」这类锚点，所以平台的首选输入是尺寸类别；阈值仅在拿不到尺寸类别时兜底（macOS 与桌面窗口属于这种情况），且必须在 README 标注「非官方」。

`apple` 的**触控是机型能力，不是平台能力**。配备 PROLED XDR 显示屏的 MacBook Pro（M5 Pro / M5 Max，2026-12-11 核对）支持屏幕触控，而同代 mini-LED 机型在官方机型对比里明确标注「触控屏不适用」，两条产品线跑的是同一个 macOS。所以 `minTouchTarget: 44` 的语义是**建议的最小命中区**：在触控机型上适用，在非触控机型上不产生错误布局（应用只是把命中区给得宽松）。库因此不按系统拆出 `ios` / `ipados` / `macos`，也不新增 `touch` 维度——把触控编码进平台，对其中一条产品线必然写错，这正是 §1.3 拒绝的机型分支。灵动岛一类的屏幕遮挡同理，落点是已声明的 `reservedRegions`，不是新平台。

### 4.2 谱系表（派生平台只写差异）

| 平台 id | 派生自 | 系统 | 与父平台的差异 | 状态 |
|---|---|---|---|---|
| `harmony` | — | HarmonyOS | 基础平台 | 有官方依据 |
| `osta` | `harmony` | 星芒 | 暂未声明任何差异，全部继承 | 预留示例 ⚠️，等官方文档 |
| `android` | — | AOSP / Material 3 | 基础平台 | 有官方依据 |
| `honor` | `android` | MagicOS | 断点 / 栅格全继承；多窗口：分屏 + 平行视界（`1:1 / 1:1.4 / 1.4:1`），分屏态隐藏状态栏需自行补高 | 有官方依据（多窗口），是否会被强制拉入多窗口 ⚠️ 未核实 |
| `vivo` | `android` | OriginOS | **覆写栅格**：4 列 `< 524`、8 列 `[524, 920)`、12 列 `≥ 920`；多窗口：分屏（折叠/平板最多 4）+ 小窗 + 应用多窗；仅顶部窗口有状态栏 | 有官方依据（HIG 栅格 + 多窗口 HIG），栅格数值 ⚠️ 待复核 |
| `xiaomi` | `android` | HyperOS | 断点 / 栅格全继承（官方明确采用 Google 600/840 + 4/8/12）；多窗口：分屏三档（`sw240/333/427`）+ 自由窗口 + 掌上 PC（`9:16`）+ 平行视窗（官方不推荐接入） | 有官方依据（多窗口与断点），平行视窗是否启用 ⚠️ |
| `oppo` | `android` | ColorOS | 断点 / 栅格全继承（官方只给「小屏 4 栏 / 中屏 8 栏 / 大屏 12 栏」的栏数，未公开自有阈值与 margin / gutter）；多窗口：自研平行视窗（`easygo.json`）+ 原生 Activity embedding + 应用自分屏；悬停「上部内容、下部操作」；全景自由窗 ⚠️ 系统能力 | 有官方依据（大屏适配指导书、平行视窗、Activity embedding、竖折外屏），分屏上限与状态栏口径 ⚠️ |
| `apple` | — | iOS / iPadOS / macOS | 基础平台；**不派生 `ios` / `ipados` / `macos`**——三者差异由尺寸类别与设备族表达，触控属机型能力（PROLED XDR 机型有、mini-LED 机型无） | 有官方依据（数值阈值除外） |

**四家安卓厂商的官方口径高度一致，这是 D6 最有力的实证**：`honor` 写「强烈不建议通过判断厂商及机型的方式做特殊 UI 适配」，`vivo` 写「依据窗口自身的比例与尺寸适配布局，不区分具体的窗口形态」，`xiaomi` 直接采用 Google 的断点表并推荐响应式布局，`oppo` 写「栅格的栏数与屏幕/窗口宽度所属断点范围有关」「分屏、面板、扩充层级等独立窗口或页面，应根据每个页面的宽度判定所属断点与栅格的栏数」。四家都不给「按机型查表」这条路。

四家对照（决定它们各自该「继承」还是「覆写」）：

| 项 | `honor` | `vivo` | `xiaomi` | `oppo` |
|---|---|---|---|---|
| 自有宽度断点数值 | 无，引 Android | 无，只给「紧凑 / 扩展 / 沉浸」三档语义 | 无，明确用 Google `<600 / 600–840 / ≥840` | 无，只给「小屏 / 中屏 / 大屏」语义 ⚠️ 未公开 vp 数值 |
| 自有栅格分界 | 无 | **有：`524 / 920`** | 无，明确 4 / 8 / 12 栏 | 无，只给 4 / 8 / 12 栏，未给 margin / gutter 数值 |
| 结论 | 纯继承 + quirks | **覆写 `gridFor`** + quirks | 纯继承 + quirks | 纯继承 + quirks |
| 多应用分屏上限 | 2 | 4（折叠屏与平板）；直屏 2 | 2 | 2（左右两个区域）；三分全景虚拟屏 / 自由窗可达 3–4 个窗口 ⚠️ 属系统能力 |
| 单应用双窗口 | 平行视界 | 应用多窗 | 平行视窗（官方明确不推荐接入） | 自研平行视窗（`easygo.json`）+ 原生 Activity embedding + 应用自分屏 |
| 分屏状态栏 | 隐藏，应用需补一个状态栏高度 | 仅顶部窗口有状态栏，其余从窗口顶部开始 | 官方未提 ⚠️ | 官方未提 ⚠️ |
| 自由窗口 / PC 模式 | 悬浮窗 | 小窗（直屏 1、折叠内屏与平板 2） | 自由窗口 + 掌上 PC，窗口宽高比 `9:16` | 全景自由窗（无级调节、浮窗 ↔ 分屏互转）、悬停 ⚠️ 系统能力 |
| 是否会被强制拉入多窗口 | 未提 ⚠️ | 未提 ⚠️ | 「根据用户操作场景触发」，仍属用户操作 ⚠️ | 未提 ⚠️ |

`vivo` 的栅格分界是这套设计里唯一一处「派生平台必须覆写数值」：它的 4→8 列切在 524、8→12 列切在 920，而统一档位切在 600 / 840。这既证明了「派生只允许有出处的覆写」够用，也直接否掉了「栅格按档位取」的写法（§3.7）。

`vivo` 的「紧凑 / 扩展 / 沉浸」是**语义档**，官方没给数值边界；本库仍按 `android` 的 600 / 840 / 1200 / 1600 判定档位，这层映射属于 ⚠️ 非官方推断，README 里必须写明。

`xiaomi` 分屏三档的最小宽度限定符值得单独记一笔：竖屏 `sw240 / sw333 / sw427`、横屏 `sw321 / sw446 / sw571`。`sw240` 意味着真实存在 240 逻辑像素宽的窗口 —— 业务不能把 `compact`（`[0, 600)`）当成「手机宽度」，它下探得比任何直板机都窄。

`oppo` 的文档把「按窗口取栏数」写得最直接：**「栅格的栏数与屏幕/窗口宽度所属断点范围有关」**，且「分屏、面板、扩充层级等独立窗口或页面，应根据每个页面的宽度判定所属断点与栅格的栏数」—— 与 §3.1「窗口才是事实源」逐字对应。但它只给栏数（小屏 4 / 中屏 8 / 大屏 12），既没有公开断点阈值，也没有 margin / gutter 数值，所以 `oppo` 和 `honor` / `xiaomi` 一样**纯继承**，不覆写 `widthThresholds` 与 `gridFor`。两条附带规则值得进 README：① 8 栏中屏缩进 2 栏只用中间 6 栏、12 栏大屏缩进 4 栏只用中间 8 栏（对应 `maxContentWidth` 的用法，不是新的栅格）；② 大屏展开侧边导航、右侧页面被挤压时**保持原有栏数不变**（即栅格不随容器临时变窄重算）。

`oppo` 的单应用双窗口有两条并行路径，都能支撑 `supportsInAppDualPane: true`：自研的**平行视窗**（`AndroidManifest` 加 `meta-data` + `assets/easygo.json`，`function: magicwindow`，需 targetSdk 30+，由系统侧生效）与**原生 Activity embedding**（`SplitPairRule`，官方建议 `splitMinWidth = 600dp`，即宽度到 600 逻辑像素才分屏）。后者那个 600 正好压在 `medium` 起点上，可作为「双栏从 `medium` 起」的官方旁证。分屏上限只记 2：官方「应用自分屏」一节描述的是把屏幕分成左右两个区域；ColorOS 16 的三分全景虚拟屏 / 自由窗能开到 3–4 个窗口，但那是系统能力、只在媒体实测里出现，按 §4.3 不进库，留 ⚠️。

落到代码上，四家分别是：

```dart
// honor：只写 quirks，阈值与栅格全部继承
const honor = DerivedPlatform(
  id: 'honor',
  parent: PlatformSpecs.android,
  // widthThresholds / gridFor / supports 全部不写 = 完整继承 android
  quirks: WindowQuirks(
    maxSplitPanes: 2,
    supportsInAppDualPane: true,                    // 平行视界
    splitStatusBar: SplitStatusBarPolicy.hidden,    // 分屏隐藏状态栏，需自行补高
    mayBeForcedIntoMultiWindow: null,               // ⚠️ 官方未提
    densityAffectsLayoutWidth: true,                // ⚠️ 推断：沿用 Android「显示大小」
    safeAreaIncludesSystemBars: false,              // ⚠️ 待真机核对
    postureApi: PostureApi.foldingFeature,
    note: '荣耀开发者平台·多窗口交互 / 多任务接口适配指导，2026-12-09 核对',
  ),
);

// vivo：覆写栅格（唯一有官方数值的部分），断点仍继承
const vivo = DerivedPlatform(
  id: 'vivo',
  parent: PlatformSpecs.android,
  gridFor: VivoGrid.forWidth,                       // 4 列 <524、8 列 [524,920)、12 列 ≥920
  source: 'vivo HIG·布局（栅格 524 / 920），2026-12-09 核对',
  quirks: WindowQuirks(
    maxSplitPanes: 4,                               // 折叠屏与平板四分屏；直屏 2
    supportsInAppDualPane: true,                    // 应用多窗
    splitStatusBar: SplitStatusBarPolicy.topPaneOnly,
    mayBeForcedIntoMultiWindow: null,               // ⚠️ 官方未提
    densityAffectsLayoutWidth: true,                // ⚠️ 推断
    safeAreaIncludesSystemBars: false,              // ⚠️ 非顶部窗口无状态栏
    postureApi: PostureApi.foldingFeature,
    note: 'vivo HIG·多窗口 / 分屏适配指南，2026-12-09 核对',
  ),
);

// xiaomi：官方明确用 Google 断点与 4/8/12 栅格，所以也是纯继承
const xiaomi = DerivedPlatform(
  id: 'xiaomi',
  parent: PlatformSpecs.android,
  quirks: WindowQuirks(
    maxSplitPanes: 2,
    supportsInAppDualPane: true,                    // 平行视窗，官方不推荐接入
    splitStatusBar: SplitStatusBarPolicy.unknown,   // ⚠️ 官方未提
    mayBeForcedIntoMultiWindow: null,               // 官方只说「根据用户操作场景触发」
    densityAffectsLayoutWidth: true,                // ⚠️ 推断
    safeAreaIncludesSystemBars: false,              // ⚠️ 待真机核对
    postureApi: PostureApi.foldingFeature,
    note: '小米澎湃OS·折叠屏适配说明 / 大屏应用 UX 设计指南，2026-12-09 核对',
  ),
);

// oppo：官方只给栏数、没给阈值与间距，所以同样是纯继承
const oppo = DerivedPlatform(
  id: 'oppo',
  parent: PlatformSpecs.android,
  // widthThresholds / gridFor / supports 全部不写 = 完整继承 android
  quirks: WindowQuirks(
    maxSplitPanes: 2,                               // 官方只描述左右两个区域；三分全景虚拟屏属系统能力 ⚠️
    supportsInAppDualPane: true,                    // 平行视窗（`easygo.json`）+ Activity embedding + 应用自分屏
    splitStatusBar: SplitStatusBarPolicy.unknown,   // ⚠️ 官方未提
    mayBeForcedIntoMultiWindow: null,               // ⚠️ 官方未提
    densityAffectsLayoutWidth: true,                // 官方有「放大倍率与显示大小」章节
    safeAreaIncludesSystemBars: false,              // ⚠️ 待真机核对
    postureApi: PostureApi.foldingFeature,          // 折叠 / 半折经 FoldingFeature，另有自研悬停
    note: 'OPPO 开放平台·三方应用开发适配指导书 / 自研平行视窗 / Activity embedding / 竖折外屏，2026-12-11 核对',
  ),
);
```

**这张表的意义**：平台之间的差异 90% 体现在「窗口如何被系统改变」和「密度/安全区口径」，而不是断点数值。所以派生平台的正确形态是「继承 + 少量 quirks」，不是另一套阈值 —— 这也是 D6 的实证依据。

### 4.3 一条不可妥协的规则

任何派生平台的 `source` 与 `quirks.note` 必须写清出处与日期（官方文档链接 / 真机型号 / 系统版本）。**没有出处的差异不准进库**，宁可让派生平台完全继承父平台。理由：平台行为随系统版本变化，无出处的条目半年后就是技术债。

---

## 5. 架构分层

```
device_layout                      ← 纯 Dart，deps: flutter（可选 device_info_plus）
├── lib/src/metrics/               WindowMetrics、四类档位判定、能力声明
├── lib/src/platform/              PlatformSpec / BasePlatform / DerivedPlatform、解析与继承合并
├── lib/src/platform/builtin/      harmony / android / apple 三套基础平台
├── lib/src/platform/derived/      osta / honor / vivo / xiaomi / oppo 等派生平台
├── lib/src/standards/             DeviceFamily、LayoutStandards、GridSpec、LayoutSpace
├── lib/src/posture/               WindowPosture、raw 值映射、铰链角度
├── lib/src/reserved/              reservedRegions 几何、折痕/铰链/摄像头避让计算
├── lib/src/widgets/               DeviceLayoutScope、DeviceLayoutBuilder、LayoutGrid、HingeSafeArea
└── lib/device_layout.dart

device_layout_harmony              ← 可选伴生包
├── lib/                           MethodChannel 客户端 + 事件流
└── ohos/                          ArkTS 插件（display / window）

device_layout_apple                ← 可选伴生包
├── lib/                           MethodChannel 客户端 + 事件流
└── ios/ macos/                    Swift 插件（尺寸类别 / 铰链 / 保留区）

device_layout_android              ← 可选伴生包（⚠️ 0.1.0 可暂缓）
└── ...                            FoldingFeature / 多窗口信息（插件选型待定）
```

**决策 D4：用伴生包而不是 federated plugin。** federated 需要 `platform_interface` + 多实现包，对「只有部分平台有姿态信息」的场景是多重包。核心库必须能单独 `pub add device_layout` 就用起来。

**决策 D5：核心库不 import `dart:io` / `Platform.isX`。** 平台探测放在 `lib/src/platform/detect_io.dart` + `detect_web.dart`，用条件导入；核心判定逻辑只接受注入的平台对象。这样 Web 也能编译。

**0.1.0 的包范围**：核心 + `device_layout_harmony`。`apple` 与 `android` 伴生包等验证条件具备再做，不为没验证的能力拖慢发布。

---

## 6. API 草案

```dart
// 1) 顶层注入：平台在这里定，往下只读
DeviceLayoutScope(
  config: const DeviceLayoutConfig(
    platform: PlatformSpecs.auto,   // 或 PlatformSpecs.harmony / .android / .apple
    derived: DerivedPlatforms.auto, // 或 DerivedPlatforms.honor / .vivo / .xiaomi / .oppo / null
    hysteresis: 8,                  // 空间滞回，逻辑像素
    debounce: Duration(milliseconds: 150),
    overrides: null,                // 需要覆写时给 PlatformOverrides + source
  ),
  formFactor: null,                 // 桌面应用传 DeviceFamily.desktop；null = 按短边推断
  child: MaterialApp(...),
);

// 2) 主入口：设备族 + 标准
final d = DeviceLayout.of(context);
d.family;            // DeviceFamily.handset / tablet / desktop（formFactor 优先，否则短边派生）
d.standards;         // LayoutStandards：widthClass / grid / recommendedPanes / minTouchTarget
d.standards.grid;    // GridSpec：columns / margin / gutter / maxContentWidth
d.metrics;           // WindowMetrics：原始窗口事实，需要自己算时用
d.metrics.formFactor;// 应用声明的形态；null = 未声明
d.metrics.aspect;    // 仅 harmony 族有（HeightBreakpoint），其余 null
d.metrics.posture;   // 折叠姿态
d.metrics.hingeAngleDegrees;  // 连续角度，不支持时 null
d.metrics.reservedRegions;    // 折痕 / 铰链 / 摄像头遮挡矩形
d.platform.id;       // 'osta'（派生平台已解析为完整标准）
d.platform.rootId;   // 'harmony'
d.platform.specSource;  // 'material' / 'cupertino' / 'harmony'：数值来源的规范名
d.logicalPixelsToPhysical(16);  // 纯换算 → 物理像素，仅用于截图 / 位图 / 上报
d.physicalPixelsToLogical(64);  // 反向换算，用于消费原生侧返回的 px

// 3) 布局构建器：同一棵树，只改参数
DeviceLayoutBuilder(
  builder: (context, d) => TwoPane(
    startPane: list,
    endPane: detail,
    columns: switch (d.standards.widthClass) {
      WindowWidthClass.xSmall ||
      WindowWidthClass.compact => 1,
      WindowWidthClass.medium  => 2,
      _                        => 3,
    },
    showSidePane: d.standards.widthClass.index >= WindowWidthClass.expanded.index,
    detailOverlay: d.standards.widthClass.index <= WindowWidthClass.compact.index,
    preserveState: true,
  ),
);

// 4) 栅格容器
LayoutGrid(
  spec: d.standards.grid,
  children: [...],       // 或 span 语法：LayoutGridTile(span: 4, child: ...)
);

// 5) 折痕 / 铰链 / 摄像头遮挡避让
HingeSafeArea(child: content);  // 按 reservedRegions 插 padding；无保留区时零开销
```

全部 widget 必须满足：

- **约束无界时回退 `MediaQuery`**，不抛异常；
- **不换整棵组件树**：重排只改宽度、栏数、显隐；`list` / `detail` 用稳定 `Key`，滚动位置、输入中文本、播放进度不丢；
- 窄屏详情叠上来时，返回只改 `detailOverlay` 状态，不重建列表。

---

## 7. 平台通道契约

### 7.1 `harmony` 族（`device_layout_harmony`）

通道名 `device_layout/metrics`，单向推送为主；三个事件共用一条事件通道 `device_layout/metrics/events`，载荷里的 `event` 字段区分类型。

**载荷单位一律逻辑像素**：ArkTS 侧拿到的 `windowSizeChange`、`windowRect`、折痕区域都是 px，插件内先除以 `display.densityPixels`（即 dpr）转成逻辑像素再上报，Dart 侧原样使用、不再换算。ArkTS 的 vp 与本库的逻辑像素数值相同，所以插件里只需要一次 `px → vp` 除法，不需要第二次单位转换。

| 方法 / 事件 | 方向 | 载荷 | 备注 |
|---|---|---|---|
| `getWindowBreakpoint` | Dart → ArkTS | — → `{widthBp: int, heightBp: int}` | 插件内按官方默认阈值从窗口宽度算（320 / 600 / 840 / 1440vp；高宽比 0.8 / 1.2）。`UIContext.getWindowWidthBreakpoint()` 只在 ArkUI 侧存在，Flutter 插件拿不到 ⚠️ 厂商自定义阈值不体现 |
| `getPosture` | Dart → ArkTS | — → `{foldable: bool, rawStatus: int, displayMode: int}` | `display.getFoldStatus()` + `getFoldDisplayMode()`；组合值按版本判断 |
| `getReservedRegions` | Dart → ArkTS | — → `[{left, top, width, height}]`（逻辑像素） | `display.getCurrentFoldCreaseRegion()` ⚠️ 语义待核（引擎自己也因区域不准而禁用）；坐标减去 `windowRect` 原点，相对窗口 |
| `onWindowBreakpointChanged` | ArkTS → Dart | `{event: 'windowBreakpoint', widthBp: int, heightBp: int}` | 挂 `window.on('windowSizeChange')`（px，先 ÷ dpr），150ms 防抖后上报 |
| `onPostureChanged` | ArkTS → Dart | `{event: 'posture', rawStatus: int, displayMode: int}` | `foldStatusChange` / `foldDisplayModeChange` |
| `onDensityChanged` | ArkTS → Dart | `{event: 'density', devicePixelRatio: double}` | 取 `display` 的 `densityPixels`；显示缩放会改变逻辑宽度，足以跨档 |

Dart 侧注入点是 `DeviceLayoutNativeFacts`（`lib/src/widgets/native_facts.dart`）：伴生包把姿态 / 原值 / 保留区挂在这个 inherited widget 上，`DeviceLayoutScope` 组装 `WindowMetrics` 时读取；没有伴生包时树里不存在该 widget，行为与纯 Dart 一致。

降级：通道不存在 / 抛错 / 返回 `null` → `notFoldable`、`reservedRegions = []`，不抛异常、不刷屏。错误码 `401` / `1400003` / `1300002` / `1300006` 都要能降级。安全区优先用 `MediaQuery.viewPadding`（已是逻辑像素），实测不足才补通道 ⚠️。

### 7.2 `android` 族（`device_layout_android`）

- 需要 `androidx.window` 的 `WindowInfoTracker` + `FoldingFeature`；Flutter 侧无官方插件，⚠️ 自建还是选现成插件待定；
- 通道名与载荷对齐 `harmony` 版（`posture` / `reservedRegions`），便于核心库统一消费；Android 的 dp 与逻辑像素 1:1，px 只在 `FoldingFeature.bounds` 这类原生矩形里出现，插件内 ÷ `displayMetrics.density` 后上报；
- 多窗口信息（是否处于分屏、自由窗口）可一并上报，但**只做提示与埋点，不改栏数**。
- **`honor` / `vivo` / `xiaomi` / `oppo` 都不需要单独通道**：姿态仍走 `FoldingFeature`，窗口尺寸仍走 `WindowInfoTracker`；`com.hihonor.android.app.ActivityManagerEx` 是「应用主动查询/调用系统分屏」的接口，属于应用侧能力，不进本库的只读通道。`device_layout` 只通过 `WindowQuirks` 告诉调用方「这台设备支持系统分屏、分屏态会隐藏状态栏」，要不要调、什么时候调由应用决定。OPPO 的平行视窗（`easygo.json`）与 Activity embedding 同理——它们是**应用侧配置**（`AndroidManifest` + `easygo.json` / `SplitPairRule`），库只上报 `supportsInAppDualPane`，不代应用做声明。

### 7.3 `apple` 族（`device_layout_apple`）

- 需要读三样东西：`horizontalSizeClass` / `verticalSizeClass`、铰链状态与**连续角度**（`onHingeChange` / `UIHingeInteraction`）、`ReservedRegion`（折痕与摄像头遮挡）；
- Flutter 无官方封装，需自建 Swift 插件；`MediaQuery.sizeOf` 能拿到开合后的窗口尺寸（这部分开箱可用），但**读不到尺寸类别与铰链**；
- 通道载荷对齐 `harmony` 版（`posture` / `hingeAngle` / `reservedRegions`），核心库统一消费；Swift 侧拿到的 `ReservedRegion` 是 pt（与逻辑像素 1:1），若是 px 则先 ÷ `UIScreen.scale`；
- 低版本、非折叠设备、或 macOS 桌面窗口：`posture = notFoldable`、`reservedRegions = []`、`hingeAngleDegrees = null`，尺寸类别缺失时退回阈值判定；
- 双屏同时显示（外屏当提词器一类）属于 Scene 级能力，不在本库范围。

---

## 8. 与既有库的边界

| 库 / 技能 | 提供 | 与本库的关系 |
|---|---|---|
| `device_info_plus` | 设备类型枚举、型号 | **可选依赖**，只用于挑选默认派生平台；不参与布局 |
| `display_metrics` | 屏幕物理分辨率、DPI | **互补**。「屏幕」口径，不能替代「窗口」口径 |
| `tablet_adaptive` | 容器约束 → list-detail | **部分重叠**。它只做容器、不做规范数值与姿态；若已满足需求，本库没必要上 |
| `flutter_adaptive_scaffold` | 单平台断点与脚手架 | **部分重叠**。只有一套平台口径；本库的 `android` 平台与它数值一致，可互操作 |
| `adaptive_layout`（停更） | 三档换 widget | **不重叠**。它只有 `small/medium/large` 三档、按屏幕宽度挑 widget；本库是平台规范 + 设备族 + 栅格 + 姿态 |
| `flutter_screenutil` | 设计稿等比缩放 | **冲突**。它按 dpr 等比缩放设计稿数值，与「固定逻辑像素 + 8 网格」语义不同，同一项目不要混用 |
| UI 组件库 | 组件、皮肤、交互 | **互补**。组件库内部若需分档，应依赖本库而不是各自带阈值 |
| 面向 Agent 的布局决策技能 | 写代码时的决策树、栅格组件用法 | **实现参考，不是运行时依赖**。不管姿态、悬停、折痕、安全区 |

---

## 9. 验证方案

### 9.1 单测（纯 Dart，目标 100% 覆盖判定逻辑）

| 用例 | 断言 |
|---|---|
| `harmony` 边界 `319/320/599/600/839/840/1439/1440` | 落 `xSmall/compact/medium/expanded/extraLarge` |
| `android` 边界 `599/600/839/840/1199/1200/1599/1600` | 落 `compact/medium/expanded/large/extraLarge` |
| 高宽比边界 `0.799/0.8/1.199/1.2`（`harmony`） | `landscape/square/portrait`；**反向实现必须失败** |
| 高度类边界 `479/480/899/900`（`android`） | `compact/medium/expanded` |
| 跨平台族不可比 | 1500vp：`harmony`→`extraLarge`、`android`→`large`；768×1024：`apple`→`regular`、`android`→`medium` |
| 维度能力 | `android` 平台下 `aspect == null`；`harmony` 平台下 `heightClass == null`；`apple` 两者皆 `null` |
| 设备族判定 | 短边 `599/600/899/900` → `handset/tablet/desktop`；`374×827 ↔ 827×374` 转屏后 `family` 不变 |
| 形态声明优先 | `1366×768` 未声明 → `tablet`；`formFactor: desktop` → `desktop`，且 `widthClass` / `grid` / `recommendedPanes` 与未声明时逐项相等 |
| 规范来源 | `harmony`→`harmony`、`android`→`material`、`apple`→`cupertino`；`honor` / `vivo` / `osta` 与父平台相同；`ResolvedPlatform` 覆写后不变 |
| 标准组合 | `(tablet, android)` 与 `(tablet, harmony)` 的 `grid.columns` 与 `minTouchTarget` 各自符合本平台；同一窗口下 `family` 相同但标准不同 |
| 派生继承 | `osta` 未声明任何差异时，其 `widthThresholds` / `grid` / `supports` 与 `harmony` 逐字段相等；`rootId` 为 `harmony` |
| 派生只改 quirks | `honor` / `xiaomi` / `oppo` 的 `widthThresholds`、`gridFor` 与 `android` 完全相等，但 `maxSplitPanes`、`splitStatusBar` 等 quirks 不同 |
| 派生覆写栅格 | `vivo` 在 `523/524` 与 `919/920` 处列数从 4→8、8→12；同一宽度下 `android` 仍是 4 列或 8 列；`vivo.widthThresholds` 与 `android` 相等 |
| 覆写必须有出处 | `DerivedPlatform` 传了 `widthThresholds` 但 `source` 为空 → 构造断言失败 |
| 不可跨族 | 声明 `parent: apple` 的 `osta` 被拒绝（或断言失败） |
| 维度只减不增 | 声明父平台没有的 `WindowDimension` → 断言失败；收窄但不给 `source` → 断言失败；删掉一个维度后该维度返回 `null` |
| 三级派生不成立 | `DerivedPlatform(parent: osta)` 编译期即报错（`parent` 类型是 `BasePlatform`）；不依赖运行期检查 |
| 单位与 dpr 无关 | 同一窗口在 `dpr = 1.0 / 2.0 / 3.0` 下 `widthClass`、`grid`、`hysteresis` 结果完全一致；`size.width × dpr` 等于通道上报的物理像素 |
| 换算可逆 | `logicalPixelsToPhysical(16) / dpr == 16`；`physicalPixelsToLogical(64) * dpr == 64`；`dpr = 3.0` 时 `16 → 48` |
| 空间滞回 `834→838→842→838→834` | 档位只在 842 切一次，回落到 838 不切回 |
| 时间防抖 `834→842→838`（间隔 < 150ms） | 只发一次最终 `medium` |
| 转屏 `374×827 ↔ 827×374` | `family` 不变；`aspect` 从 `portrait` 变 `landscape`；`hasShortHeight` 翻转 |
| 姿态原值 `1/2/3/11/12/13/21/22/23` | 映射正确，`rawPostureCode` 可读回 |
| 铰链角度 | `0° / 90° / 179°` 与 `posture` 组合一致；`null` 时不影响判定 |
| 保留区 | 空列表时 `HingeSafeArea` 零 padding；有保留区时 padding 与矩形一致 |
| 无界约束 | `DeviceLayoutBuilder` 不抛异常，回退 `MediaQuery` |
| 状态连续性 | 断点切换前后 `list` 滚动偏移与 `detail` 输入文本不变 |
| 上限与窄容器 | `harmony` 下 `2220/2400/4000` 内容区 ≤ 2220；340 逻辑像素容器下 `16+328+16` 不溢出 |

### 9.2 设备矩阵

| 设备类 | 平台族 | 覆盖 | 可测性 |
|---|---|---|---|
| 平板（11" 级） | `harmony` | `tablet` + `expanded` + 12 列 + 2220 上限 | 现成 |
| 直板手机（竖 / 横） | `harmony` | `handset` + `compact` + 转屏 `aspect` 翻转 | 现成 |
| 直板手机（Android 12） | `android` + `honor` | `handset` + `compact` + 派生平台 quirks 冒烟 | 现成 |
| 可调窗口模拟器 | `android` | 五档全覆盖 + 拖拽缩放 | 现成 |
| 折叠机（内折，外屏 / 内屏 / 半折） | `apple` | `compact ↔ regular` + 半折 + ReservedRegion | 模拟器（姿态控制工具） |
| 折叠机（双折 / 三折 / 阔折叠） | `harmony` | `compact → medium → expanded`、九姿态、折痕避让 | 模拟器 |
| 折叠机（内折 / 竖折） | `android` + `honor` / `vivo` / `xiaomi` / `oppo` | 姿态切换；`vivo` 四分屏、`xiaomi` 分屏 `sw240` 最窄档、`oppo` 平行视窗与悬停（上内容下操作）；分屏态状态栏补偿 | **无设备** ⚠️（四家多窗口行为有官方文档，但无真机） |
| 平板 / 桌面窗口 | `apple` | `regular` + 分屏 / 台前调度 / 自由缩放 | **无设备** ⚠️ |
| 2in1 | `harmony` | `desktop` + `extraLarge` + 2220 上限 | **无设备** ⚠️ |

README 的「已验证设备」必须如实标注，不得把模拟器结论写成真机结论。折叠姿态优先用模拟器的姿态控制工具走一遍（三折的九姿态、折叠机的开合与半折），切完形态重新拉起再截图。

### 9.3 集成走查清单

| # | 场景 | 判定 |
|---|---|---|
| 1 | 控件被截断 | 内容区有 `Scroll / List / WaterFlow` 兜底；提交、确认、关闭始终可见 |
| 2 | 软键盘顶掉发送按钮 | 底部操作区随键盘收缩 |
| 3 | 展开后还是小屏布局 | 列表 / 详情 / 相关推荐按档位并排，不做整体放大 |
| 4 | 旋转 / 全屏切换后回不来 | 旋转、进全屏、退全屏三条路径各验一次，阅读位置接得上 |
| 5 | 多次开合后字号、图标突变 | 初始化按当前档位取值，监听成对注册解绑 |
| 6 | 指南针 / 地图朝向偏了 | 按当前显示方向补偿传感器坐标 |
| 7 | 弹窗被截断或关了还在 | 宽高用百分比；关闭按钮在弹窗内；控制器单实例 |
| 8 | 折痕 / 导航栏遮挡 | 折痕与保留区用 `HingeSafeArea`；导航栏优先 `viewPadding` ⚠️ |
| 9 | 三平台族同页对比 | 同一页面在 `harmony` / `android` / `apple` 下各截一图，确认差异**只来自平台**，不来自派生平台 |
| 10 | 构建工具链版本 | 折叠形态在旧/新 SDK 下表现不同，升级 SDK 当作一次界面回归 |
| 11 | 开合过程中状态 | 半折 → 展开 → 合上连续操作，滚动位置、输入中文本、播放进度均不丢 |

---

## 10. 风险与未决

| # | 风险 / 未决 | 处理 |
|---|---|---|
| R1 | 三套规范数值来源不同，混用会得到「看着对但不符合任何官方规范」的结果 | 平台显式声明 + 调试构建打印 `platform=<id> parent=<id>`；跨平台族比较加断言 |
| R2 | 默认平台按系统自动探测，使用者可能以为在用官方值 | 同上；`platform.specSource` 如实标注 `harmony` / `material` / `cupertino`，桌面窗口不再只看到 `android`；README 表格逐条列出默认值来源 |
| R3 | `apple` 不公开数值阈值，阈值只能近似 | 首选读尺寸类别（官方语义）；阈值仅兜底并标注「非官方」；不假装精确 |
| R4 | `android` 栅格数值（margin 16 / gutter 16-24）需复核 | 实施前对照官方布局网格规范；复核前标 ⚠️ |
| R5 | 派生平台的系统行为无真机可验 | 只落可量化 quirks，`source` 必填出处；无出处就完全继承。`honor` / `vivo` / `xiaomi` / `oppo` 的多窗口行为已有官方文档，`mayBeForcedIntoMultiWindow` 四家均为 `null` 等真机 |
| R6 | 双轴组合值 `11–23` 语义未逐项核对 | 归 `combined` + 原值透传；不推导设备形态 |
| R7 | 折痕区域接口在折叠/展开态语义未验证 | 实施前真机核对；不可用则退化为「只给 posture」 |
| R8 | `android` 折叠能力插件选型未定 | 0.1.0 不做；出现真机需求时再定，不阻塞核心库 |
| R9 | 派生机制被当成「加机型分支」的入口 | 构造器强制 `source`；评审以「能不能完全继承」为第一判据 |
| R10 | 折叠过渡期布局重算抢主线程 | 滞回 8 逻辑像素 + 防抖 150ms；多事件连发顺序已确认（§3.8） |
| R11 | 断点切换重建组件树导致滚动/输入/播放状态丢失 | `preserveState: true` + 稳定 Key；单测钉住 |
| R12 | 设备覆盖不足（折叠机、平板、2in1 多数无真机） | 模拟器姿态工具 + 官方尺寸表；README 如实标注「未验证」 |
| R13 | 范围扩张导致 0.1.0 迟迟不发 | 0.1.0 只做纯 Dart 核心 + `device_layout_harmony`；其余伴生包后置 |
| R14 | `apple` 姿态/保留区 API 有最低系统版本要求，且 Flutter 无官方封装 | 自建 `device_layout_apple`；不满足条件一律降级为 `notFoldable` |
| R15 | 换构建工具链版本就会改变折叠形态下的界面表现 | 升级当作一次界面回归；§9.3 第 10 条固定检查 |
| R16 | 派生链过深导致「这个值来自谁」无法追溯 | 结构上消除：`DerivedPlatform.parent` 的类型是 `BasePlatform`，三级派生编译期失败；再往下的差异只能走 `quirks` 或应用覆写 |

---

## 11. 里程碑

| 阶段 | 内容 | 出口条件 |
|---|---|---|
| M0 | 本设计文档定稿 | 确认 D1–D9 |
| M1 | 核心库 + 单测（三平台） | 单测全绿；三平台边界、跨平台族不可比、维度能力、设备族判定、标准组合、派生继承与覆写约束、滞回/防抖、姿态映射、保留区几何全过；高宽比反向实现必须失败 |
| M2 | example 端到端验证 | 同一页面在 `harmony` / `android` / `apple` 三套平台下正确切换档位与栅格；派生平台 `osta` 继承结果与父平台逐字段一致；状态保持、无界回退、窄容器夹紧均通过 |
| M3 | `device_layout_harmony` 通道 + 姿态 | 三折叠模拟器走完九姿态；`rawPostureCode` / `reservedRegions` 有记录（未真机则标注） |
| M4 | `0.1.0` 发布（`atomgit.com/eltoro/device_layout` + annotated tag） | 按 §12 清单 |
| M5 | `device_layout_apple`（0.2.0） | 折叠机模拟器走外屏 / 内屏 / 半折；`hingeAngleDegrees` 与 `reservedRegions` 有数据；不满足系统版本要求时降级正确 |

**先做 M1 + M2 的理由：** 80% 的价值在纯 Dart 层（三套规范 + 设备族标准 + 平台派生 + 栅格 + 语义判定），且 example 就能验证完。伴生包等验证条件具备再做。

---

## 12. 仓库与发布规范

- 仓库：主仓 `atomgit.com/eltoro/device_layout`（个人仓，先自用；日常推送走 `origin`）；GitHub 镜像 `github.com/bigedev/device_layout`（远端名 `github`，仅发布时手动推），pubspec 的 `repository` / `issue_tracker` 指向 GitHub —— pana 只认 GitHub / GitLab / Bitbucket，atomgit 地址判不合规
- 包名：`device_layout`（pub 2026-12-09 核未占用）。`adaptive_layout` 已被 2022 年停更包永久占用、不可用；`adaptive_layouts` 复数虽可用，但与停更包仅差一个字母，易被误认为续作，放弃
- 目录：`lib/` `test/` `example/`（完整可运行 app）`ohos/` `ios/` `macos/`（仅伴生包）`doc/`
- 决策文档：`doc/design.md` 保持中文；对外门面按社区规范拆中英双份，已备 `README.md` / `README.cn.md`、`CHANGELOG.md` / `CHANGELOG.cn.md`，两份互加语言切换链接。`doc/` 与中文版都进 `.pubignore`，不进发布包
- `LICENSE`（MIT）、`.gitignore`、`.pubignore`、`analysis_options.yaml` 已按 `chinese_codec` / `hyperlens` 的规范备好；CHANGELOG 版本标题写成 `## <版本> - <YYYY-MM-DD>`（日期取 annotated tag 的 taggerdate）；对外文档按正式发布口径写，不出现「预发布」「草案」「尚未发布」等字样
- 发布走 `tool/publish.sh`（`--dry-run` 只检查）：版本 / 两份 CHANGELOG 标题一致 / pana 元数据 / 工作区干净 / analyze + test（核心与 example）/ dry-run 归档自检。**`.pubignore` 存在时 pub 不读 `.gitignore`，且只按 basename 匹配**——OHOS 示例的本机签名配置必须靠 `build-profile.json5` 这类裸文件名排除，路径写法实测无效；脚本会把归档清单再筛一遍，命中就停
- `analysis_options.yaml`：`include: package:flutter_lints/flutter.yaml` + `strict-casts` / `strict-raw-types`
- `pubspec.yaml`：`description` 60–180 字符；`topics` ≤ 5；**只写 `repository` / `issue_tracker` 指向 GitHub，不写 `homepage`** —— homepage 会被 pana 抓，指 atomgit 等于再报一条 unreachable
- tag：**纯包版本 `0.1.0`**，不加平台后缀
- 历史：单一历史线；两个远端都已用 API 建好（`auto_init: false`，均公开）

---

## 附录 A：待确认清单

1. D6：派生平台只允许「继承 + 有出处的覆写」，构造器强制 `source` —— 是否同意？是否还需要「整族覆写」（一次改掉某平台族全部派生平台）的通道？
2. D7：六档枚举 + 跨平台族不可比，是否比「每平台各自一套枚举」更好用？后者类型更安全但业务代码无法统一。
3. D8：官方缺失维度返回 `null`，业务代码要多判空 —— 可接受，还是给一个「最接近」的兜底值（会误导）？
4. `apple` 首选尺寸类别、拿不到时才用阈值兜底 —— 是否接受「同一 App 在能读尺寸类别与读不到时档位可能不同」？
5. 0.1.0 是否只做核心 + `device_layout_harmony`，把 `device_layout_apple` / `device_layout_android` 后置？
6. 空间滞回 8 逻辑像素 + 防抖 150ms 是否合适？还是收到 4 / 100ms？
7. `HingeSafeArea` 是否值得进 0.1.0（此时只有 `harmony` 有保留区数据），还是等 `apple` 伴生包一起？
8. 应用私有阈值（例如把 `lg` 起点从 840 提到 900、用 480 判矮屏）是保持为覆写，还是把其中确定有普遍性的提为平台默认值？
9. 设备族的短边阈值 `600 / 900` 是统一一套，还是按平台族分别定（`harmony` 与 `android` 的平板分界是否应该不同）？

---

## 参考资料

> 链接均为 2026-12-09 核对的现行地址。厂商文档会改版，实施前如遇 404，按标题在对应开发者中心检索。

### `harmony` 族

- 响应式布局最佳实践（断点定义、断点面向窗口而非设备类型、横向五档与纵向高宽比）：<https://developer.huawei.com/consumer/cn/doc/best-practices/bpta-multi-device-responsive-layout>
- 响应式布局开发指南（断点 / 媒体查询 / 栅格）：<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/responsive-layout>
- `WidthBreakpoint` / `HeightBreakpoint` 枚举说明：<https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-appendix-enums>
- 三折叠应用开发（9 种折叠状态、`getFoldStatus` / `getFoldDisplayMode`、「布局适配应优先基于响应式断点」）：<https://developer.huawei.com/consumer/cn/doc/best-practices/bpta-matext-guide>
- 阔折叠 / 阔直板应用开发：<https://developer.huawei.com/consumer/cn/doc/best-practices/bpta-purax-guide>
- 双折叠应用开发：<https://developer.huawei.com/consumer/cn/doc/best-practices/bpta-foldable-guide>
- 折叠屏悬停态（折痕避让、悬停交互规范）：<https://developer.huawei.com/consumer/cn/doc/best-practices/bpta-folded-hover>
- `FolderStack` 组件（自动避让折痕，仅双折叠生效）：<https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-container-folderstack-0000001821000897>
- 折叠屏应用开发：适配指南（开合事件顺序、常用接口汇总）：<https://developer.huawei.com/consumer/cn/blog/topic/03210770836973250>
- 《HUAWEI Mate X8 折叠屏适配：一套布局接住单屏、双屏和三屏》：<https://developer.huawei.com/consumer/cn/blog/topic/03230406486389080>
- `@ohos.display`：<https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-display>
- `Window` 接口：<https://developer.huawei.com/consumer/cn/doc/harmonyos-references/arkts-apis-window-window>

### `android` 族

- Window size classes（Material 3）：<https://m3.material.io/foundations/layout/applying-layout/window-size-classes>
- `WindowSizeClass` 参考：<https://developer.android.com/reference/androidx/window/core/layout/WindowSizeClass>
- `FoldingFeature`：<https://developer.android.com/reference/androidx/window/layout/FoldingFeature>

### `honor` 族（`android` 派生）

- 折叠屏开发者适配指导（响应式/自适应布局优先、「强烈不建议通过判断厂商及机型的方式做特殊 UI 适配」、高宽比 1.0–2.4、4:3 旋转分界、`DisplayCutout` 挖孔 API）：<https://developer.honor.com/cn/docs/11100/guides/foldable_device_developer_adaptation_guide>
- 多窗口交互（悬浮窗 / 分屏 / 平行视界三类；分屏与平行视界比例表；分屏态隐藏状态栏需补高；悬浮窗个数上限）：<https://developer.honor.com/cn/docs/11101/guides/05.multi-window_interaction>
- 折叠屏设计规范·典型布局与适配规范（分栏 `1:1` / `2:3`、挪移、重复布局；挖孔屏信号栏 ≤ 34dp）：<https://developer.honor.com/cn/docs/11101/guides/04.layout_adaptation>
- 多任务接口适配指导（MagicOS 10.0+，`ActivityManagerEx#getSupportedWindowOperations`、`changeActivityPosition`）：<https://developer.honor.com/cn/docs/adaptation_guide/guides/multi_task_split_screen_adaptation_guide>

> 荣耀开发者平台是 SPA，多数正文需 JS 渲染；若直接抓取拿到空壳，可改用旧域 `developer.hihonor.com` 的同路径地址（部分页面保留 SSR 正文）。

### `vivo` 族（`android` 派生）

- HIG·布局（断点只给「紧凑 / 扩展 / 沉浸」三档语义；**栅格 4 列 `< 524`、8 列 `[524, 920)`、12 列 `≥ 920`**；边距与间距分默认 / 宽松两档）：<https://developers.vivo.com/hig/7dcd491aabc843edbb4a19b5faf51db0>
- HIG·多窗口（直屏两分屏、折叠屏与平板最多四分屏；小窗直屏 1 个 / 折叠内屏与平板 2 个；**仅位于顶部的分屏窗口需预留状态栏**；子窗口位置按所属窗口而非整屏计算）：<https://developers.vivo.com/hig/837d281c8904491ea8ba00ab023dd9ce>
- 分屏适配指南（`resizeableActivity`、用 `getResources().getDisplayMetrics()` 而非 `getDefaultDisplay()`、横竖屏用 `Configuration.orientation` 判断、分屏下屏与小窗无状态栏）：<https://dev.vivo.com.cn/documentCenter/doc/573>
- 折叠屏适配指南（应用多窗「左静右变 / 左变右变」；折叠屏判定反射 `android.util.FtDeviceInfo#getDeviceType`）：<https://dev.vivo.com.cn/documentCenter/doc/597>
- 多窗口（分屏小窗）功能适配指南（X Fold 主屏接近 `4:3`、横竖屏切换的 `configChanges` 组合）：<https://dev.vivo.com.cn/documentCenter/doc/616>

> vivo HIG 页面同样是 SPA；栅格 `524 / 920` 取自页面检索摘要，实施前须在浏览器里复核一次。

### `xiaomi` 族（`android` 派生）

- 折叠屏适配说明（分屏 / 自由窗口 / 掌上 PC；MIX FOLD 展开态分屏三档最小宽度 `sw240 / sw333 / sw427`（竖）与 `sw321 / sw446 / sw571`（横）；掌上 PC 判定 `uiMode & 0x2000`；自由窗口宽高比 `9:16`）：<https://dev.mi.com/xiaomihyperos/documentation/detail?pId=1284>
- 大屏设备适配说明（动态布局四种策略：拉伸 / 缩放 / 拓展 / 重新布局；弹窗最大不超过屏高 70%）：<https://dev.mi.com/xiaomihyperos/documentation/detail?pId=1484>
- 大屏应用 UX 设计指南（**明确采用 Google 断点 `<600 / 600–840 / ≥840` 与高度 `<480 / 480–900 / ≥900`**；4 / 8 / 12 栏；窗格宽 280–600dp；**平行视窗「如无必要，不推荐应用接入与使用」**）：<https://dev.mi.com/xiaomihyperos/documentation/detail?pId=2041>

### `oppo` 族（`android` 派生）

- 三方应用开发适配指导书（折叠 / 平板大屏适配总纲；**栅格栏数按宽度断点取：小屏 4 / 中屏 8 / 大屏 12**；「分屏、面板、扩充层级等独立窗口或页面，应根据每个页面的宽度判定所属断点与栅格的栏数」；8 栏缩进 2 栏、12 栏缩进 4 栏；侧边导航展开时右侧保持原栏数；悬停「上部展示内容、下部扩展操作」；2.5.2 应用自分屏）：<https://open.oppomobile.com/new/developmentDoc/info?id=11308>
- OPPO 自研平行视窗适配说明（`AndroidManifest` 加 `meta-data` + `assets/easygo.json`，`function: magicwindow`，`mode` / `defaultDualActivities` / `transActivities` / `Activities` 参数）：<https://open.oppomobile.com/new/developmentDoc/info?id=11127>
- Activity embedding（原生平行视窗）适配指导书（`SplitPairRule`；`splitRatio` 默认 0.5；**`splitMinWidth` 建议 600dp**；`splitMinSmallestWidth` 建议 600dp）：<https://open.oppomobile.com/new/developmentDoc/info?id=11307>
- 竖折手机外屏应用开发适配指导书（外屏窗口尺寸口径、主副同显、`getCurrentWindowMetrics()` 取代 `Display#getSize`）：<https://open.oppomobile.com/new/developmentDoc/info?id=12736>
- 折叠屏 / 平板适配文档索引（含 ITGSA 大屏设备应用适配白皮书、附录一 Activity embedding、附录二 自研平行视窗、附录五 折叠屏系统影响逃逸方式）：<https://open.oppomobile.com/new/developmentDoc/info?id=11127>

> OPPO 开放平台同样是 SPA，正文需 JS 渲染；上述事实取自页面检索摘要（2026-12-11 核对）。**自有断点阈值与 margin / gutter 数值未在文档中出现**，因此 `oppo` 不做覆写；若后续在 ITGSA 白皮书里查到自有数值，再按 D6 补 `source` 与覆写。

### `apple` 族

- 三步让你的 App 在折叠 iPhone 上大放异彩（禁止主屏幕尺寸 / 设备方向 / idiom，尺寸类别锚点，姿态控制工具）：<https://developer.apple.com/cn/iphone-duo/prepare/>
- Tech Talk《Prepare your app for iPhone Duo》（尺寸类别、从 Scene 取屏、ReservedRegion）：<https://developer.apple.com/cn/videos/play/tech-talks/111461/>
- 折叠 iPhone 发布公告：<https://www.apple.com/cn/newsroom/2026/09/apple-unveils-iphone-duo/>
- 开发者适配公告（布局与保留区、铰链、场景配件、摄像头）：<https://developer.apple.com/cn/newsroom/2026/10/developers-bring-incredible-new-app-experiences-to-iphone-duo>
- HIG Layout：<https://developer.apple.com/design/human-interface-guidelines/layout>
- HIG Size classes：<https://developer.apple.com/design/human-interface-guidelines/layout#Size-classes>
- MacBook Pro（PROLED XDR 显示屏）产品页，「触控为机型能力」的依据（同页机型对比里 mini-LED 机型标注「触控屏不适用」）：<https://www.apple.com.cn/macbook-pro/proled-xdr-display/>
- App Store Connect 截屏规范：<https://developer.apple.com/cn/help/app-store-connect/reference/app-information/screenshot-specifications>

### 其他

- 面向 Agent 的屏幕窗口尺寸适配技能：<https://matrix.openharmony.cn/#/skillSquare/details?id=6a15c4343a79e364c8d3b6f8>
