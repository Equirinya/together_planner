import 'package:couple_planner/core/language.dart';
/// How an expense total is divided among the people it involves.
///
/// Every mode ends up producing the same thing: a map of person id to an
/// integer number of minor units (cents) that sums to the expense total
/// *exactly*. The conversion lives in `../services/split_calculator.dart`;
/// this enum only names the modes and describes what their raw input means.
enum SplitMode {
  /// Split evenly. Input is `{personId: 1}` for everyone included.
  equal('equal'),

  /// Integer weights, e.g. `{alice: 2, bob: 1}` — "the couple counts double".
  shares('shares'),

  /// Basis points (hundredths of a percent). Must total exactly 10000.
  percent('percent'),

  /// Minor units per person. Must total exactly the expense amount.
  exact('exact'),

  /// Fixed extras per person; whatever is left is split equally.
  adjustment('adjustment'),

  /// Not user-selectable — the shape a recorded payment takes in the ledger.
  settlement('settlement');

  const SplitMode(this.key);

  /// Stable string stored in Firestore. Never change these.
  final String key;

  String get label => switch (this) {
        equal => l10n.splitModeEqual,
        shares => l10n.splitModeShares,
        percent => l10n.splitModePercent,
        exact => l10n.splitModeExact,
        adjustment => l10n.splitModeAdjustment,
        settlement => l10n.splitModeSettlement,
      };

  String get hint => switch (this) {
        equal => l10n.splitModeEqualHint,
        shares => l10n.splitModeSharesHint,
        percent => l10n.splitModePercentHint,
        exact => l10n.splitModeExactHint,
        adjustment => l10n.splitModeAdjustmentHint,
        settlement => l10n.splitModeSettlementHint,
      };

  /// The modes offered in the split editor, in display order.
  static const List<SplitMode> selectable = [
    equal,
    shares,
    percent,
    exact,
    adjustment,
  ];

  static SplitMode fromKey(String? key) {
    for (final m in SplitMode.values) {
      if (m.key == key) return m;
    }
    return SplitMode.equal;
  }
}
