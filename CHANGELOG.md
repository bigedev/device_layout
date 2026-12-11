# Changelog

[简体中文](https://github.com/bigedev/device_layout/blob/main/CHANGELOG.cn.md) | **English**

## 0.1.0 - 2026-12-11

First release — core `device_layout` plus the `device_layout_harmony` companion package.

- Window-driven layout standards for `harmony`, `android`, `apple` and two-level derived platforms.
- Derived platforms `honor`, `vivo`, `xiaomi` and `oppo`, limited to cited quirks; only `vivo`
  overrides the grid.
- `WindowMetrics` snapshot, `LayoutStandards` decision object, six width classes, grid specs and
  fold posture / reserved-region data.
- Pure logical-pixel arithmetic; physical pixels only at explicit conversion boundaries.
- `PlatformSpec.specSource` reports where the numbers come from (`harmony` / `material` /
  `cupertino`), so a desktop window is not described by its platform id alone (`android` +
  Material 3).
- `WindowMetrics.formFactor` and `DeviceLayoutScope(formFactor:)` let an app declare its form
  factor; the short side is only used when nothing is declared, so desktop windows are not
  labelled tablets.
- Undetected platforms fall back to `android` (Material 3 window size classes), so desktop and
  Web windows no longer inherit an `xSmall` band or the 2220vp content cap.
