import 'dart:async';

import 'package:intl/date_symbol_data_local.dart';

/// Runs before every test file. main() in the app loads the date symbols for
/// all languages (month and weekday names); tests need the same.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await initializeDateFormatting();
  await testMain();
}
