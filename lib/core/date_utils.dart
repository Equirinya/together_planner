import 'package:intl/intl.dart';
import 'package:couple_planner/core/language.dart';

/// "Today", "Tomorrow", "Yesterday", a weekday within the next week, else a
/// short date ("5/3" in English, "5.3." in German).
String getRelativeDateString(DateTime date) {
  final now = DateTime.now();
  final difference = date.difference(now);

  if (difference.inDays > 6 || difference.inDays < -1) {
    return l10n.localeName == 'de' ? '${date.day}.${date.month}.' : '${date.day}/${date.month}';
  } else if (difference.inHours > 0 && difference.inHours <= 24) {
    return l10n.dateTomorrow;
  } else if (difference.inHours > -24 && difference.inHours <= 0) {
    return l10n.dateToday;
  } else if (difference.inHours > -48 && difference.inHours <= 24) {
    return l10n.dateYesterday;
  } else {
    return DateFormat('EEEE', l10n.localeName).format(date);
  }
}
