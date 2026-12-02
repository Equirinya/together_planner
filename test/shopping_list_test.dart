import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/shopping_list/manual_contributions.dart';

void main() {
  group('manualQuantitiesSeed', () {
    test('records who added the item and how much', () {
      expect(manualQuantitiesSeed('g', 200, uid: 'a'), {
        'a': {'g': 200.0},
      });
    });

    test('an item without an amount is still theirs', () {
      expect(manualQuantitiesSeed(null, null, uid: 'a'), {'a': <String, double>{}});
      expect(manualQuantitiesSeed('g', 0, uid: 'a'), {'a': <String, double>{}});
    });
  });

  group('manualDelta', () {
    test('increments only that user and unit', () {
      expect(manualDelta('g', 50, uid: 'a'), {
        'manualQuantities.a.g': FieldValue.increment(50.0),
      });
    });

    test('is empty when there is nothing to record', () {
      expect(manualDelta('g', 0, uid: 'a'), isEmpty);
      expect(manualDelta(null, 5, uid: 'a'), isEmpty);
    });

    test('a unit switch takes from the old unit and adds to the new one', () {
      expect(
        manualUnitSwitch(fromUnitId: 'g', fromQty: 500, toUnitId: 'kg', toQty: 0.5, uid: 'a'),
        {
          'manualQuantities.a.g': FieldValue.increment(-500.0),
          'manualQuantities.a.kg': FieldValue.increment(0.5),
        },
      );
    });
  });

  group('readManualQuantities', () {
    test('drops amounts that fell to zero but keeps the user', () {
      expect(
        readManualQuantities({
          'a': {'g': 200, 'pcs': 0},
          'b': {'l': -1},
        }),
        {
          'a': {'g': 200},
          'b': <String, num>{},
        },
      );
    });

    test('ignores anything malformed', () {
      expect(readManualQuantities(null), isEmpty);
      expect(readManualQuantities('nope'), isEmpty);
      expect(readManualQuantities({'a': 3, 'b': {'g': 'x'}}), {'b': <String, num>{}});
    });
  });
}
