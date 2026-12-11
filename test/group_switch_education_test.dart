import 'package:couple_planner/features/groups/group_switch_education.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the sixth switch within a month explains the quick switch, once', () async {
    SharedPreferences.setMockInitialValues({});
    final answers = [for (var i = 0; i < 8; i++) await GroupSwitchEducation.recordSwitchAndShouldExplain()];
    expect(answers, [false, false, false, false, false, true, false, false]);
  });

  test('switches older than a month do not count', () async {
    final old = DateTime.now().subtract(const Duration(days: 40)).millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'group_switch_times': [for (var i = 0; i < 5; i++) '${old + i}'],
    });
    expect(await GroupSwitchEducation.recordSwitchAndShouldExplain(), isFalse);
  });

  test('never shown once the quick switch was used', () async {
    SharedPreferences.setMockInitialValues({});
    await GroupSwitchEducation.markDone();
    for (var i = 0; i < 6; i++) {
      expect(await GroupSwitchEducation.recordSwitchAndShouldExplain(), isFalse);
    }
  });
}
