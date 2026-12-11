// Serving counts, and scaling ingredient amounts from one count to another.
// Shared by the recipe page, cooking plans and the shopping-list flows so they
// all agree on what a recipe's stored amounts are for.

/// A recipe may have no serving count (a cake, a loaf). Its stored amounts are
/// then taken to be for this many servings whenever it is planned or scaled,
/// everywhere in the app.
const double kDefaultServings = 2;

/// How many servings [recipe]'s stored ingredient amounts are for.
double amountsServingsOf(Map<String, dynamic>? recipe) =>
    (recipe?['servings'] as num?)?.toDouble() ?? kDefaultServings;

/// [quantity] (unit id → amount) scaled from [from] servings to [to], rounded
/// to two decimals. A zero or negative [from] counts as 1. A fractional one
/// like 0.5 is real and is not rounded.
Map<String, num?> scaleQuantity(Map<String, num?> quantity, double from, double to) {
  final ratio = to / (from <= 0 ? 1.0 : from);
  return quantity.map(
    (k, v) => MapEntry(k, v == null ? null : ((v * ratio) * 100).round() / 100.0),
  );
}

/// The stepper's next count up: quarter steps below 1, a half step up to 1.5,
/// then whole numbers. floor + 1 (not round) keeps up and down symmetric for a
/// count that isn't whole: 2.5 → 3 → 2, never 2.5 → 4.
double nextServings(double v) {
  if (v < 0.5) return 0.5;
  if (v < 0.75) return 0.75;
  if (v < 1) return 1.0;
  if (v < 1.5) return 1.5;
  if (v < 2) return 2.0;
  return v.floorToDouble() + 1;
}

/// The stepper's next count down. Null below 0.25, which means "no count".
double? prevServings(double v) {
  if (v <= 0.25) return null;
  if (v <= 0.5) return 0.25;
  if (v <= 0.75) return 0.5;
  if (v <= 1) return 0.75;
  if (v <= 1.5) return 1.0;
  if (v <= 2) return 1.5;
  return v.ceilToDouble() - 1;
}

/// A count as stored: whole counts as int (other readers expect an int),
/// fractional ones as double.
num servingsForStore(double v) => v == v.roundToDouble() ? v.toInt() : v;

/// A count as shown: "2", "0.5", "1.5" (no trailing ".0").
String formatServings(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();
