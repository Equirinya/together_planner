// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get moneyCategoryGroceries => 'Groceries';

  @override
  String get moneyCategoryEatingOut => 'Eating out';

  @override
  String get moneyCategoryHome => 'Home';

  @override
  String get moneyCategoryBills => 'Bills';

  @override
  String get moneyCategoryTransport => 'Transport';

  @override
  String get moneyCategoryTravel => 'Travel';

  @override
  String get moneyCategoryFun => 'Fun';

  @override
  String get moneyCategoryHealth => 'Health';

  @override
  String get moneyCategoryGifts => 'Gifts';

  @override
  String get moneyCategoryOther => 'Other';

  @override
  String get splitModeEqual => 'Equally';

  @override
  String get splitModeShares => 'Shares';

  @override
  String get splitModePercent => 'Percentage';

  @override
  String get splitModeExact => 'Amounts';

  @override
  String get splitModeAdjustment => 'Plus / minus';

  @override
  String get splitModeSettlement => 'Payment';

  @override
  String get splitModeEqualHint => 'Everyone pays the same';

  @override
  String get splitModeSharesHint => 'Weighted, e.g. 2 : 1';

  @override
  String get splitModePercentHint => 'Must add up to 100%';

  @override
  String get splitModeExactHint => 'Type each share';

  @override
  String get splitModeAdjustmentHint => 'Extras on top of an even split';

  @override
  String get splitModeSettlementHint => 'A payment between two people';

  @override
  String get splitErrorNoAmount => 'Enter an amount first.';

  @override
  String get splitErrorTooLarge => 'That amount is too large.';

  @override
  String get splitErrorNobody => 'Pick who this is split between.';

  @override
  String get splitErrorPickOne => 'Pick at least one person.';

  @override
  String get splitErrorNegativeShares => 'Shares cannot be negative.';

  @override
  String get splitErrorTooManyShares => 'That is too many shares.';

  @override
  String get splitErrorNoShares => 'Give at least one person a share.';

  @override
  String get splitErrorNegativePercent => 'Percentages cannot be negative.';

  @override
  String splitErrorPercentOver(String percent) {
    return '$percent% too much';
  }

  @override
  String splitErrorPercentUnder(String percent) {
    return '$percent% still to assign';
  }

  @override
  String get splitErrorNegativeAmounts => 'Amounts cannot be negative.';

  @override
  String get splitErrorSumMismatch => 'The shares do not add up to the total.';

  @override
  String get splitErrorExtrasTooLarge =>
      'The extras add up to more than the total.';

  @override
  String get splitErrorNegativeResult =>
      'That leaves someone with a negative share.';

  @override
  String get moneyYou => 'You';

  @override
  String get moneySomeone => 'Someone';

  @override
  String get dateToday => 'Today';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String get commonLoading => 'Loading…';

  @override
  String moneyClaimLinked(String name) {
    return 'Linked you to $name.';
  }

  @override
  String get moneyClaimFailed => 'Could not link you to that person.';

  @override
  String get moneyAddExpenseButton => 'Expense';

  @override
  String get moneyClaimQuestion => 'Are you one of these people?';

  @override
  String get moneyClaimExplanation =>
      'Someone added them before you joined. Picking yourself moves their expenses onto your account.';

  @override
  String moneyClaimIAm(String name) {
    return 'I\'m $name';
  }

  @override
  String get moneyClaimNone => 'None of these';

  @override
  String moneyInvalidEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries do not add up',
      one: '1 entry does not add up',
    );
    return '$_temp0';
  }

  @override
  String get moneyInvalidEntriesHint =>
      'They are left out of the balances. Tap to fix.';

  @override
  String get moneyEveryoneSettled => 'Everyone is settled up';

  @override
  String get moneyYouSettled => 'You\'re settled up';

  @override
  String moneyYouAreOwed(String amount) {
    return 'You are owed $amount';
  }

  @override
  String moneyYouOwe(String amount) {
    return 'You owe $amount';
  }

  @override
  String get moneyBalancesAndPayments => 'Balances and payments';

  @override
  String get moneySettleUp => 'Settle up';

  @override
  String get moneyPeople => 'People';

  @override
  String get moneyEmpty =>
      'No expenses yet. Add the first one and it will be split between the people you pick.';

  @override
  String moneyAllSettledOn(String date) {
    return 'All settled up · $date';
  }

  @override
  String get moneyShowEarlier => 'Show earlier expenses';

  @override
  String moneyPaymentTitle(String from, String to) {
    return '$from paid $to';
  }

  @override
  String get moneyExpense => 'Expense';

  @override
  String moneyPeoplePaid(int count, String amount) {
    return '$count people paid $amount';
  }

  @override
  String moneyYouPaidAmount(String amount) {
    return 'You paid $amount';
  }

  @override
  String moneyPersonPaidAmount(String name, String amount) {
    return '$name paid $amount';
  }

  @override
  String get moneyNotInvolved => 'not involved';

  @override
  String get moneyLabelYouPaid => 'you paid';

  @override
  String get moneyLabelYouReceived => 'you received';

  @override
  String get moneyLabelYouLent => 'you lent';

  @override
  String get moneyLabelYouOwe => 'you owe';

  @override
  String get moneyLabelYourShare => 'your share';

  @override
  String moneyPersonSettled(String name) {
    return '$name is settled up';
  }

  @override
  String moneyPersonIsOwed(String name, String amount) {
    return '$name is owed $amount';
  }

  @override
  String moneyPersonOwes(String name, String amount) {
    return '$name owes $amount';
  }

  @override
  String get moneyPersonEmpty => 'Nothing recorded for this person yet.';

  @override
  String get moneyPayment => 'Payment';

  @override
  String moneyDateAndTotal(String date, String amount) {
    return '$date · total $amount';
  }

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystemDefault => 'System default';

  @override
  String languageFollowsDevice(String language) {
    return 'Follows your device ($language)';
  }

  @override
  String languageDeviceUnavailable(String language) {
    return 'Your device language ($language) is not available yet, so the app uses English';
  }

  @override
  String get commonCancel => 'Cancel';

  @override
  String get moneyRecord => 'Record';

  @override
  String get moneyRecordPaymentQuestion => 'Record this payment?';

  @override
  String moneyRecordPaymentBody(String from, String to, String amount) {
    return '$from pays $to $amount.\n\nThis only records the payment. The app does not move any money.';
  }

  @override
  String get moneyRecordPaymentFailed => 'Could not record the payment.';

  @override
  String get moneyEveryoneSettledSentence => 'Everyone is settled up.';

  @override
  String get moneyHeaderPayments => 'PAYMENTS';

  @override
  String get moneyHeaderBalances => 'BALANCES';

  @override
  String get moneyHeaderSpending => 'SPENDING';

  @override
  String get moneyOnlyMyPayments => 'Only payments involving me';

  @override
  String get moneyNoPaymentsForYou =>
      'None of the remaining payments involve you.';

  @override
  String get moneyRecordAPayment => 'Record a payment';

  @override
  String get moneyRecordAPaymentHint => 'For a payment that already happened';

  @override
  String get moneyChoosePeriod => 'Choose period';

  @override
  String get moneyLoadEarlierFailed => 'Could not load the earlier expenses.';

  @override
  String moneySinceSettleUp(String date) {
    return 'Since the settle-up on $date';
  }

  @override
  String moneySince(String date) {
    return 'Since $date';
  }

  @override
  String get moneyAllTime => 'All time';

  @override
  String get moneyFigureYouPaid => 'You paid';

  @override
  String get moneyFigureYourShare => 'Your share';

  @override
  String get moneyFigureGroupSpent => 'Group spent';

  @override
  String get moneyNoLongerInGroup => 'no longer in the group';

  @override
  String moneyYouPay(String name) {
    return 'You pay $name';
  }

  @override
  String moneyPaysYou(String name) {
    return '$name pays you';
  }

  @override
  String moneyPays(String from, String to) {
    return '$from pays $to';
  }

  @override
  String get moneyMarkAsPaid => 'Mark as paid';

  @override
  String get moneyWhatDoesThisCover => 'What does this cover?';

  @override
  String moneyAndMore(int count) {
    return 'and $count more';
  }

  @override
  String moneySettledByOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Settled by this and $count other payments.',
      one: 'Settled by this and 1 other payment.',
    );
    return '$_temp0';
  }

  @override
  String moneyYouOweName(String name) {
    return 'You owe $name';
  }

  @override
  String moneyNameOwesYou(String name) {
    return '$name owes you';
  }

  @override
  String moneyNameOwesName(String debtor, String creditor) {
    return '$debtor owes $creditor';
  }

  @override
  String get moneyFrom => 'From';

  @override
  String get moneyTo => 'To';

  @override
  String get moneyAmount => 'Amount';

  @override
  String get moneyNoteOptional => 'Note (optional)';

  @override
  String get commonSave => 'Save';

  @override
  String get moneyAddPersonFailed => 'Could not add that person.';

  @override
  String moneyLinkPersonTo(String name) {
    return 'Link $name to';
  }

  @override
  String get moneyLinkNobody => 'Nobody (unlink)';

  @override
  String get moneyLinkFailed => 'Could not change that link.';

  @override
  String get moneyAddPerson => 'Add person';

  @override
  String get moneyMembers => 'Members';

  @override
  String get moneyNotInGroupYet => 'Not in the group yet';

  @override
  String get moneyNotInGroupYetHint =>
      'Add someone here to split with them before they have an account. When they join they can pick themselves, and their history moves over.';

  @override
  String get moneyNobodyYet => 'Nobody yet.';

  @override
  String get moneyNoteYou => 'you';

  @override
  String get moneyNoteHidden => 'hidden from splitting';

  @override
  String moneyNoteAlsoAddedAs(String names) {
    return 'also added as $names';
  }

  @override
  String get moneyChangeFailed => 'Could not change that.';

  @override
  String get moneyUnlinkFailed => 'Could not unlink that person.';

  @override
  String get moneyShowInSplitting => 'Show in splitting';

  @override
  String get moneyHideFromSplitting => 'Hide from splitting';

  @override
  String moneyUnlinkName(String name) {
    return 'Unlink $name';
  }

  @override
  String get moneyLinkedToFormer => 'linked to someone who left the group';

  @override
  String get moneyArchived => 'archived';

  @override
  String get moneyNotLinked => 'not linked to an account';

  @override
  String get moneyRenameFailed => 'Could not rename.';

  @override
  String get moneyArchiveFailed => 'Could not archive.';

  @override
  String get moneyRename => 'Rename';

  @override
  String get moneyUnarchive => 'Unarchive';

  @override
  String get moneyArchive => 'Archive';

  @override
  String get moneyThatsMe => 'That\'s me';

  @override
  String get moneyLinkToMember => 'Link to a member…';

  @override
  String get moneyAddAPerson => 'Add a person';

  @override
  String get moneyName => 'Name';

  @override
  String get commonDelete => 'Delete';

  @override
  String get moneyDeletePaymentQuestion => 'Delete this payment?';

  @override
  String get moneyDeleteExpenseQuestion => 'Delete this expense?';

  @override
  String get moneyDeleteBody => 'Balances will be recalculated without it.';

  @override
  String get moneyDeleteFailed => 'Could not delete it.';

  @override
  String get moneyHeaderPaidBy => 'PAID BY';

  @override
  String get moneyHeaderReceivedBy => 'RECEIVED BY';

  @override
  String get moneyHeaderSplitBetween => 'SPLIT BETWEEN';

  @override
  String moneySplitModeLine(String mode) {
    return 'Split $mode';
  }

  @override
  String get moneyHeaderNote => 'NOTE';

  @override
  String get moneyHeaderPhoto => 'PHOTO';

  @override
  String get moneyHeaderEditHistory => 'EDIT HISTORY';

  @override
  String get moneyEntryInvalid =>
      'This entry does not add up, so it is left out of the balances.';

  @override
  String moneyAddedBy(String name) {
    return 'Added by $name';
  }

  @override
  String moneyAddedAndEditedBy(String creator, String editor) {
    return 'Added by $creator, last edited by $editor';
  }

  @override
  String get moneyFieldName => 'Name';

  @override
  String get moneyFieldDate => 'Date';

  @override
  String get moneyFieldCategory => 'Category';

  @override
  String get moneyFieldNote => 'Note';

  @override
  String get moneyFieldPhoto => 'Photo';

  @override
  String get moneyFieldPaidBy => 'Paid by';

  @override
  String get moneyFieldSplit => 'Split';

  @override
  String get moneyPhotoAdded => 'Added';

  @override
  String get moneyPhotoRemoved => 'Removed';

  @override
  String get moneyPhotoReplaced => 'Replaced';

  @override
  String get moneyEditExpense => 'Edit expense';

  @override
  String get moneyYouPaidThis => 'You paid this';

  @override
  String get moneyYouReceivedThis => 'You received this';

  @override
  String moneyYouGetBack(String amount) {
    return 'You get back $amount';
  }

  @override
  String get moneyYouPaidYourShare => 'You paid exactly your share';

  @override
  String moneyShareCount(num count, String shares) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$shares shares',
      one: '$shares share',
    );
    return '$_temp0';
  }

  @override
  String get moneyEvenShare => 'even share';

  @override
  String moneyOnTop(String amount) {
    return '+$amount on top';
  }

  @override
  String moneyOff(String amount) {
    return '-$amount off';
  }

  @override
  String get moneyErrorNoName => 'Give the expense a name.';

  @override
  String get moneyErrorNoAmount => 'Enter an amount.';

  @override
  String moneyErrorPayersOver(String paid, String total) {
    return 'The payers add up to $paid, more than the $total total.';
  }

  @override
  String moneyErrorPayersUnder(String paid, String total) {
    return 'The payers add up to $paid of $total.';
  }

  @override
  String moneyErrorAssignedOver(String amount) {
    return '$amount too much assigned.';
  }

  @override
  String moneyErrorAssignedUnder(String amount) {
    return '$amount left to assign.';
  }

  @override
  String get commonTakePhoto => 'Take a photo';

  @override
  String get commonChooseFromGallery => 'Choose from gallery';

  @override
  String moneySaveFailed(String error) {
    return 'Could not save the expense. $error';
  }

  @override
  String get moneyNewExpense => 'New expense';

  @override
  String get moneyHeaderSplit => 'SPLIT';

  @override
  String get moneyHeaderDetails => 'DETAILS';

  @override
  String get moneyWhatWasIt => 'What was it?';

  @override
  String get commonSaveChanges => 'Save changes';

  @override
  String get moneyAddExpense => 'Add expense';

  @override
  String get moneyNoCategory => 'No category';

  @override
  String get moneyPayersAddUp => 'Payers add up.';

  @override
  String moneyAmountOfTotal(String amount, String total) {
    return '$amount of $total';
  }

  @override
  String get moneySeveralPaid => 'Several people paid';

  @override
  String moneyPaysShare(String amount) {
    return 'pays $amount';
  }

  @override
  String get moneyAttachPhoto => 'Attach a photo or receipt';

  @override
  String get commonReplace => 'Replace';

  @override
  String get commonRemove => 'Remove';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsPreferences => 'Preferences';

  @override
  String settingsLanguageSystem(String language) {
    return 'System default ($language)';
  }

  @override
  String get swipeToPlan => 'Swipe to Plan';

  @override
  String get settingsSwipeToPlanHint =>
      'Offer group recipe votes on the recipe page. A vote you\'re already part of stays visible either way.';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsAiFeatures => 'AI features';

  @override
  String get settingsMealPlanner => 'Smart meal planner';

  @override
  String get settingsMealPlannerHint =>
      'Show the AI meal-planning entry points on the recipe page';

  @override
  String get settingsAiSearch => 'AI suggestions in search';

  @override
  String get settingsAiSearchHint =>
      'Show AI-generated recipe ideas while searching';

  @override
  String get settingsAiGeneration => 'AI generation';

  @override
  String get settingsAiGenerationHint =>
      'Show buttons that generate or enhance content with AI';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsContact => 'Contact';

  @override
  String get settingsContactHint => 'Feedback, bug reports or feature requests';

  @override
  String get settingsWebsite => 'Website';

  @override
  String get settingsPrivacy => 'Privacy Policy';

  @override
  String get settingsTerms => 'Terms & Conditions';

  @override
  String get settingsAboutHint => 'App information and licenses';

  @override
  String get notificationsTurnOn => 'Turn on notifications';

  @override
  String get notificationsTurnOnHint =>
      'Get notified when someone you plan with makes a change';

  @override
  String get notificationsBlocked => 'Notifications are blocked';

  @override
  String get notificationsBlockedIos =>
      'Your device is blocking notifications for this app. Open Settings, tap Notifications and allow them.';

  @override
  String get notificationsBlockedAndroid =>
      'Your device is blocking notifications for this app. Turn them on in the system settings.';

  @override
  String get notificationsOpenSettings => 'Open settings';

  @override
  String get settingsRecipeSuggestions => 'Recipe suggestions';

  @override
  String get settingsRecipeSuggestionsHint =>
      'Show \"Suggested for you\" on the recipe page';

  @override
  String get settingsSuggestionsOnTop => 'Show suggestions at the top';

  @override
  String get settingsSuggestionsOnTopHint =>
      'Above your recipes instead of below them';

  @override
  String get settingsResetSuggestions => 'Reset dismissed recipe suggestions';

  @override
  String get settingsResetSuggestionsDone => 'Dismissed suggestions reset';

  @override
  String get notifShoppingTitle => 'Shopping list';

  @override
  String get notifShoppingHint =>
      'A summary after someone adds items or goes shopping';

  @override
  String get notifCookingPlanTitle => 'Cooking plan';

  @override
  String get notifCookingPlanHint => 'A summary after someone plans meals';

  @override
  String get notifSwipeHint =>
      'When a meal vote starts, ends or its plan is confirmed';

  @override
  String get notifMoneyTitle => 'Money';

  @override
  String get notifMoneyHint =>
      'When an expense or payment you are part of is added';

  @override
  String get notifInfoHeadline => 'Know what changes in your group';

  @override
  String get notifInfoBody =>
      'Get a notification when someone adds an expense you are part of or starts a meal vote. Choose below what you want to hear about. You can change this any time in Settings.';

  @override
  String get notifInfoDeniedIos =>
      'Notifications are turned off for this app. Open Settings, tap Notifications and allow them, then come back here.';

  @override
  String get notifInfoDeniedAndroid =>
      'Notifications are turned off for this app. Turn them on in your device settings, then come back here.';

  @override
  String get dietVegetarian => 'Vegetarian';

  @override
  String get dietVegan => 'Vegan';

  @override
  String get dietPescatarian => 'Pescatarian';

  @override
  String get dietGlutenFree => 'Gluten-free';

  @override
  String get dietLactoseFree => 'Lactose-free';

  @override
  String get dietNutFree => 'Nut-free';

  @override
  String get dietHalal => 'Halal';

  @override
  String get dietKosher => 'Kosher';

  @override
  String get dietJain => 'Jain';

  @override
  String get dietLowCarb => 'Low-carb';

  @override
  String get dietCustomInfo =>
      'Custom entries aren\'t considered for suggestions, but are used when generating recipes.';

  @override
  String get dietCustomHint => 'e.g. \"no shellfish\", \"avoids cilantro\"…';

  @override
  String get commonAdd => 'Add';

  @override
  String get dietTitle => 'Dietary preferences';

  @override
  String get profileNameUpdated => 'Name updated';

  @override
  String get profileNameFailed => 'Could not update your name.';

  @override
  String get profileAccountSecured =>
      'Account secured. You can now sign in anywhere.';

  @override
  String get profileUnlockAi => 'Unlock AI features';

  @override
  String get profileUnlockAiBody =>
      'AI features are available on full accounts. Add an email and password to unlock them. Your groups and recipes stay exactly as they are.';

  @override
  String get commonNotNow => 'Not now';

  @override
  String get profileAddEmailPassword => 'Add email & password';

  @override
  String get profileLogOutQuestion => 'Log out?';

  @override
  String get profileLogOut => 'Log out';

  @override
  String get profileDeleteQuestion => 'Delete account?';

  @override
  String get profileDeleteBody =>
      'This happens immediately and cannot be undone. The following will be permanently deleted:';

  @override
  String get profileDeleteData => 'All data of your account';

  @override
  String get profileDeleteGroups => 'All groups where you are the last member';

  @override
  String get profileDeleteRecipes =>
      'Recipes you created in groups with other members';

  @override
  String get profileKeepAccount => 'Keep my account';

  @override
  String get profileDeleteForever => 'Delete forever';

  @override
  String get profileDeleteFailed => 'Could not delete your account.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileNameHeader => 'The name other members of your groups see';

  @override
  String get profileNameTooShort => 'At least 3 characters';

  @override
  String get profileAiPlan => 'AI plan';

  @override
  String get profileAiNeedsAccount => 'Add an email & password to use AI';

  @override
  String get profileAccount => 'Account';

  @override
  String get profileGuestAccount => 'You\'re using a guest account';

  @override
  String get profileGuestAccountBody =>
      'Add an email and password so you can sign in on other devices and never lose your groups and recipes.';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileSignedIn => 'Signed in';

  @override
  String get profileDeleteAccount => 'Delete account';

  @override
  String get authRestartApp => 'Please restart the app and try again.';

  @override
  String get authEmailInUse => 'An account with this email already exists.';

  @override
  String get authWeakPassword => 'That password is too weak.';

  @override
  String get authInvalidEmail => 'Please enter a valid email address.';

  @override
  String get authOffline => 'You\'re not connected to the internet.';

  @override
  String get profileAddEmailFailed =>
      'Could not add your email. Please try again.';

  @override
  String get authUnknownError => 'An unknown error occurred.';

  @override
  String get profileUpgradeSubtitle =>
      'Keep your same account and data:\nJust add a way to sign back in.';

  @override
  String aiUsageLoadFailed(String error) {
    return 'Could not load usage data: $error';
  }

  @override
  String get aiUsageTitle => 'AI usage';

  @override
  String get aiUsageByModel => 'By model';

  @override
  String get aiUsageByFunction => 'By function';

  @override
  String get aiUsageByOperation => 'By operation';

  @override
  String get aiUsageByUser => 'By user';

  @override
  String get aiUsageEstimatedCost => 'Estimated cost';

  @override
  String aiUsageStats(
    num calls,
    String tokensIn,
    String tokensOut,
    num images,
  ) {
    return '$calls calls · $tokensIn in · $tokensOut out · $images images';
  }

  @override
  String get aiUsageUnknownUser => 'Unknown';

  @override
  String inviteShareRecipes(String link) {
    return 'View my recipes on Together Planner: $link';
  }

  @override
  String inviteShareGroup(String link) {
    return 'Join my group on Together Planner: $link';
  }

  @override
  String get inviteShareSubject => 'Together Planner invite';

  @override
  String get inviteCreateFailed => 'Could not create the invite link.';

  @override
  String get inviteAs => 'Invite as';

  @override
  String get groupMembers => 'Members';

  @override
  String get inviteMembersHint => 'Full access to all group features';

  @override
  String get groupRecipeViewers => 'Recipe viewers';

  @override
  String get inviteRecipeViewersHint => 'Can view and copy recipes only';

  @override
  String get groupKeepOneFeature => 'Keep at least one feature enabled.';

  @override
  String get groupCurrency => 'Group currency';

  @override
  String get groupChangeCurrencyQuestion => 'Change the currency?';

  @override
  String groupChangeCurrencyBody(String currency) {
    return 'Existing amounts are not converted. They will simply be shown in $currency from now on.';
  }

  @override
  String get groupChange => 'Change';

  @override
  String get groupCurrencyFailed => 'Could not change the currency.';

  @override
  String get groupName => 'Group name';

  @override
  String get groupOnlyAdmin =>
      'You are the only admin. Make someone else an admin before leaving.';

  @override
  String get groupLeaveQuestion => 'Leave group?';

  @override
  String get groupLeaveBody => 'You can rejoin later with an invite link.';

  @override
  String get groupDeleteQuestion => 'Delete group?';

  @override
  String get groupDeleteBody =>
      'This permanently deletes the group and all its data for everyone.';

  @override
  String get groupDeleteFailed => 'Could not delete the group.';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get groupSettings => 'Group settings';

  @override
  String get groupLeave => 'Leave group';

  @override
  String get groupDelete => 'Delete group';

  @override
  String get groupComingSoon => 'coming soon';

  @override
  String get groupSetDefaultPage => 'Set as default page';

  @override
  String get groupFeatures => 'Features';

  @override
  String get groupOnlyAdminsFeatures =>
      'Only admins can change features in this group.';

  @override
  String get groupCurrencyTitle => 'Currency';

  @override
  String get groupOnlyAdminsCurrency => 'Only admins can change the currency.';

  @override
  String get groupPermissions => 'Permissions';

  @override
  String get groupMembersCanEditFeatures => 'Members can change features';

  @override
  String get groupMembersCanInvite => 'Members can create invite links';

  @override
  String get groupMembersCanDeleteRecipes => 'Members can delete recipes';

  @override
  String get groupMembersCanEditExpenses =>
      'Members can edit and delete all expenses';

  @override
  String get groupInviteLinks => 'Invite links';

  @override
  String get groupCreateInvite => 'Create invite link';

  @override
  String get groupNoInvites => 'No active invite links.';

  @override
  String groupInviteExpires(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Expires in $days days',
      one: 'Expires in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get groupRevoke => 'Revoke';

  @override
  String groupJoinedViaLink(int count) {
    return 'Joined via this link ($count)';
  }

  @override
  String get groupRemoveAll => 'Remove all';

  @override
  String get groupCanViewRecipes => 'Can view recipes';

  @override
  String get groupMakeFullMember => 'Make full member';

  @override
  String get groupMakeAdmin => 'Make admin';

  @override
  String get groupRemoveFromGroup => 'Remove from group';

  @override
  String get groupRoleAdmin => 'Admin';

  @override
  String get groupRoleMember => 'Member';

  @override
  String get groupsTitle => 'Your groups';

  @override
  String get groupsNew => 'New group';

  @override
  String get groupsEmpty => 'You are not a member of any groups yet.';

  @override
  String get groupFallbackName => 'Group';

  @override
  String get groupsCopyRecipes => 'Copy recipes';

  @override
  String get groupsShareInvite => 'Share invite';

  @override
  String get groupsIngredients => 'Ingredients';

  @override
  String get groupsPublicRecipes => 'Public recipes';

  @override
  String get groupsAppSettings => 'App Settings';

  @override
  String get groupsViewerGroups => 'Groups you can view recipes from';

  @override
  String groupCreateFailed(String error) {
    return 'Could not create the group: $error';
  }

  @override
  String get groupCreateTitle => 'Create a new group';

  @override
  String get groupCreateSubtitle =>
      'With different friends, your family or anyone else.';

  @override
  String get groupCreateFeatures => 'What would you like to use?';

  @override
  String get groupCreateButton => 'Create group';

  @override
  String get joinOpenFailed => 'Something went wrong opening this invite.';

  @override
  String get joinFailed => 'Could not join the group.';

  @override
  String get joinInviteInvalid => 'This invite link is invalid.';

  @override
  String get joinInviteExpired => 'This invite link has expired.';

  @override
  String get joinGroup => 'Join group';

  @override
  String get joinInvitedTo => 'You\'ve been invited to join';

  @override
  String joinMembersCount(int count) {
    return 'Members ($count)';
  }

  @override
  String get joinAdminTag => 'admin';

  @override
  String get joinOpenGroup => 'Open group';

  @override
  String get joinInvitedToRecipes =>
      'You\'ve been invited to view recipes from';

  @override
  String get joinOpenRecipes => 'Open recipes';

  @override
  String get joinViewRecipes => 'View recipes';

  @override
  String get commonTryAgain => 'Try again';

  @override
  String get featureShoppingList => 'Shopping List';

  @override
  String get featureRecipes => 'Recipes';

  @override
  String get featureTodos => 'To-Do\'s';

  @override
  String get featureMoney => 'Money Splitting';

  @override
  String get featureShoppingListBlurb =>
      'Shared lists that stay in sync for everyone.';

  @override
  String get featureRecipesBlurb => 'Collect recipes and plan meals together.';

  @override
  String get featureTodosBlurb => 'Split chores and tasks with your group.';

  @override
  String get featureMoneyBlurb => 'Track and split shared expenses.';

  @override
  String onboardingDefaultGroupName(String name) {
    return '$name\'s Group';
  }

  @override
  String get authEnterPassword => 'Please enter your password.';

  @override
  String get authUserNotFound => 'No account found with this email address.';

  @override
  String get authWrongPassword => 'Wrong email address or password.';

  @override
  String get authInvalidEmailShort => 'Invalid email address.';

  @override
  String get authUserDisabled => 'This account has been disabled.';

  @override
  String get authTooManyRequests =>
      'Too many attempts. Please try again later.';

  @override
  String get authSignInFailed => 'Sign-in failed. Please try again.';

  @override
  String get onboardingInviteCopied => 'Invite link copied';

  @override
  String get onboardingAlmostThere => 'Almost there!';

  @override
  String get onboardingJoinInfo =>
      'To join a group, one of your friends has to invite you. Ask them to send you an invite link, then open it to join their group.';

  @override
  String get commonGotIt => 'Got it';

  @override
  String get authAnonymousDisabled =>
      'Anonymous sign-in is disabled. Please try again later.';

  @override
  String get authStartFailed => 'Could not get you started. Please try again.';

  @override
  String get authSignUpFailed =>
      'Could not complete sign up. Please try again.';

  @override
  String get onboardingCreateGroupFailed =>
      'Could not create your group. Please try again.';

  @override
  String get authLogin => 'Login';

  @override
  String get onboardingChooseName =>
      'Choose the name the others in your group will see:';

  @override
  String get onboardingNameHint => 'The name others will see';

  @override
  String onboardingNiceToMeetYou(String name) {
    return 'Nice to meet you, $name!';
  }

  @override
  String get onboardingDietaryQuestion => 'Any dietary preferences? (optional)';

  @override
  String get onboardingHowToStart => 'How would you like to start?';

  @override
  String get onboardingNewGroupHint =>
      'Start a group and invite your friends or family.';

  @override
  String get onboardingJoinGroupHint =>
      'Someone already invited you? Join their group.';

  @override
  String get onboardingFirstGroup =>
      'You can create more groups later, with friends, family or anyone else. Let\'s start with your first one:';

  @override
  String get onboardingWhichFeatures =>
      'Which features would you like to use with this group?';

  @override
  String onboardingGroupReady(String name) {
    return '\"$name\" is ready!';
  }

  @override
  String get onboardingInviteBody =>
      'Together Planner is better with company. Invite your friends or family by sharing your group link: anyone who opens it can join and start planning with you.';

  @override
  String get onboardingShareInvite => 'Share invite link';

  @override
  String get onboardingInviteLater =>
      'You can create an invite link any time from your group settings.';

  @override
  String get onboardingTermsBefore => 'By continuing you agree to the ';

  @override
  String get onboardingTermsBetween => ' and the ';

  @override
  String get onboardingTermsAfter => '.';

  @override
  String get commonBack => 'Back';

  @override
  String get onboardingStart => 'Let\'s plan together';

  @override
  String get commonDone => 'Done';

  @override
  String get onboardingSkip => 'Skip for now';

  @override
  String get onboardingSaveContinue => 'Save & continue';

  @override
  String get commonContinue => 'Continue';

  @override
  String get onboardingInvitedBanner =>
      'You\'ve been invited to a group: create an account or sign in to join.';

  @override
  String get onboardingCreateToJoin => 'Create an account to join';

  @override
  String get onboardingHaveAccount => 'I already have an account';

  @override
  String shoppingAdded(String name) {
    return 'Added $name';
  }

  @override
  String shoppingAddedAnother(String name) {
    return 'Added another $name';
  }

  @override
  String shoppingAddFailed(String name) {
    return 'Couldn\'t add “$name” to the list';
  }

  @override
  String get groupSwitchTitle => 'Switch groups faster';

  @override
  String get groupSwitchBody =>
      'Hold the More tab, slide your finger to a group and let go to switch to it.';

  @override
  String get navMore => 'More';

  @override
  String get homeNoGroup =>
      'You are not a member of any group yet. Ask someone to send you an invite link to their group or create your own below.';

  @override
  String get homeProfileSettings => 'Profile Settings';

  @override
  String homeComingSoon(String feature) {
    return '$feature coming soon';
  }

  @override
  String get updateStoreFailed => 'Couldn\'t open the store';

  @override
  String get updateRequired => 'Update required';

  @override
  String get updateRequiredBody =>
      'This version of the app is no longer supported. Please update to continue.';

  @override
  String updateVersions(String installed, String required) {
    return 'Installed $installed · required $required';
  }

  @override
  String updateOpenStore(String store) {
    return 'Open $store';
  }

  @override
  String get commonUndo => 'Undo';

  @override
  String get dateTomorrow => 'Tomorrow';

  @override
  String get aiLimitReached =>
      'You\'ve used all your AI generations for this month. Your limit resets at the start of next month.';

  @override
  String get aiNotInPlan => 'That AI feature isn\'t part of your current plan.';

  @override
  String get aiPlanCopyPublic => 'Copy public recipes';

  @override
  String get aiPlanSearch => 'Search suggestions';

  @override
  String get aiPlanGeneration => 'Recipe generation';

  @override
  String aiPlanPerMonth(int count) {
    return '$count/mo';
  }

  @override
  String get aiPlanNewInMealPlans => 'New recipes in meal plans';

  @override
  String get aiPlanImageGeneration => 'Image generation';

  @override
  String get aiPlanImageEnhancement => 'Image enhancement';

  @override
  String get aiPlanPlans => 'Plans';

  @override
  String get aiPlanFootnote =>
      '* If anyone in your group is on Smart or higher, the smart meal planner is unlocked for everyone in that group.';

  @override
  String aiPlanUnlimited(int used) {
    return 'Unlimited generations, $used used this month';
  }

  @override
  String get aiPlanNoGeneration => 'This plan has no AI recipe generation';

  @override
  String aiPlanRemaining(int remaining, int limit) {
    return '$remaining of $limit generations left this month';
  }

  @override
  String get aiPlanYourPlan => 'Your plan';

  @override
  String get aiPlanFeature => 'Feature';

  @override
  String get shoppingEmpty1 => 'Nothing on the list.';

  @override
  String get shoppingEmpty2 => 'The basket is echoing.';

  @override
  String get shoppingEmpty3 => 'Not even a lemon in here.';

  @override
  String get shoppingEmpty4 => 'Suspiciously empty.';

  @override
  String get shoppingEmpty5 => 'A blank slate. Or a blank fridge.';

  @override
  String get shoppingEmpty6 => 'Dinner is a rumour at this point.';

  @override
  String get shoppingEmptyHint => 'Add something down there';

  @override
  String get shoppingItem => 'Item';

  @override
  String shoppingItemRemoved(String name) {
    return '$name removed';
  }

  @override
  String shoppingItemsRemoved(int count) {
    return '$count items removed';
  }

  @override
  String get shoppingAddHint => 'Add item to shopping list';

  @override
  String get shoppingSourcesTitle => 'Where this came from';

  @override
  String get shoppingSourcesNone => 'This item is not from any recipe.';

  @override
  String get shoppingAddedByYou => 'Added by you';

  @override
  String get shoppingRestAddedByYou => 'Rest added by you';

  @override
  String shoppingAddedBy(String name) {
    return 'Added by $name';
  }

  @override
  String shoppingRestAddedBy(String name) {
    return 'Rest added by $name';
  }

  @override
  String get shoppingItemName => 'Name';

  @override
  String get shoppingItemDescription => 'Description';

  @override
  String get shoppingItemAmount => 'Amount';

  @override
  String get ingredientAddHint => 'Add item…';

  @override
  String get ingredientAddFailed => 'Error adding item';

  @override
  String get ingredientLastDone => 'Last marked done';

  @override
  String get ingredientStartTyping => 'Start typing to add an item.';

  @override
  String get adminDeleteIngredientQuestion => 'Delete ingredient?';

  @override
  String commonError(String error) {
    return 'Error: $error';
  }

  @override
  String get adminIconRegenerating => 'Icon regenerating…';

  @override
  String get adminBackfillQuestion => 'Backfill \"suggest\"?';

  @override
  String get adminBackfillBody =>
      'Classifies every ingredient that has no suggest flag yet via the AI, in batches. Values you set by hand are never overwritten. Costs tokens.';

  @override
  String get adminRun => 'Run';

  @override
  String get adminBackfilling => 'Backfilling…';

  @override
  String adminBackfillResult(String updated, String remaining) {
    return 'Updated $updated, $remaining left';
  }

  @override
  String get adminBackfill => 'Backfill \"suggest\"';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonSaved => 'Saved';

  @override
  String get adminEditIngredient => 'Edit ingredient';

  @override
  String adminNameIn(String language) {
    return 'Name ($language)';
  }

  @override
  String adminSynonymsIn(String language) {
    return 'Synonyms ($language)';
  }

  @override
  String get adminDefaultUnit => 'Default unit';

  @override
  String get adminSuggestWhileTyping => 'Suggest while typing';

  @override
  String get adminSuggestWhileTypingHint =>
      'On for anything a supermarket or drugstore sells. Off for things you never put in a grocery basket (fridge, bowl, clothing); those are still found when the name is typed out in full.';

  @override
  String get adminRegenerateIcon => 'Regenerate icon';

  @override
  String get recipeUnnamed => 'Unnamed recipe';

  @override
  String get recipeReadingLink => 'Reading link…';

  @override
  String get swipeYourTurn => 'Your turn to swipe';

  @override
  String swipeWaitingFor(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Waiting for $count others',
      one: 'Waiting for 1 other',
    );
    return '$_temp0';
  }

  @override
  String get swipeResultsIn => 'Results are in';

  @override
  String get mealPlannerTileLabel => 'Smart Meal\nPlanner';

  @override
  String durationMin(int minutes) {
    return '$minutes min';
  }

  @override
  String get swipeLoveIt => 'Love it';

  @override
  String get swipeYes => 'Yes';

  @override
  String get swipeNo => 'No';

  @override
  String get recipeAddToShoppingList => 'Add to shopping list';

  @override
  String get commonSkip => 'Skip';

  @override
  String get recipeNoSteps => 'No steps available.';

  @override
  String get recipeGenerating => 'Generating recipe…';

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String durationMinutesShort(int minutes) {
    return '${minutes}m';
  }

  @override
  String get recipeCreateEnterText => 'Please enter some text';

  @override
  String get recipeCreateTooShort => 'Please enter at least 3 characters';

  @override
  String get recipeNew => 'New recipe';

  @override
  String get recipeCreateFieldAi => 'Name, idea or link';

  @override
  String get recipeCreateHint => 'e.g. Grandma\'s lasagna';

  @override
  String get recipeCreateHintAi => 'e.g. Grandma\'s lasagna or a link';

  @override
  String get aiLimitReachedShort =>
      'You\'ve used all your AI generations for this month.';

  @override
  String get recipeCreateFromWebsite => 'Create recipe from website';

  @override
  String get recipeCreateEmpty => 'Create empty recipe';

  @override
  String get recipeCreateWithAi => 'Create with AI';

  @override
  String get recipeGenerateNeedsName => 'Give the recipe a name first';

  @override
  String get recipeGenerateFromNameHint =>
      'Writes ingredients, steps and a picture to go with the name.';

  @override
  String get recipeAddButton => 'Add recipe';

  @override
  String get recipeAddFromLink => 'Create from link';

  @override
  String get recipeCreateFromPhotos => 'Create from photos';

  @override
  String get swipeDragHere => 'Drag a recipe here';

  @override
  String get swipeNothingPlanned => 'Nothing planned';

  @override
  String swipeLoved(String name) {
    return '$name loved this';
  }

  @override
  String swipeLiked(String name) {
    return '$name liked this';
  }

  @override
  String get recipeSuggestions => 'Suggestions';

  @override
  String get recipesEmptyPlusContinued => 'tap + for your own';

  @override
  String get recipesEmptyPlus => 'Tap + to add your own recipe';

  @override
  String get recipesEmptyTitle => 'Looks so empty here!';

  @override
  String get recipesEmptyBody => 'This group has no recipes yet.';

  @override
  String get recipesEmptyTryPlanner => 'Try the Smart Meal Planner above';

  @override
  String get recipesEmptyCopyContinued => 'copy recipes from another group';

  @override
  String get recipesEmptyCopy => 'Copy recipes from another group';

  @override
  String get recipesEmptyShare =>
      'or share a link, image, or video from social media\nto the app.';

  @override
  String get recipesShareTip =>
      'Did you know? You can also add recipes by tapping Share on a website, image or social media video and choosing Together Planner.';

  @override
  String get recipeDeleteFailed => 'Could not delete this recipe.';

  @override
  String get recipeDeleteNotAllowed =>
      'Only the group admin and the person who added this recipe can delete it. The admin can change this in the group settings.';

  @override
  String get recipeSaveFailed => 'Could not save this recipe.';

  @override
  String get recipeGenerateFailed => 'Could not generate this recipe.';

  @override
  String get recipeAdoptFailed => 'Could not adopt this recipe.';

  @override
  String recipePhotosCapped(int count) {
    return 'Only the first $count photos are used.';
  }

  @override
  String get mealPlanShoppingFailed => 'Could not update the shopping list.';

  @override
  String get mealPlanShoppingNothing =>
      'Nothing to add. These recipes have no ingredients.';

  @override
  String get recipeServings => 'Servings';

  @override
  String get recipeSearchHint => 'Search recipes';

  @override
  String get sharedSelectGroupFirst => 'Select or create your own group first.';

  @override
  String get sharedUpdateFailed => 'Could not update this recipe.';

  @override
  String get sharedLeaveQuestion => 'Stop viewing recipes?';

  @override
  String get sharedLeaveBody => 'You can be invited again later.';

  @override
  String get sharedLeave => 'Leave';

  @override
  String get sharedNoRecipes => 'No recipes to show yet.';

  @override
  String get sharedNoDestGroup => 'No group available to copy to.';

  @override
  String get recipeRejectedInappropriate =>
      'This request can\'t be turned into a recipe.';

  @override
  String get recipeRejectedNotRecipe =>
      'This doesn\'t look like a dish or recipe. Try a dish name, ingredient or a recipe photo or link.';

  @override
  String get recipeGenerationUnfinished =>
      'Could not finish generating this recipe.';

  @override
  String get recipeAddIngredientHint => 'Add ingredient…';

  @override
  String get recipeEnhanceImageFailed => 'Could not enhance the image.';

  @override
  String get recipeRotateImageFailed => 'Could not rotate the image.';

  @override
  String get recipeGenerateImageFailed => 'Could not generate an image.';

  @override
  String get recipeGenerateIngredientsFailed =>
      'Could not generate ingredients.';

  @override
  String get recipeGenerateStepsFailed => 'Could not generate steps.';

  @override
  String recipeShareText(String link) {
    return 'Check out this recipe on Together Planner: $link';
  }

  @override
  String recipeShareTextNamed(String name, String link) {
    return 'Check out \"$name\" on Together Planner: $link';
  }

  @override
  String get recipeShareSubject => 'Together Planner recipe';

  @override
  String get recipeShareFailed => 'Could not share this recipe.';

  @override
  String get recipeViewerEduTitle => 'Share all your recipes at once';

  @override
  String get recipeViewerEduBody =>
      'Sharing lots of recipes one by one? You can invite someone as a recipe viewer instead. They can browse every recipe in this group and save any of them to their own recipes.';

  @override
  String get recipeViewerEduInvite => 'Invite a viewer';

  @override
  String recipeSaveToGroup(String group) {
    return 'Save to recipes in $group';
  }

  @override
  String get recipeSaveToOwn => 'Save in own recipes';

  @override
  String get recipeShare => 'Share recipe';

  @override
  String get recipeDeletePublicTitle => 'Delete public recipe';

  @override
  String get recipeDeletePublicBody =>
      'Are you sure you want to delete this public recipe? This action cannot be undone.';

  @override
  String get recipeDeleteTitle => 'Delete recipe';

  @override
  String get recipeDeleteBody =>
      'Are you sure you want to delete this recipe? This action cannot be undone.';

  @override
  String get recipeNameHint => 'Recipe name';

  @override
  String get recipeTagsHint => '#tag1 #tag2…';

  @override
  String get recipeGenerateWithAi => 'Generate with AI';

  @override
  String get recipeClearAll => 'Clear all';

  @override
  String recipeScaleTo(String servings) {
    return 'Scale amounts to $servings servings';
  }

  @override
  String recipeServingsCount(num count, String servings) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$servings servings',
      one: '$servings serving',
    );
    return '$_temp0';
  }

  @override
  String get recipeAddIngredient => 'Add ingredient';

  @override
  String get recipeSteps => 'Steps';

  @override
  String get recipeAddStep => 'Add step';

  @override
  String get recipeEnhanceWithAi => 'Enhance with AI';

  @override
  String get recipeRotate => 'Rotate';

  @override
  String get recipePrepNoteHint => 'preparation note…';

  @override
  String get recipeAiBadge => 'AI';

  @override
  String get styleQuickEasy => 'Quick & Easy';

  @override
  String get styleHighProtein => 'High Protein';

  @override
  String get styleComfortFood => 'Comfort Food';

  @override
  String get styleBudget => 'Budget-Friendly';

  @override
  String get styleOnePot => 'One-Pot / Low Effort';

  @override
  String get styleMealPrep => 'Meal-Prep Friendly';

  @override
  String swipeThinCollection(int count, int deckSize) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You have only $count own recipes to swipe through, and we\'d suggest around $deckSize for this many days.',
      one:
          'You have only 1 own recipe to swipe through, and we\'d suggest around $deckSize for this many days.',
    );
    return '$_temp0';
  }

  @override
  String get swipeAlreadyRunning =>
      'A swipe session is already running for this group.';

  @override
  String get swipeNotEnoughRecipes =>
      'There aren\'t enough recipes to swipe on yet.';

  @override
  String get swipeStartFailed =>
      'Could not start the session. Please try again.';

  @override
  String get mealPlanHowManyDays => 'How many days?';

  @override
  String get mealPlanAddSide => 'Add a side recipe';

  @override
  String get mealPlanHowManyPeople => 'For how many people?';

  @override
  String get mealPlanStyle => 'Style';

  @override
  String get mealPlanNotesHint =>
      'Anything else? e.g. \"use up the zucchini\"…';

  @override
  String get swipeWhosSwiping => 'Who\'s swiping?';

  @override
  String get swipeRecipePool => 'Recipe pool';

  @override
  String get swipeIncludePublic => 'Include public recipes';

  @override
  String get swipeIncludePublicHint => 'Mix in main dishes from the community';

  @override
  String get mealPlanTitle => 'Plan the next days';

  @override
  String get swipeStart => 'Start swiping';

  @override
  String get mealPlanGenerate => 'Generate plan';

  @override
  String get mealPlanSideFailed => 'Could not add a side recipe this time.';

  @override
  String get mealPlanNoOtherExtra => 'Could not find another extra right now.';

  @override
  String get mealPlanSwapExtraFailed =>
      'Could not swap the extra. Please try again.';

  @override
  String get mealPlanAlreadyPlanned =>
      'This time window is already fully planned.';

  @override
  String get mealPlanGenerateFailed =>
      'Could not generate a plan. Please try again.';

  @override
  String get mealPlanSwapDayFailed =>
      'Could not swap this day. Please try again.';

  @override
  String get mealPlanAdding => 'Adding your plan…';

  @override
  String get mealPlanCreateFailed =>
      'Something went wrong while creating your plan.';

  @override
  String get mealPlanYourPlan => 'Your meal plan';

  @override
  String get mealPlanConfirm => 'Looks good! Add to meal plan';

  @override
  String get mealPlanFindingExtra => 'Finding something extra…';

  @override
  String get mealPlanLoading1 => 'Curating your meals…';

  @override
  String get mealPlanLoading2 => 'Balancing your week…';

  @override
  String get mealPlanLoading3 => 'Mixing in some variety…';

  @override
  String get mealPlanLoading4 => 'Almost there…';

  @override
  String get mealPlanAdditionallyQuestion => 'Additionally?';

  @override
  String get mealPlanAdditionally => 'Additionally';

  @override
  String get mealPlanNotAdded => 'Not added';

  @override
  String mealPlanAlongside(String day) {
    return 'Alongside $day';
  }

  @override
  String get mealPlanOtherExtra => 'Suggest a different extra';

  @override
  String get mealPlanRegenerateDay => 'Regenerate this day';

  @override
  String get mealPlanDontAddExtra => 'Don\'t add this extra';

  @override
  String get mealPlanSkipDay => 'Skip this day';

  @override
  String get mealPlanSkipped => 'Skipped';

  @override
  String get mealPlanRestore => 'Restore';

  @override
  String get swipeLoadFailed => 'Could not load this session.';

  @override
  String get swipeClosedTitle => 'This vote was closed';

  @override
  String get swipeClosedBody =>
      'Someone cancelled it, or it expired before everyone swiped.';

  @override
  String get swipeNotParticipantTitle => 'Not part of this vote';

  @override
  String get swipeNotParticipantBody =>
      'You weren\'t included when this session was started.';

  @override
  String get swipeSaveFailed => 'Could not save your picks. Please try again.';

  @override
  String swipeProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String get swipeUpHint => 'Swipe up to love it';

  @override
  String get swipePicksIn => 'Your picks are in';

  @override
  String swipePicksInBody(int done, int total) {
    return '$done of $total have swiped. We\'ll let you know when the results are ready.';
  }

  @override
  String get swipeWaitingOnSomeone => 'Waiting on someone who isn\'t swiping?';

  @override
  String get swipeCloseNow => 'Close voting now';

  @override
  String get swipeCloseQuestion => 'Close voting?';

  @override
  String swipeCloseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people haven\'t swiped yet. Their picks won\'t count.',
      one: '1 person hasn\'t swiped yet. Their picks won\'t count.',
    );
    return '$_temp0';
  }

  @override
  String get swipeClose => 'Close';

  @override
  String get swipeResultsLoadFailed => 'Could not load the results.';

  @override
  String get swipeConfirmedByOther => 'Someone else just confirmed the plan.';

  @override
  String get swipeDiscardQuestion => 'Discard this vote?';

  @override
  String swipeDiscardBodyOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Nothing will be planned, and the picks from you and $count other people are gone. You can always start a new round.',
      one:
          'Nothing will be planned, and the picks from you and 1 other person are gone. You can always start a new round.',
    );
    return '$_temp0';
  }

  @override
  String get swipeDiscardBody =>
      'Nothing will be planned and your picks are gone. You can always start a new round.';

  @override
  String get swipeKeep => 'Keep';

  @override
  String get swipeDiscard => 'Discard';

  @override
  String get swipeDiscardFailed =>
      'Could not discard the vote. Please try again.';

  @override
  String get swipeEveryoneLoved => 'Everyone loved it';

  @override
  String get swipeEveryoneLiked => 'Everyone liked it';

  @override
  String get swipeAFavourite => 'A favourite';

  @override
  String swipeLikedBy(int count) {
    return '$count liked it';
  }

  @override
  String get swipeResults => 'Results';

  @override
  String get swipeDropToRemove => 'Drop a recipe here to take it off its day';

  @override
  String get swipeThePlan => 'The plan';

  @override
  String get swipeDiscardTooltip => 'Discard this vote';

  @override
  String get swipeNoAgreementTitle => 'No agreement this time';

  @override
  String get swipeNoAgreementBody =>
      'Nobody swiped right on anything, so there\'s nothing to plan. Start another round whenever you like.';

  @override
  String swipeAddDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count days to the plan',
      one: 'Add 1 day to the plan',
    );
    return '$_temp0';
  }

  @override
  String get swipeApproveForEveryone => 'Approve for everyone';

  @override
  String get swipeAlsoLiked => 'Also liked';

  @override
  String swipeAlsoLikedCount(int count) {
    return 'Also liked ($count)';
  }

  @override
  String get swipeDragToSwap => 'Drag by the handle to swap in.';

  @override
  String get swipePlanAdded => 'This plan has been added to your meal plan.';

  @override
  String swipePlanConfirmedBy(String name) {
    return '$name confirmed this plan. It\'s already in your meal plan.';
  }

  @override
  String get recipeCategoryMainDish => 'Main dish';

  @override
  String get recipeCategorySideDish => 'Side dish';

  @override
  String get recipeCategoryBreakfast => 'Breakfast';

  @override
  String get recipeCategorySnack => 'Snack';

  @override
  String get recipeCategoryBaking => 'Baking';

  @override
  String get recipeCategoryDessert => 'Dessert';

  @override
  String get recipeCategorySauce => 'Sauce & dip';

  @override
  String get recipeCategoryDrink => 'Drink';

  @override
  String adminCategorised(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Categorised $count recipes.',
      one: 'Categorised 1 recipe.',
    );
    return '$_temp0';
  }

  @override
  String adminCategorisedWithFailures(int count, int failed) {
    return 'Categorised $count recipes, $failed could not be classified.';
  }

  @override
  String adminBackfillFailed(String error) {
    return 'Backfill failed: $error';
  }

  @override
  String get adminBackfillCategories => 'Backfill missing categories';

  @override
  String get adminAllCategories => 'All categories';

  @override
  String get adminUncategorized => 'Uncategorized';

  @override
  String get adminGenerateImage => 'Generate image';

  @override
  String adminResolved(String count, String total) {
    return 'Resolved $count/$total ingredients';
  }

  @override
  String get adminResolveFailed => 'Could not resolve ingredients.';

  @override
  String get adminResolveIngredients => 'Resolve ingredients';

  @override
  String get authPasswordLength => 'At least 8 characters';

  @override
  String get authPasswordUppercase => 'An uppercase letter';

  @override
  String get authPasswordLowercase => 'A lowercase letter';

  @override
  String get authPasswordNumber => 'A number';

  @override
  String get authPassword => 'Password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authPasswordsDontMatch => 'Passwords don\'t match.';

  @override
  String get shoppingNewTag => 'new';

  @override
  String sharedCopyingTo(String group) {
    return 'Copying to: $group';
  }

  @override
  String get moneyByYou => 'you';

  @override
  String get portionsTitle => 'Adjust portions';

  @override
  String get portionsHint =>
      'Type the portions, or the amount of one ingredient. Everything else scales with it.';
}
