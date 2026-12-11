import 'package:shared_preferences/shared_preferences.dart';

/// Someone who switches groups through the More page again and again is told,
/// once, that holding the More tab switches faster (see GroupQuickSwitch).
/// Never shown to someone who already found the quick switch.
class GroupSwitchEducation {
  GroupSwitchEducation._();

  static const _timesKey = 'group_switch_times';
  static const _doneKey = 'group_switch_edu_done';

  /// This many switches through the More page within [_window] show the tip.
  static const _threshold = 6;
  static const _window = Duration(days: 30);

  /// Records a switch made through the More page and returns whether to explain
  /// the quick switch now. Returns true at most once.
  static Future<bool> recordSwitchAndShouldExplain() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_doneKey) ?? false) return false;

    final now = DateTime.now().millisecondsSinceEpoch;
    final windowStart = now - _window.inMilliseconds;
    final recent = (prefs.getStringList(_timesKey) ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .where((t) => t >= windowStart)
        .toList()
      ..add(now);
    if (recent.length < _threshold) {
      await prefs.setStringList(_timesKey, recent.map((t) => t.toString()).toList());
      return false;
    }
    await markDone();
    return true;
  }

  /// The tip was shown, or the quick switch was used: never show it again.
  static Future<void> markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_doneKey, true);
    await prefs.remove(_timesKey);
  }
}
