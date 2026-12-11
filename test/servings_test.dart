import 'package:couple_planner/features/recipes/servings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a recipe without a count is for the default servings', () {
    expect(amountsServingsOf({'servings': null}), kDefaultServings);
    expect(amountsServingsOf(null), kDefaultServings);
    expect(amountsServingsOf({'servings': 4}), 4);
    expect(amountsServingsOf({'servings': 0.5}), 0.5);
  });

  test('scaleQuantity scales and rounds to two decimals', () {
    expect(scaleQuantity({'g': 250, 'pcs': null}, 2, 4), {'g': 500, 'pcs': null});
    expect(scaleQuantity({'g': 100}, 3, 1), {'g': 33.33});
    // A fractional base is real: 0.5 → 1 doubles.
    expect(scaleQuantity({'g': 100}, 0.5, 1), {'g': 200});
    // A broken base counts as 1 instead of dividing by zero.
    expect(scaleQuantity({'g': 100}, 0, 2), {'g': 200});
  });

  test('the stepper ladder goes up and down symmetrically', () {
    var v = 0.25;
    final up = <double>[v];
    while (v < 4) {
      v = nextServings(v);
      up.add(v);
    }
    expect(up, [0.25, 0.5, 0.75, 1, 1.5, 2, 3, 4]);
    final down = <double?>[];
    double? w = 4;
    while (w != null) {
      down.add(w);
      w = prevServings(w);
    }
    expect(down, up.reversed.toList());
    expect(nextServings(2.5), 3);
    expect(prevServings(2.5), 2);
  });

  test('counts are stored as int when whole and shown without .0', () {
    expect(servingsForStore(4), isA<int>());
    expect(servingsForStore(1.5), 1.5);
    expect(formatServings(2), '2');
    expect(formatServings(0.25), '0.25');
  });
}
