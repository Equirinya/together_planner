import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/language.dart';

/// One kind of push notification the user can switch on or off.
///
/// [key] is the key inside `users/{uid}.notificationPrefs`, and [defaultOn] is
/// what it is before the user touches the switch. Both must match `DEFAULT_ON`
/// in firebase/functions/src/lib/push.ts, which decides who gets a push.
class NotificationCategory {
  NotificationCategory(this.key, {required this.defaultOn})
      : enabled = ValueNotifier<bool>(defaultOn);

  final String key;
  final bool defaultOn;
  final ValueNotifier<bool> enabled;

  /// Local cache key (SharedPreferences).
  String get _cacheKey => 'notif_${key}_enabled';
}

/// Per-category push notification switches.
///
/// The **source of truth is the Firestore user profile** (`users/{uid}`, field
/// [kFirestoreField]) so Cloud Functions can honour these when deciding whether
/// to send a push. SharedPreferences is kept purely as a local cache so the
/// first frame already shows the right switch positions before the profile has
/// been read, and so toggling still works offline (Firestore's own offline
/// queue replays the write when connectivity returns).
///
/// Named `NotificationFeatureSettings` rather than `NotificationSettings` to
/// avoid clashing with `firebase_messaging`'s own `NotificationSettings` type,
/// which is imported alongside this file in several places.
class NotificationFeatureSettings {
  NotificationFeatureSettings._();

  /// Field on `users/{uid}` holding the switches. A missing key means the
  /// category's default.
  static const kFirestoreField = 'notificationPrefs';

  /// A meal vote started, finished, or its plan was confirmed.
  static final swipeToPlan = NotificationCategory('swipeToPlan', defaultOn: true);

  /// An expense or payment the user is part of was added.
  static final money = NotificationCategory('money', defaultOn: true);

  /// Someone added to or checked off the shopping list. Sent as one summary
  /// once they're done, not per item.
  static final shopping = NotificationCategory('shopping', defaultOn: false);

  /// Someone added recipes to the cooking plan, also sent as one summary.
  static final cookingPlan = NotificationCategory('cookingPlan', defaultOn: false);

  static final List<NotificationCategory> all = [shopping, cookingPlan, swipeToPlan, money];

  /// Loads the locally cached values and publishes them. Call before runApp so
  /// the first frame already reflects the stored choice; [syncFromUserDoc] then
  /// reconciles against the profile once it's read.
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final c in all) {
      c.enabled.value = prefs.getBool(c._cacheKey) ?? c.defaultOn;
    }
  }

  /// Adopts the values stored on the user profile (the source of truth), called
  /// whenever the user document is read. Keys that aren't there yet keep their
  /// default and are not written back, so the backend applies the same default.
  static Future<void> syncFromUserDoc(Map<String, dynamic>? data) async {
    final raw = data?[kFirestoreField];
    final map = raw is Map ? raw : const {};
    for (final c in all) {
      c.enabled.value = map[c.key] as bool? ?? c.defaultOn;
    }
    await _cacheLocally();
  }

  static Future<void> setEnabled(NotificationCategory category, bool value) async {
    category.enabled.value = value;
    await _cacheLocally();
    // Only this key is written, so switches the user never touched stay
    // missing and follow the default.
    final uid = auth.currentUser?.uid;
    if (uid == null) return;
    await firestore
        .collection('users')
        .doc(uid)
        .update({'$kFirestoreField.${category.key}': value}).catchError((_) {});
  }

  static Future<void> _cacheLocally() async {
    final prefs = await SharedPreferences.getInstance();
    for (final c in all) {
      await prefs.setBool(c._cacheKey, c.enabled.value);
    }
  }

  /// The on/off tiles, shown both in App Settings and on the notification
  /// info page.
  ///
  /// Pass `enabled: false` when the OS has notifications blocked for the app.
  /// The switches then render greyed out and ignore taps: their stored values
  /// are untouched (so the user's choices survive re-enabling notifications),
  /// but nothing can be delivered while the OS is blocking, and a live-looking
  /// switch there just implies otherwise.
  static List<Widget> buildTiles({bool enabled = true}) {
    // Same order as the tabs: shopping list, recipes, money.
    return [
      _NotificationToggleTile(
        icon: Icons.shopping_bag_outlined,
        title: l10n.notifShoppingTitle,
        subtitle: l10n.notifShoppingHint,
        category: shopping,
        enabled: enabled,
      ),
      _NotificationToggleTile(
        icon: Icons.calendar_month_outlined,
        title: l10n.notifCookingPlanTitle,
        subtitle: l10n.notifCookingPlanHint,
        category: cookingPlan,
        enabled: enabled,
      ),
      _NotificationToggleTile(
        icon: Icons.swipe_outlined,
        title: l10n.swipeToPlan,
        subtitle: l10n.notifSwipeHint,
        category: swipeToPlan,
        enabled: enabled,
      ),
      _NotificationToggleTile(
        icon: Icons.account_balance_wallet_outlined,
        title: l10n.notifMoneyTitle,
        subtitle: l10n.notifMoneyHint,
        category: money,
        enabled: enabled,
      ),
    ];
  }
}

/// A single notification-category switch, driven by one of the
/// [NotificationFeatureSettings] notifiers.
class _NotificationToggleTile extends StatelessWidget {
  const _NotificationToggleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.category,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final NotificationCategory category;

  /// False greys the tile out — see [NotificationFeatureSettings.buildTiles].
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: category.enabled,
      builder: (context, value, _) => SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        // A null callback is what makes SwitchListTile paint itself disabled.
        onChanged: enabled ? (v) => NotificationFeatureSettings.setEnabled(category, v) : null,
      ),
    );
  }
}
