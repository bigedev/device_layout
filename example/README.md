# device_layout_example

Runnable demo for `device_layout` and `device_layout_harmony`.

The page keeps one widget tree and only changes widths, pane count and visibility:

- platform is picked from the running environment at startup (`ohos` → `harmony`,
  Android → `android`, iOS / macOS → `apple`, everything else → `android`), and the segmented
  control overrides it. On the web `dart:io` is unavailable, so the host OS is read through
  `defaultTargetPlatform` — a browser on macOS counts as `apple`;
- the list holds sample widths (320 … 1920). Each row shows the width class and column count
  that width gets on the current platform, and the detail pane shows that width's full
  standard — so switching rows always changes the numbers;
- facts panel: the current window's width class, device family, declared form factor (`—`
  when nothing is declared), spec source (`spec`: `harmony` / `material` / `cupertino`), grid,
  pane count, touch target, aspect / height / size class, quirks, and whether the derived
  platform still matches its parent;
- 1 / 2 / 3 panes from `recommendedPanes`, with `LayoutGrid` in the third pane previewing the
  selected sample width;
- state preservation: the note field, counter and list scroll position survive platform
  switches;
- two boundary cases: `LayoutGrid` under an unbounded width falls back to `MediaQuery`,
  and `contentWidth` clamps to the available width;
- with `device_layout_harmony`, the facts panel also shows fold posture, reserved regions,
  the raw HarmonyOS breakpoints and `channel live`; other platforms show `channel unavailable`.

## Run

```bash
cd example
flutter run -d macos        # desktop
flutter build hap --debug   # HarmonyOS / OpenHarmony, needs DevEco Studio
```

## Test

```bash
flutter test
```
