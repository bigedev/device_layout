# 更新日志

[English](https://github.com/bigedev/device_layout/blob/main/CHANGELOG.md) | **简体中文**

## 0.1.0 - 2026-12-11

首个版本——核心 `device_layout` 加 `device_layout_harmony` 伴生包。

- 面向 `harmony` / `android` / `apple` 及两级派生平台的窗口驱动布局标准。
- 派生平台 `honor` / `vivo` / `xiaomi` / `oppo`，只落有出处的 quirks；仅 `vivo` 覆写栅格。
- `WindowMetrics` 快照、`LayoutStandards` 决策对象、六档宽度、栅格规格与折叠姿态 / 保留区数据。
- 全程逻辑像素；物理像素只出现在显式换算边界。
- `PlatformSpec.specSource` 标明数值来源（`harmony` / `material` / `cupertino`）：桌面窗口上平台 id 是 `android`、规范来源是 Material 3，两者不再混为一谈。
- `WindowMetrics.formFactor` 与 `DeviceLayoutScope(formFactor:)`：形态可由应用声明，为 null 才按短边推断，桌面窗口不会被标成平板。
- 探测不到平台时按 `android`（Material 3 窗口尺寸类别）算，桌面与 Web 不会凭空多出 `xSmall` 档与 2220vp 内容上限。
