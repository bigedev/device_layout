import '../metrics/enums.dart';

/// harmony `display.getFoldStatus()` 原值 → 姿态（§3.8 / R6）。
/// 1→unfolded、2→folded、3→halfOpened；11–23 双轴组合值归 combined，不推导形态。
WindowPosture postureFromHarmonyStatus(int? raw) {
  if (raw == null) return WindowPosture.unknown;
  switch (raw) {
    case 1:
      return WindowPosture.unfolded;
    case 2:
      return WindowPosture.folded;
    case 3:
      return WindowPosture.halfOpened;
    case 11:
    case 12:
    case 13:
    case 21:
    case 22:
    case 23:
      return WindowPosture.combined;
    default:
      return WindowPosture.unknown;
  }
}

/// android `FoldingFeature.state` 原值 → 姿态。0 = FLAT、1 = HALF_OPENED。
WindowPosture postureFromFoldingFeature(int? raw) {
  if (raw == null) return WindowPosture.unknown;
  switch (raw) {
    case 0:
      return WindowPosture.unfolded;
    case 1:
      return WindowPosture.halfOpened;
    default:
      return WindowPosture.unknown;
  }
}

/// apple 铰链状态字符串：closed / partiallyOpen / fullyOpen → 姿态。
WindowPosture postureFromHingeState(String? state) {
  switch (state) {
    case 'closed':
      return WindowPosture.folded;
    case 'partiallyOpen':
      return WindowPosture.halfOpened;
    case 'fullyOpen':
      return WindowPosture.unfolded;
    default:
      return WindowPosture.unknown;
  }
}
