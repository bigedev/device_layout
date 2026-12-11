# device_layout

English | [简体中文](https://github.com/bigedev/device_layout/blob/main/README.cn.md)

Window-size-driven layout standards for Flutter across `harmony`, `android` and `apple`. One API answers "what layout standard applies to this window" — width class, grid, pane count, touch-target size and fold geometry — from the same rules that back each platform's official guidance.

## Why

Three platform families are converging on the same idea: **the window, not the device, is the source of truth for layout.**

- `harmony` defines breakpoints by window width and aspect ratio; a split-screen or floating window is no longer the screen.
- `android`'s `WindowSizeClass` is based on the window, not the display.
- `apple`'s HIG asks for layout by size class and available space, and explicitly forbids inferring a device model from `userInterfaceIdiom` or a size class.

A window-driven library therefore survives rotation, split-screen, window resizing and new devices; a device-driven one does not.

The three standards also disagree in ways you cannot average away: `harmony` starts `xl` at 1440vp, `android` starts `extraLarge` at 1600dp, and `apple` publishes no numeric threshold at all. So the package never merges them into one "compatible" set of numbers. It picks a platform, keeps each family's thresholds exact, and marks the dimensions a family does not define as absent rather than guessing.

## What it provides

- **One decision object.** Combine a device family (handset / tablet / desktop) with a resolved platform to get `LayoutStandards`: width class, grid (columns / margin / gutter / max content width), recommended pane count, minimum touch target and platform quirks.
- **Declared form factor.** `family` follows the short side unless the app declares `formFactor` — the only reliable way to tell a desktop window from a tablet of the same size.
- **Two-level platform derivation.** Base platforms are `harmony` / `android` / `apple`; derived platforms (`osta`, `honor`, `vivo`, `xiaomi`, `oppo`, …) inherit everything and may only override with a cited source. A derived platform's parent must be a base platform, so a third level fails at construction.
- **Read-only window snapshot.** `WindowMetrics` carries raw width/height, an aspect band, fold posture, continuous hinge angle and reserved regions (crease / hinge / camera cutouts).
- **Hysteresis and debounce** so a window near a boundary does not flip the layout back and forth, while the widget tree and state survive a change of class.
- **Pure logical pixels throughout.** vp / dp / pt all correspond 1:1 to Flutter logical pixels; physical pixels appear only at platform-channel boundaries and in explicit `logicalPixelsToPhysical` / `physicalPixelsToLogical` conversions.

## What it does not do

| Not provided | Why |
|---|---|
| Device-model → layout mapping | Conflicts with "the window is the source of truth"; Apple also forbids inferring a model from a size class |
| A device database | Models grow without bound; device tables belong to the test matrix, not runtime decisions |
| Cross-platform intersection / max-value thresholds | They match no official spec and cannot be checked against one |
| A separate layout per fold posture | Pane count comes from the width class; posture only drives affordances |
| Pixel scaling (`16.w` style) | Conflicts with fixed logical pixels and the 8px grid; only pure unit conversion is offered |
| Device-info queries, UI skin, input-modality adaptation | Owned by other packages, or orthogonal to this one |

## Install

```bash
dart pub add device_layout
```

Or add the dependency by hand:

```yaml
dependencies:
  device_layout: ^0.1.0
```

## Usage

Provide the platform once at the top of the tree; everything below reads from the snapshot:

```dart
DeviceLayoutScope(
  config: const DeviceLayoutConfig(
    platform: PlatformSpecs.auto,        // or .harmony / .android / .apple
    derived: DerivedPlatforms.auto,       // or .osta / .honor / .oppo / null
    hysteresis: 8,                        // logical pixels
    debounce: Duration(milliseconds: 150),
  ),
  formFactor: null,                     // desktop windows pass DeviceFamily.desktop; null = short side
  child: MaterialApp(/* ... */),
);
```

Read the standard for the current window:

```dart
final d = DeviceLayout.of(context);
d.family;                    // handset / tablet / desktop (declared form factor, else the short side)
d.standards.widthClass;      // xSmall … extraLarge (names comparable only within a family)
d.standards.grid.columns;    // 4 / 8 / 12 by platform and window
d.standards.recommendedPanes;// 1 / 2 / 3
d.standards.minTouchTarget;  // 48vp / 48dp / 44pt — platform-recommended minimum, not a touch capability flag
d.metrics.posture;           // fold posture, or absent
d.metrics.hingeAngleDegrees; // continuous angle, or null
d.metrics.reservedRegions;   // crease / hinge / camera cutouts
d.metrics.formFactor;        // the declared form factor, or null
d.platform.id;               // e.g. 'osta'
d.platform.rootId;           // e.g. 'harmony'
d.platform.specSource;       // 'harmony' / 'material' / 'cupertino' — which spec the numbers come from
```

All dimensions above are Flutter logical pixels. Companion packages (`device_layout_harmony`, `device_layout_apple`, `device_layout_android`) feed fold posture, hinge angle and reserved-region data into the same snapshot; the core library has no native dependency and compiles on desktop, iOS, Android and Web.

### Desktop windows

Desktop apps get the same window logic with a different spec source. Declare the form factor once — geometry cannot tell an iPad from a desktop window of the same size, and without the declaration a 1366×768 window is labelled `tablet`:

```dart
DeviceLayoutScope(
  config: const DeviceLayoutConfig(platform: PlatformSpecs.auto),
  formFactor: DeviceFamily.desktop,
  child: MaterialApp(/* ... */),
);
```

`formFactor` only changes the `family` label: width class, grid and pane count still follow the window width, so dragging from 400 to 2400 behaves exactly as before. On Windows and Linux `PlatformSpecs.auto` resolves to `android`, whose 600 / 840 / 1200 / 1600 thresholds are the Material 3 window size classes and the most neutral desktop baseline; read `d.platform.specSource` when you need to say where the numbers came from (`material` on Windows / Linux, `cupertino` on macOS, `harmony` on HarmonyOS). Wide windows need a content cap of your own — `android`'s grid carries no `maxContentWidth` — which goes in `PlatformOverrides.gridFor` with a cited `source`.

A dedicated `windows` platform is deliberately absent from 0.1.0: Windows publishes its own breakpoints (640 / 1008 epx, measured on the app window), and aligning to them means adding a base platform with those exact numbers, not mapping desktop windows onto `apple`'s non-official fallback thresholds.

## Example

`example/` is a runnable app that picks the platform from the running environment at startup
(`ohos` → `harmony`, Android → `android`, iOS / macOS → `apple`) and lets the segmented control
override it. The list holds sample widths (320 … 1920); each row shows the width class and column
count that width gets on the current platform, and the detail pane shows that width's full
standard. The facts panel shows the current window, 1 / 2 / 3 panes come from `recommendedPanes`,
and the note field, counter and list position survive every switch.

The example also depends on `device_layout_harmony`, so on a HarmonyOS device the facts panel adds
posture, reserved regions, the raw breakpoints and `channel live`; on other platforms the channel
is unavailable and those entries show their degraded values.

## License

MIT — see [LICENSE](LICENSE).
