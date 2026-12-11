/// 宽度档位枚举。枚举值是标签，阈值由平台提供（D7）。
///
/// 跨平台族不可比：`expanded` 在 harmony 是 840–1439，在 android 是 840–1199。
/// 业务代码里的大小比较只在同一个平台族内成立。
enum WindowWidthClass { xSmall, compact, medium, expanded, large, extraLarge }

/// 绝对高度档位（android 的 `heightClass`）；其它平台返回 null（D8）。
enum WindowHeightClass { compact, medium, expanded }

/// 高宽比档位（harmony 的 `HeightBreakpoint`）：高 ÷ 宽。
enum WindowAspect { landscape, square, portrait }

/// 折叠姿态。官方没有设备形态枚举，本库不编造（§3.8）。
enum WindowPosture { notFoldable, folded, unfolded, halfOpened, combined, unknown }

/// 平台提供的维度能力。派生平台只能删，不能加（D6）。
/// `widthClass` 所有平台都有，不在其中。
enum WindowDimension { aspect, heightClass, sizeClass, posture, hingeAngle, reservedRegions }

/// 设备族是标签，由短边派生；转屏 / 分屏 / 拖窗口都不改变它（§3.5）。
/// 阈值 `600 / 900` 为经验值 ⚠️。
enum DeviceFamily { handset, tablet, desktop }

/// 姿态信息来自哪套官方 API。
enum PostureApi { none, foldStatus, foldingFeature, hinge }

/// 分屏态状态栏的布局后果。三家口径不同，布尔表达不了（D6）。
enum SplitStatusBarPolicy { always, topPaneOnly, hidden, unknown }

/// apple 的尺寸类别（语义，非数值阈值）。
enum SizeClass { compact, regular }
