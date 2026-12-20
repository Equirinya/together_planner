import 'package:intl/intl.dart';
import 'package:couple_planner/core/language.dart';

/// "Today", "Tomorrow", "Yesterday", a weekday within the next week, else a
/// short date ("5/3" in English, "5.3." in German).
String getRelativeDateString(DateTime date, {DateTime? now}) {
  now ??= DateTime.now();
  // Whole calendar days between the two dates, ignoring the time of day.
  // Counting from the current time instead made tomorrow read "Today" after
  // 23:00. UTC dates keep a daylight saving change from making a day 23 or 25
  // hours long.
  final days = DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;

  if (days == 0) return l10n.dateToday;
  if (days == 1) return l10n.dateTomorrow;
  if (days == -1) return l10n.dateYesterday;
  if (days >= 2 && days <= 6) return DateFormat('EEEE', l10n.localeName).format(date);
  return l10n.localeName == 'de' ? '${date.day}.${date.month}.' : '${date.day}/${date.month}';
}
