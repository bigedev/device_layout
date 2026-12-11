# device_layout_example

`device_layout` 与 `device_layout_harmony` 的可运行示例。

页面只有一棵组件树，切平台时只改宽度、栏数与显隐：

- 启动时按运行环境自动选平台（鸿蒙 `ohos` → `harmony`，安卓 → `android`，
  iOS / macOS → `apple`，其余 → `android`），分段控件可以强制覆盖；Web 上没有 `dart:io`，
  改读 `defaultTargetPlatform` 取宿主系统，浏览器跑在 macOS 上就按 `apple` 算；
- 列表是宽度样本（320 … 1920）。每行显示该宽度在当前平台下的档位与列数，
  详情栏是这一宽度的完整标准，所以换一行数值就会变；
- 事实面板：当前窗口的档位、设备族、形态声明（`form factor`，未声明为 `—`）、规范来源
  （`spec`：`harmony` / `material` / `cupertino`）、栅格、栏数、最小触控、高宽比 / 绝对高度 /
  尺寸类别、quirks，以及派生平台是否仍与父平台逐字段一致；
- 1 / 2 / 3 栏来自 `recommendedPanes`，第三栏用 `LayoutGrid` 预览选中样本宽度的栅格；
- 状态保持：备注输入、计数器、列表滚动位置在切换平台后不丢；
- 两个边界：`LayoutGrid` 在无界宽度下回退 `MediaQuery`；`contentWidth` 按可用宽度夹紧；
- 接入 `device_layout_harmony` 后，事实面板多出折叠姿态、保留区、鸿蒙断点原值与
  `channel live`；其他平台显示 `channel unavailable`。

## 运行

```bash
cd example
flutter run -d macos        # 桌面
flutter build hap --debug   # 鸿蒙，需要 DevEco Studio
```

## 测试

```bash
flutter test
```
