import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @moneyCategoryGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get moneyCategoryGroceries;

  /// No description provided for @moneyCategoryEatingOut.
  ///
  /// In en, this message translates to:
  /// **'Eating out'**
  String get moneyCategoryEatingOut;

  /// No description provided for @moneyCategoryHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get moneyCategoryHome;

  /// No description provided for @moneyCategoryBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get moneyCategoryBills;

  /// No description provided for @moneyCategoryTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get moneyCategoryTransport;

  /// No description provided for @moneyCategoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get moneyCategoryTravel;

  /// No description provided for @moneyCategoryFun.
  ///
  /// In en, this message translates to:
  /// **'Fun'**
  String get moneyCategoryFun;

  /// No description provided for @moneyCategoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get moneyCategoryHealth;

  /// No description provided for @moneyCategoryGifts.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get moneyCategoryGifts;

  /// No description provided for @moneyCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get moneyCategoryOther;

  /// No description provided for @splitModeEqual.
  ///
  /// In en, this message translates to:
  /// **'Equally'**
  String get splitModeEqual;

  /// No description provided for @splitModeShares.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get splitModeShares;

  /// No description provided for @splitModePercent.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get splitModePercent;

  /// No description provided for @splitModeExact.
  ///
  /// In en, this message translates to:
  /// **'Amounts'**
  String get splitModeExact;

  /// No description provided for @splitModeAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Plus / minus'**
  String get splitModeAdjustment;

  /// No description provided for @splitModeSettlement.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get splitModeSettlement;

  /// No description provided for @splitModeEqualHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone pays the same'**
  String get splitModeEqualHint;

  /// No description provided for @splitModeSharesHint.
  ///
  /// In en, this message translates to:
  /// **'Weighted, e.g. 2 : 1'**
  String get splitModeSharesHint;

  /// No description provided for @splitModePercentHint.
  ///
  /// In en, this message translates to:
  /// **'Must add up to 100%'**
  String get splitModePercentHint;

  /// No description provided for @splitModeExactHint.
  ///
  /// In en, this message translates to:
  /// **'Type each share'**
  String get splitModeExactHint;

  /// No description provided for @splitModeAdjustmentHint.
  ///
  /// In en, this message translates to:
  /// **'Extras on top of an even split'**
  String get splitModeAdjustmentHint;

  /// No description provided for @splitModeSettlementHint.
  ///
  /// In en, this message translates to:
  /// **'A payment between two people'**
  String get splitModeSettlementHint;

  /// No description provided for @splitErrorNoAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount first.'**
  String get splitErrorNoAmount;

  /// No description provided for @splitErrorTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That amount is too large.'**
  String get splitErrorTooLarge;

  /// No description provided for @splitErrorNobody.
  ///
  /// In en, this message translates to:
  /// **'Pick who this is split between.'**
  String get splitErrorNobody;

  /// No description provided for @splitErrorPickOne.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one person.'**
  String get splitErrorPickOne;

  /// No description provided for @splitErrorNegativeShares.
  ///
  /// In en, this message translates to:
  /// **'Shares cannot be negative.'**
  String get splitErrorNegativeShares;

  /// No description provided for @splitErrorTooManyShares.
  ///
  /// In en, this message translates to:
  /// **'That is too many shares.'**
  String get splitErrorTooManyShares;

  /// No description provided for @splitErrorNoShares.
  ///
  /// In en, this message translates to:
  /// **'Give at least one person a share.'**
  String get splitErrorNoShares;

  /// No description provided for @splitErrorNegativePercent.
  ///
  /// In en, this message translates to:
  /// **'Percentages cannot be negative.'**
  String get splitErrorNegativePercent;

  /// No description provided for @splitErrorPercentOver.
  ///
  /// In en, this message translates to:
  /// **'{percent}% too much'**
  String splitErrorPercentOver(String percent);

  /// No description provided for @splitErrorPercentUnder.
  ///
  /// In en, this message translates to:
  /// **'{percent}% still to assign'**
  String splitErrorPercentUnder(String percent);

  /// No description provided for @splitErrorNegativeAmounts.
  ///
  /// In en, this message translates to:
  /// **'Amounts cannot be negative.'**
  String get splitErrorNegativeAmounts;

  /// No description provided for @splitErrorSumMismatch.
  ///
  /// In en, this message translates to:
  /// **'The shares do not add up to the total.'**
  String get splitErrorSumMismatch;

  /// No description provided for @splitErrorExtrasTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The extras add up to more than the total.'**
  String get splitErrorExtrasTooLarge;

  /// No description provided for @splitErrorNegativeResult.
  ///
  /// In en, this message translates to:
  /// **'That leaves someone with a negative share.'**
  String get splitErrorNegativeResult;

  /// No description provided for @moneyYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get moneyYou;

  /// No description provided for @moneySomeone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get moneySomeone;

  /// No description provided for @dateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// No description provided for @dateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get commonLoading;

  /// No description provided for @moneyClaimLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked you to {name}.'**
  String moneyClaimLinked(String name);

  /// No description provided for @moneyClaimFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not link you to that person.'**
  String get moneyClaimFailed;

  /// No description provided for @moneyAddExpenseButton.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get moneyAddExpenseButton;

  /// No description provided for @moneyClaimQuestion.
  ///
  /// In en, this message translates to:
  /// **'Are you one of these people?'**
  String get moneyClaimQuestion;

  /// No description provided for @moneyClaimExplanation.
  ///
  /// In en, this message translates to:
  /// **'Someone added them before you joined. Picking yourself moves their expenses onto your account.'**
  String get moneyClaimExplanation;

  /// No description provided for @moneyClaimIAm.
  ///
  /// In en, this message translates to:
  /// **'I\'m {name}'**
  String moneyClaimIAm(String name);

  /// No description provided for @moneyClaimNone.
  ///
  /// In en, this message translates to:
  /// **'None of these'**
  String get moneyClaimNone;

  /// No description provided for @moneyInvalidEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry does not add up} other{{count} entries do not add up}}'**
  String moneyInvalidEntries(int count);

  /// No description provided for @moneyInvalidEntriesHint.
  ///
  /// In en, this message translates to:
  /// **'They are left out of the balances. Tap to fix.'**
  String get moneyInvalidEntriesHint;

  /// No description provided for @moneyEveryoneSettled.
  ///
  /// In en, this message translates to:
  /// **'Everyone is settled up'**
  String get moneyEveryoneSettled;

  /// No description provided for @moneyYouSettled.
  ///
  /// In en, this message translates to:
  /// **'You\'re settled up'**
  String get moneyYouSettled;

  /// No description provided for @moneyYouAreOwed.
  ///
  /// In en, this message translates to:
  /// **'You are owed {amount}'**
  String moneyYouAreOwed(String amount);

  /// No description provided for @moneyYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount}'**
  String moneyYouOwe(String amount);

  /// No description provided for @moneyBalancesAndPayments.
  ///
  /// In en, this message translates to:
  /// **'Balances and payments'**
  String get moneyBalancesAndPayments;

  /// No description provided for @moneySettleUp.
  ///
  /// In en, this message translates to:
  /// **'Settle up'**
  String get moneySettleUp;

  /// No description provided for @moneyPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get moneyPeople;

  /// No description provided for @moneyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No expenses yet. Add the first one and it will be split between the people you pick.'**
  String get moneyEmpty;

  /// No description provided for @moneyAllSettledOn.
  ///
  /// In en, this message translates to:
  /// **'All settled up · {date}'**
  String moneyAllSettledOn(String date);

  /// No description provided for @moneyShowEarlier.
  ///
  /// In en, this message translates to:
  /// **'Show earlier expenses'**
  String get moneyShowEarlier;

  /// No description provided for @moneyPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'{from} paid {to}'**
  String moneyPaymentTitle(String from, String to);

  /// No description provided for @moneyExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get moneyExpense;

  /// No description provided for @moneyPeoplePaid.
  ///
  /// In en, this message translates to:
  /// **'{count} people paid {amount}'**
  String moneyPeoplePaid(int count, String amount);

  /// No description provided for @moneyYouPaidAmount.
  ///
  /// In en, this message translates to:
  /// **'You paid {amount}'**
  String moneyYouPaidAmount(String amount);

  /// No description provided for @moneyPersonPaidAmount.
  ///
  /// In en, this message translates to:
  /// **'{name} paid {amount}'**
  String moneyPersonPaidAmount(String name, String amount);

  /// No description provided for @moneyNotInvolved.
  ///
  /// In en, this message translates to:
  /// **'not involved'**
  String get moneyNotInvolved;

  /// No description provided for @moneyLabelYouPaid.
  ///
  /// In en, this message translates to:
  /// **'you paid'**
  String get moneyLabelYouPaid;

  /// No description provided for @moneyLabelYouReceived.
  ///
  /// In en, this message translates to:
  /// **'you received'**
  String get moneyLabelYouReceived;

  /// No description provided for @moneyLabelYouLent.
  ///
  /// In en, this message translates to:
  /// **'you lent'**
  String get moneyLabelYouLent;

  /// No description provided for @moneyLabelYouOwe.
  ///
  /// In en, this message translates to:
  /// **'you owe'**
  String get moneyLabelYouOwe;

  /// No description provided for @moneyLabelYourShare.
  ///
  /// In en, this message translates to:
  /// **'your share'**
  String get moneyLabelYourShare;

  /// No description provided for @moneyPersonSettled.
  ///
  /// In en, this message translates to:
  /// **'{name} is settled up'**
  String moneyPersonSettled(String name);

  /// No description provided for @moneyPersonIsOwed.
  ///
  /// In en, this message translates to:
  /// **'{name} is owed {amount}'**
  String moneyPersonIsOwed(String name, String amount);

  /// No description provided for @moneyPersonOwes.
  ///
  /// In en, this message translates to:
  /// **'{name} owes {amount}'**
  String moneyPersonOwes(String name, String amount);

  /// No description provided for @moneyPersonEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded for this person yet.'**
  String get moneyPersonEmpty;

  /// No description provided for @moneyPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get moneyPayment;

  /// No description provided for @moneyDateAndTotal.
  ///
  /// In en, this message translates to:
  /// **'{date} · total {amount}'**
  String moneyDateAndTotal(String date, String amount);

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSystemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystemDefault;

  /// No description provided for @languageFollowsDevice.
  ///
  /// In en, this message translates to:
  /// **'Follows your device ({language})'**
  String languageFollowsDevice(String language);

  /// No description provided for @languageDeviceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Your device language ({language}) is not available yet, so the app uses English'**
  String languageDeviceUnavailable(String language);

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @moneyRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get moneyRecord;

  /// No description provided for @moneyRecordPaymentQuestion.
  ///
  /// In en, this message translates to:
  /// **'Record this payment?'**
  String get moneyRecordPaymentQuestion;

  /// No description provided for @moneyRecordPaymentBody.
  ///
  /// In en, this message translates to:
  /// **'{from} pays {to} {amount}.\n\nThis only records the payment. The app does not move any money.'**
  String moneyRecordPaymentBody(String from, String to, String amount);

  /// No description provided for @moneyRecordPaymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not record the payment.'**
  String get moneyRecordPaymentFailed;

  /// No description provided for @moneyEveryoneSettledSentence.
  ///
  /// In en, this message translates to:
  /// **'Everyone is settled up.'**
  String get moneyEveryoneSettledSentence;

  /// No description provided for @moneyHeaderPayments.
  ///
  /// In en, this message translates to:
  /// **'PAYMENTS'**
  String get moneyHeaderPayments;

  /// No description provided for @moneyHeaderBalances.
  ///
  /// In en, this message translates to:
  /// **'BALANCES'**
  String get moneyHeaderBalances;

  /// No description provided for @moneyHeaderSpending.
  ///
  /// In en, this message translates to:
  /// **'SPENDING'**
  String get moneyHeaderSpending;

  /// No description provided for @moneyOnlyMyPayments.
  ///
  /// In en, this message translates to:
  /// **'Only payments involving me'**
  String get moneyOnlyMyPayments;

  /// No description provided for @moneyNoPaymentsForYou.
  ///
  /// In en, this message translates to:
  /// **'None of the remaining payments involve you.'**
  String get moneyNoPaymentsForYou;

  /// No description provided for @moneyRecordAPayment.
  ///
  /// In en, this message translates to:
  /// **'Record a payment'**
  String get moneyRecordAPayment;

  /// No description provided for @moneyRecordAPaymentHint.
  ///
  /// In en, this message translates to:
  /// **'For a payment that already happened'**
  String get moneyRecordAPaymentHint;

  /// No description provided for @moneyChoosePeriod.
  ///
  /// In en, this message translates to:
  /// **'Choose period'**
  String get moneyChoosePeriod;

  /// No description provided for @moneyLoadEarlierFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the earlier expenses.'**
  String get moneyLoadEarlierFailed;

  /// No description provided for @moneySinceSettleUp.
  ///
  /// In en, this message translates to:
  /// **'Since the settle-up on {date}'**
  String moneySinceSettleUp(String date);

  /// No description provided for @moneySince.
  ///
  /// In en, this message translates to:
  /// **'Since {date}'**
  String moneySince(String date);

  /// No description provided for @moneyAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get moneyAllTime;

  /// No description provided for @moneyFigureYouPaid.
  ///
  /// In en, this message translates to:
  /// **'You paid'**
  String get moneyFigureYouPaid;

  /// No description provided for @moneyFigureYourShare.
  ///
  /// In en, this message translates to:
  /// **'Your share'**
  String get moneyFigureYourShare;

  /// No description provided for @moneyFigureGroupSpent.
  ///
  /// In en, this message translates to:
  /// **'Group spent'**
  String get moneyFigureGroupSpent;

  /// No description provided for @moneyNoLongerInGroup.
  ///
  /// In en, this message translates to:
  /// **'no longer in the group'**
  String get moneyNoLongerInGroup;

  /// No description provided for @moneyYouPay.
  ///
  /// In en, this message translates to:
  /// **'You pay {name}'**
  String moneyYouPay(String name);

  /// No description provided for @moneyPaysYou.
  ///
  /// In en, this message translates to:
  /// **'{name} pays you'**
  String moneyPaysYou(String name);

  /// No description provided for @moneyPays.
  ///
  /// In en, this message translates to:
  /// **'{from} pays {to}'**
  String moneyPays(String from, String to);

  /// No description provided for @moneyMarkAsPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid'**
  String get moneyMarkAsPaid;

  /// No description provided for @moneyWhatDoesThisCover.
  ///
  /// In en, this message translates to:
  /// **'What does this cover?'**
  String get moneyWhatDoesThisCover;

  /// No description provided for @moneyAndMore.
  ///
  /// In en, this message translates to:
  /// **'and {count} more'**
  String moneyAndMore(int count);

  /// No description provided for @moneySettledByOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Settled by this and 1 other payment.} other{Settled by this and {count} other payments.}}'**
  String moneySettledByOthers(int count);

  /// No description provided for @moneyYouOweName.
  ///
  /// In en, this message translates to:
  /// **'You owe {name}'**
  String moneyYouOweName(String name);

  /// No description provided for @moneyNameOwesYou.
  ///
  /// In en, this message translates to:
  /// **'{name} owes you'**
  String moneyNameOwesYou(String name);

  /// No description provided for @moneyNameOwesName.
  ///
  /// In en, this message translates to:
  /// **'{debtor} owes {creditor}'**
  String moneyNameOwesName(String debtor, String creditor);

  /// No description provided for @moneyFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get moneyFrom;

  /// No description provided for @moneyTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get moneyTo;

  /// No description provided for @moneyAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get moneyAmount;

  /// No description provided for @moneyNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get moneyNoteOptional;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @moneyAddPersonFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add that person.'**
  String get moneyAddPersonFailed;

  /// No description provided for @moneyLinkPersonTo.
  ///
  /// In en, this message translates to:
  /// **'Link {name} to'**
  String moneyLinkPersonTo(String name);

  /// No description provided for @moneyLinkNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody (unlink)'**
  String get moneyLinkNobody;

  /// No description provided for @moneyLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change that link.'**
  String get moneyLinkFailed;

  /// No description provided for @moneyAddPerson.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get moneyAddPerson;

  /// No description provided for @moneyMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get moneyMembers;

  /// No description provided for @moneyNotInGroupYet.
  ///
  /// In en, this message translates to:
  /// **'Not in the group yet'**
  String get moneyNotInGroupYet;

  /// No description provided for @moneyNotInGroupYetHint.
  ///
  /// In en, this message translates to:
  /// **'Add someone here to split with them before they have an account. When they join they can pick themselves, and their history moves over.'**
  String get moneyNotInGroupYetHint;

  /// No description provided for @moneyNobodyYet.
  ///
  /// In en, this message translates to:
  /// **'Nobody yet.'**
  String get moneyNobodyYet;

  /// No description provided for @moneyNoteYou.
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get moneyNoteYou;

  /// No description provided for @moneyNoteHidden.
  ///
  /// In en, this message translates to:
  /// **'hidden from splitting'**
  String get moneyNoteHidden;

  /// No description provided for @moneyNoteAlsoAddedAs.
  ///
  /// In en, this message translates to:
  /// **'also added as {names}'**
  String moneyNoteAlsoAddedAs(String names);

  /// No description provided for @moneyChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change that.'**
  String get moneyChangeFailed;

  /// No description provided for @moneyUnlinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not unlink that person.'**
  String get moneyUnlinkFailed;

  /// No description provided for @moneyShowInSplitting.
  ///
  /// In en, this message translates to:
  /// **'Show in splitting'**
  String get moneyShowInSplitting;

  /// No description provided for @moneyHideFromSplitting.
  ///
  /// In en, this message translates to:
  /// **'Hide from splitting'**
  String get moneyHideFromSplitting;

  /// No description provided for @moneyUnlinkName.
  ///
  /// In en, this message translates to:
  /// **'Unlink {name}'**
  String moneyUnlinkName(String name);

  /// No description provided for @moneyLinkedToFormer.
  ///
  /// In en, this message translates to:
  /// **'linked to someone who left the group'**
  String get moneyLinkedToFormer;

  /// No description provided for @moneyArchived.
  ///
  /// In en, this message translates to:
  /// **'archived'**
  String get moneyArchived;

  /// No description provided for @moneyNotLinked.
  ///
  /// In en, this message translates to:
  /// **'not linked to an account'**
  String get moneyNotLinked;

  /// No description provided for @moneyRenameFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not rename.'**
  String get moneyRenameFailed;

  /// No description provided for @moneyArchiveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not archive.'**
  String get moneyArchiveFailed;

  /// No description provided for @moneyRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get moneyRename;

  /// No description provided for @moneyUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get moneyUnarchive;

  /// No description provided for @moneyArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get moneyArchive;

  /// No description provided for @moneyThatsMe.
  ///
  /// In en, this message translates to:
  /// **'That\'s me'**
  String get moneyThatsMe;

  /// No description provided for @moneyLinkToMember.
  ///
  /// In en, this message translates to:
  /// **'Link to a member…'**
  String get moneyLinkToMember;

  /// No description provided for @moneyAddAPerson.
  ///
  /// In en, this message translates to:
  /// **'Add a person'**
  String get moneyAddAPerson;

  /// No description provided for @moneyName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get moneyName;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @moneyDeletePaymentQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this payment?'**
  String get moneyDeletePaymentQuestion;

  /// No description provided for @moneyDeleteExpenseQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this expense?'**
  String get moneyDeleteExpenseQuestion;

  /// No description provided for @moneyDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Balances will be recalculated without it.'**
  String get moneyDeleteBody;

  /// No description provided for @moneyDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete it.'**
  String get moneyDeleteFailed;

  /// No description provided for @moneyHeaderPaidBy.
  ///
  /// In en, this message translates to:
  /// **'PAID BY'**
  String get moneyHeaderPaidBy;

  /// No description provided for @moneyHeaderReceivedBy.
  ///
  /// In en, this message translates to:
  /// **'RECEIVED BY'**
  String get moneyHeaderReceivedBy;

  /// No description provided for @moneyHeaderSplitBetween.
  ///
  /// In en, this message translates to:
  /// **'SPLIT BETWEEN'**
  String get moneyHeaderSplitBetween;

  /// No description provided for @moneySplitModeLine.
  ///
  /// In en, this message translates to:
  /// **'Split {mode}'**
  String moneySplitModeLine(String mode);

  /// No description provided for @moneyHeaderNote.
  ///
  /// In en, this message translates to:
  /// **'NOTE'**
  String get moneyHeaderNote;

  /// No description provided for @moneyHeaderPhoto.
  ///
  /// In en, this message translates to:
  /// **'PHOTO'**
  String get moneyHeaderPhoto;

  /// No description provided for @moneyHeaderEditHistory.
  ///
  /// In en, this message translates to:
  /// **'EDIT HISTORY'**
  String get moneyHeaderEditHistory;

  /// No description provided for @moneyEntryInvalid.
  ///
  /// In en, this message translates to:
  /// **'This entry does not add up, so it is left out of the balances.'**
  String get moneyEntryInvalid;

  /// No description provided for @moneyAddedBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {name}'**
  String moneyAddedBy(String name);

  /// No description provided for @moneyAddedAndEditedBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {creator}, last edited by {editor}'**
  String moneyAddedAndEditedBy(String creator, String editor);

  /// No description provided for @moneyFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get moneyFieldName;

  /// No description provided for @moneyFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get moneyFieldDate;

  /// No description provided for @moneyFieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get moneyFieldCategory;

  /// No description provided for @moneyFieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get moneyFieldNote;

  /// No description provided for @moneyFieldPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get moneyFieldPhoto;

  /// No description provided for @moneyFieldPaidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get moneyFieldPaidBy;

  /// No description provided for @moneyFieldSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get moneyFieldSplit;

  /// No description provided for @moneyPhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get moneyPhotoAdded;

  /// No description provided for @moneyPhotoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get moneyPhotoRemoved;

  /// No description provided for @moneyPhotoReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced'**
  String get moneyPhotoReplaced;

  /// No description provided for @moneyEditExpense.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get moneyEditExpense;

  /// No description provided for @moneyYouPaidThis.
  ///
  /// In en, this message translates to:
  /// **'You paid this'**
  String get moneyYouPaidThis;

  /// No description provided for @moneyYouReceivedThis.
  ///
  /// In en, this message translates to:
  /// **'You received this'**
  String get moneyYouReceivedThis;

  /// No description provided for @moneyYouGetBack.
  ///
  /// In en, this message translates to:
  /// **'You get back {amount}'**
  String moneyYouGetBack(String amount);

  /// No description provided for @moneyYouPaidYourShare.
  ///
  /// In en, this message translates to:
  /// **'You paid exactly your share'**
  String get moneyYouPaidYourShare;

  /// No description provided for @moneyShareCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{shares} share} other{{shares} shares}}'**
  String moneyShareCount(num count, String shares);

  /// No description provided for @moneyEvenShare.
  ///
  /// In en, this message translates to:
  /// **'even share'**
  String get moneyEvenShare;

  /// No description provided for @moneyOnTop.
  ///
  /// In en, this message translates to:
  /// **'+{amount} on top'**
  String moneyOnTop(String amount);

  /// No description provided for @moneyOff.
  ///
  /// In en, this message translates to:
  /// **'-{amount} off'**
  String moneyOff(String amount);

  /// No description provided for @moneyErrorNoName.
  ///
  /// In en, this message translates to:
  /// **'Give the expense a name.'**
  String get moneyErrorNoName;

  /// No description provided for @moneyErrorNoAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount.'**
  String get moneyErrorNoAmount;

  /// No description provided for @moneyErrorPayersOver.
  ///
  /// In en, this message translates to:
  /// **'The payers add up to {paid}, more than the {total} total.'**
  String moneyErrorPayersOver(String paid, String total);

  /// No description provided for @moneyErrorPayersUnder.
  ///
  /// In en, this message translates to:
  /// **'The payers add up to {paid} of {total}.'**
  String moneyErrorPayersUnder(String paid, String total);

  /// No description provided for @moneyErrorAssignedOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} too much assigned.'**
  String moneyErrorAssignedOver(String amount);

  /// No description provided for @moneyErrorAssignedUnder.
  ///
  /// In en, this message translates to:
  /// **'{amount} left to assign.'**
  String moneyErrorAssignedUnder(String amount);

  /// No description provided for @commonTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get commonTakePhoto;

  /// No description provided for @commonChooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get commonChooseFromGallery;

  /// No description provided for @moneySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the expense. {error}'**
  String moneySaveFailed(String error);

  /// No description provided for @moneyNewExpense.
  ///
  /// In en, this message translates to:
  /// **'New expense'**
  String get moneyNewExpense;

  /// No description provided for @moneyHeaderSplit.
  ///
  /// In en, this message translates to:
  /// **'SPLIT'**
  String get moneyHeaderSplit;

  /// No description provided for @moneyHeaderDetails.
  ///
  /// In en, this message translates to:
  /// **'DETAILS'**
  String get moneyHeaderDetails;

  /// No description provided for @moneyWhatWasIt.
  ///
  /// In en, this message translates to:
  /// **'What was it?'**
  String get moneyWhatWasIt;

  /// No description provided for @commonSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get commonSaveChanges;

  /// No description provided for @moneyAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get moneyAddExpense;

  /// No description provided for @moneyNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get moneyNoCategory;

  /// No description provided for @moneyPayersAddUp.
  ///
  /// In en, this message translates to:
  /// **'Payers add up.'**
  String get moneyPayersAddUp;

  /// No description provided for @moneyAmountOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{amount} of {total}'**
  String moneyAmountOfTotal(String amount, String total);

  /// No description provided for @moneySeveralPaid.
  ///
  /// In en, this message translates to:
  /// **'Several people paid'**
  String get moneySeveralPaid;

  /// No description provided for @moneyPaysShare.
  ///
  /// In en, this message translates to:
  /// **'pays {amount}'**
  String moneyPaysShare(String amount);

  /// No description provided for @moneyAttachPhoto.
  ///
  /// In en, this message translates to:
  /// **'Attach a photo or receipt'**
  String get moneyAttachPhoto;

  /// No description provided for @commonReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get commonReplace;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsPreferences;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default ({language})'**
  String settingsLanguageSystem(String language);

  /// No description provided for @swipeToPlan.
  ///
  /// In en, this message translates to:
  /// **'Swipe to Plan'**
  String get swipeToPlan;

  /// No description provided for @settingsSwipeToPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Offer group recipe votes on the recipe page. A vote you\'re already part of stays visible either way.'**
  String get settingsSwipeToPlanHint;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsAiFeatures.
  ///
  /// In en, this message translates to:
  /// **'AI features'**
  String get settingsAiFeatures;

  /// No description provided for @settingsMealPlanner.
  ///
  /// In en, this message translates to:
  /// **'Smart meal planner'**
  String get settingsMealPlanner;

  /// No description provided for @settingsMealPlannerHint.
  ///
  /// In en, this message translates to:
  /// **'Show the AI meal-planning entry points on the recipe page'**
  String get settingsMealPlannerHint;

  /// No description provided for @settingsAiSearch.
  ///
  /// In en, this message translates to:
  /// **'AI suggestions in search'**
  String get settingsAiSearch;

  /// No description provided for @settingsAiSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Show AI-generated recipe ideas while searching'**
  String get settingsAiSearchHint;

  /// No description provided for @settingsAiGeneration.
  ///
  /// In en, this message translates to:
  /// **'AI generation'**
  String get settingsAiGeneration;

  /// No description provided for @settingsAiGenerationHint.
  ///
  /// In en, this message translates to:
  /// **'Show buttons that generate or enhance content with AI'**
  String get settingsAiGenerationHint;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get settingsContact;

  /// No description provided for @settingsContactHint.
  ///
  /// In en, this message translates to:
  /// **'Feedback, bug reports or feature requests'**
  String get settingsContactHint;

  /// No description provided for @settingsWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get settingsWebsite;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacy;

  /// No description provided for @settingsTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms & Conditions'**
  String get settingsTerms;

  /// No description provided for @settingsAboutHint.
  ///
  /// In en, this message translates to:
  /// **'App information and licenses'**
  String get settingsAboutHint;

  /// No description provided for @notificationsTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get notificationsTurnOn;

  /// No description provided for @notificationsTurnOnHint.
  ///
  /// In en, this message translates to:
  /// **'Get notified when someone you plan with makes a change'**
  String get notificationsTurnOnHint;

  /// No description provided for @notificationsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked'**
  String get notificationsBlocked;

  /// No description provided for @notificationsBlockedIos.
  ///
  /// In en, this message translates to:
  /// **'Your device is blocking notifications for this app. Open Settings, tap Notifications and allow them.'**
  String get notificationsBlockedIos;

  /// No description provided for @notificationsBlockedAndroid.
  ///
  /// In en, this message translates to:
  /// **'Your device is blocking notifications for this app. Turn them on in the system settings.'**
  String get notificationsBlockedAndroid;

  /// No description provided for @notificationsOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get notificationsOpenSettings;

  /// No description provided for @settingsRecipeSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Recipe suggestions'**
  String get settingsRecipeSuggestions;

  /// No description provided for @settingsRecipeSuggestionsHint.
  ///
  /// In en, this message translates to:
  /// **'Show \"Suggested for you\" on the recipe page'**
  String get settingsRecipeSuggestionsHint;

  /// No description provided for @settingsSuggestionsOnTop.
  ///
  /// In en, this message translates to:
  /// **'Show suggestions at the top'**
  String get settingsSuggestionsOnTop;

  /// No description provided for @settingsSuggestionsOnTopHint.
  ///
  /// In en, this message translates to:
  /// **'Above your recipes instead of below them'**
  String get settingsSuggestionsOnTopHint;

  /// No description provided for @settingsResetSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Reset dismissed recipe suggestions'**
  String get settingsResetSuggestions;

  /// No description provided for @settingsResetSuggestionsDone.
  ///
  /// In en, this message translates to:
  /// **'Dismissed suggestions reset'**
  String get settingsResetSuggestionsDone;

  /// No description provided for @notifShoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get notifShoppingTitle;

  /// No description provided for @notifShoppingHint.
  ///
  /// In en, this message translates to:
  /// **'A summary after someone adds items or goes shopping'**
  String get notifShoppingHint;

  /// No description provided for @notifCookingPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Cooking plan'**
  String get notifCookingPlanTitle;

  /// No description provided for @notifCookingPlanHint.
  ///
  /// In en, this message translates to:
  /// **'A summary after someone plans meals'**
  String get notifCookingPlanHint;

  /// No description provided for @notifSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'When a meal vote starts, ends or its plan is confirmed'**
  String get notifSwipeHint;

  /// No description provided for @notifMoneyTitle.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get notifMoneyTitle;

  /// No description provided for @notifMoneyHint.
  ///
  /// In en, this message translates to:
  /// **'When an expense or payment you are part of is added'**
  String get notifMoneyHint;

  /// No description provided for @notifInfoHeadline.
  ///
  /// In en, this message translates to:
  /// **'Know what changes in your group'**
  String get notifInfoHeadline;

  /// No description provided for @notifInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Get a notification when someone adds an expense you are part of or starts a meal vote. Choose below what you want to hear about. You can change this any time in Settings.'**
  String get notifInfoBody;

  /// No description provided for @notifInfoDeniedIos.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for this app. Open Settings, tap Notifications and allow them, then come back here.'**
  String get notifInfoDeniedIos;

  /// No description provided for @notifInfoDeniedAndroid.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for this app. Turn them on in your device settings, then come back here.'**
  String get notifInfoDeniedAndroid;

  /// No description provided for @dietVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get dietVegetarian;

  /// No description provided for @dietVegan.
  ///
  /// In en, this message translates to:
  /// **'Vegan'**
  String get dietVegan;

  /// No description provided for @dietPescatarian.
  ///
  /// In en, this message translates to:
  /// **'Pescatarian'**
  String get dietPescatarian;

  /// No description provided for @dietGlutenFree.
  ///
  /// In en, this message translates to:
  /// **'Gluten-free'**
  String get dietGlutenFree;

  /// No description provided for @dietLactoseFree.
  ///
  /// In en, this message translates to:
  /// **'Lactose-free'**
  String get dietLactoseFree;

  /// No description provided for @dietNutFree.
  ///
  /// In en, this message translates to:
  /// **'Nut-free'**
  String get dietNutFree;

  /// No description provided for @dietHalal.
  ///
  /// In en, this message translates to:
  /// **'Halal'**
  String get dietHalal;

  /// No description provided for @dietKosher.
  ///
  /// In en, this message translates to:
  /// **'Kosher'**
  String get dietKosher;

  /// No description provided for @dietJain.
  ///
  /// In en, this message translates to:
  /// **'Jain'**
  String get dietJain;

  /// No description provided for @dietLowCarb.
  ///
  /// In en, this message translates to:
  /// **'Low-carb'**
  String get dietLowCarb;

  /// No description provided for @dietCustomInfo.
  ///
  /// In en, this message translates to:
  /// **'Custom entries aren\'t considered for suggestions, but are used when generating recipes.'**
  String get dietCustomInfo;

  /// No description provided for @dietCustomHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. \"no shellfish\", \"avoids cilantro\"…'**
  String get dietCustomHint;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @dietTitle.
  ///
  /// In en, this message translates to:
  /// **'Dietary preferences'**
  String get dietTitle;

  /// No description provided for @profileNameUpdated.
  ///
  /// In en, this message translates to:
  /// **'Name updated'**
  String get profileNameUpdated;

  /// No description provided for @profileNameFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update your name.'**
  String get profileNameFailed;

  /// No description provided for @profileAccountSecured.
  ///
  /// In en, this message translates to:
  /// **'Account secured. You can now sign in anywhere.'**
  String get profileAccountSecured;

  /// No description provided for @profileUnlockAi.
  ///
  /// In en, this message translates to:
  /// **'Unlock AI features'**
  String get profileUnlockAi;

  /// No description provided for @profileUnlockAiBody.
  ///
  /// In en, this message translates to:
  /// **'AI features are available on full accounts. Add an email and password to unlock them. Your groups and recipes stay exactly as they are.'**
  String get profileUnlockAiBody;

  /// No description provided for @commonNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get commonNotNow;

  /// No description provided for @profileAddEmailPassword.
  ///
  /// In en, this message translates to:
  /// **'Add email & password'**
  String get profileAddEmailPassword;

  /// No description provided for @profileLogOutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get profileLogOutQuestion;

  /// No description provided for @profileLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get profileLogOut;

  /// No description provided for @profileDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get profileDeleteQuestion;

  /// No description provided for @profileDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This happens immediately and cannot be undone. The following will be permanently deleted:'**
  String get profileDeleteBody;

  /// No description provided for @profileDeleteData.
  ///
  /// In en, this message translates to:
  /// **'All data of your account'**
  String get profileDeleteData;

  /// No description provided for @profileDeleteGroups.
  ///
  /// In en, this message translates to:
  /// **'All groups where you are the last member'**
  String get profileDeleteGroups;

  /// No description provided for @profileDeleteRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes you created in groups with other members'**
  String get profileDeleteRecipes;

  /// No description provided for @profileKeepAccount.
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get profileKeepAccount;

  /// No description provided for @profileDeleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get profileDeleteForever;

  /// No description provided for @profileDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete your account.'**
  String get profileDeleteFailed;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileNameHeader.
  ///
  /// In en, this message translates to:
  /// **'The name other members of your groups see'**
  String get profileNameHeader;

  /// No description provided for @profileNameTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least 3 characters'**
  String get profileNameTooShort;

  /// No description provided for @profileAiPlan.
  ///
  /// In en, this message translates to:
  /// **'AI plan'**
  String get profileAiPlan;

  /// No description provided for @profileAiNeedsAccount.
  ///
  /// In en, this message translates to:
  /// **'Add an email & password to use AI'**
  String get profileAiNeedsAccount;

  /// No description provided for @profileAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get profileAccount;

  /// No description provided for @profileGuestAccount.
  ///
  /// In en, this message translates to:
  /// **'You\'re using a guest account'**
  String get profileGuestAccount;

  /// No description provided for @profileGuestAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Add an email and password so you can sign in on other devices and never lose your groups and recipes.'**
  String get profileGuestAccountBody;

  /// No description provided for @profileEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get profileEmail;

  /// No description provided for @profileSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get profileSignedIn;

  /// No description provided for @profileDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get profileDeleteAccount;

  /// No description provided for @authRestartApp.
  ///
  /// In en, this message translates to:
  /// **'Please restart the app and try again.'**
  String get authRestartApp;

  /// No description provided for @authEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get authEmailInUse;

  /// No description provided for @authWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'That password is too weak.'**
  String get authWeakPassword;

  /// No description provided for @authInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get authInvalidEmail;

  /// No description provided for @authOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re not connected to the internet.'**
  String get authOffline;

  /// No description provided for @profileAddEmailFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add your email. Please try again.'**
  String get profileAddEmailFailed;

  /// No description provided for @authUnknownError.
  ///
  /// In en, this message translates to:
  /// **'An unknown error occurred.'**
  String get authUnknownError;

  /// No description provided for @profileUpgradeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your same account and data:\nJust add a way to sign back in.'**
  String get profileUpgradeSubtitle;

  /// No description provided for @aiUsageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load usage data: {error}'**
  String aiUsageLoadFailed(String error);

  /// No description provided for @aiUsageTitle.
  ///
  /// In en, this message translates to:
  /// **'AI usage'**
  String get aiUsageTitle;

  /// No description provided for @aiUsageByModel.
  ///
  /// In en, this message translates to:
  /// **'By model'**
  String get aiUsageByModel;

  /// No description provided for @aiUsageByFunction.
  ///
  /// In en, this message translates to:
  /// **'By function'**
  String get aiUsageByFunction;

  /// No description provided for @aiUsageByOperation.
  ///
  /// In en, this message translates to:
  /// **'By operation'**
  String get aiUsageByOperation;

  /// No description provided for @aiUsageByUser.
  ///
  /// In en, this message translates to:
  /// **'By user'**
  String get aiUsageByUser;

  /// No description provided for @aiUsageEstimatedCost.
  ///
  /// In en, this message translates to:
  /// **'Estimated cost'**
  String get aiUsageEstimatedCost;

  /// No description provided for @aiUsageStats.
  ///
  /// In en, this message translates to:
  /// **'{calls} calls · {tokensIn} in · {tokensOut} out · {images} images'**
  String aiUsageStats(num calls, String tokensIn, String tokensOut, num images);

  /// No description provided for @aiUsageUnknownUser.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get aiUsageUnknownUser;

  /// No description provided for @inviteShareRecipes.
  ///
  /// In en, this message translates to:
  /// **'View my recipes on Together Planner: {link}'**
  String inviteShareRecipes(String link);

  /// No description provided for @inviteShareGroup.
  ///
  /// In en, this message translates to:
  /// **'Join my group on Together Planner: {link}'**
  String inviteShareGroup(String link);

  /// No description provided for @inviteShareSubject.
  ///
  /// In en, this message translates to:
  /// **'Together Planner invite'**
  String get inviteShareSubject;

  /// No description provided for @inviteCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the invite link.'**
  String get inviteCreateFailed;

  /// No description provided for @inviteAs.
  ///
  /// In en, this message translates to:
  /// **'Invite as'**
  String get inviteAs;

  /// No description provided for @groupMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get groupMembers;

  /// No description provided for @inviteMembersHint.
  ///
  /// In en, this message translates to:
  /// **'Full access to all group features'**
  String get inviteMembersHint;

  /// No description provided for @groupRecipeViewers.
  ///
  /// In en, this message translates to:
  /// **'Recipe viewers'**
  String get groupRecipeViewers;

  /// No description provided for @inviteRecipeViewersHint.
  ///
  /// In en, this message translates to:
  /// **'Can view and copy recipes only'**
  String get inviteRecipeViewersHint;

  /// No description provided for @groupKeepOneFeature.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one feature enabled.'**
  String get groupKeepOneFeature;

  /// No description provided for @groupCurrency.
  ///
  /// In en, this message translates to:
  /// **'Group currency'**
  String get groupCurrency;

  /// No description provided for @groupChangeCurrencyQuestion.
  ///
  /// In en, this message translates to:
  /// **'Change the currency?'**
  String get groupChangeCurrencyQuestion;

  /// No description provided for @groupChangeCurrencyBody.
  ///
  /// In en, this message translates to:
  /// **'Existing amounts are not converted. They will simply be shown in {currency} from now on.'**
  String groupChangeCurrencyBody(String currency);

  /// No description provided for @groupChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get groupChange;

  /// No description provided for @groupCurrencyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the currency.'**
  String get groupCurrencyFailed;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupName;

  /// No description provided for @groupOnlyAdmin.
  ///
  /// In en, this message translates to:
  /// **'You are the only admin. Make someone else an admin before leaving.'**
  String get groupOnlyAdmin;

  /// No description provided for @groupLeaveQuestion.
  ///
  /// In en, this message translates to:
  /// **'Leave group?'**
  String get groupLeaveQuestion;

  /// No description provided for @groupLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'You can rejoin later with an invite link.'**
  String get groupLeaveBody;

  /// No description provided for @groupDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete group?'**
  String get groupDeleteQuestion;

  /// No description provided for @groupDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes the group and all its data for everyone.'**
  String get groupDeleteBody;

  /// No description provided for @groupDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the group.'**
  String get groupDeleteFailed;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @groupSettings.
  ///
  /// In en, this message translates to:
  /// **'Group settings'**
  String get groupSettings;

  /// No description provided for @groupLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get groupLeave;

  /// No description provided for @groupDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get groupDelete;

  /// No description provided for @groupComingSoon.
  ///
  /// In en, this message translates to:
  /// **'coming soon'**
  String get groupComingSoon;

  /// No description provided for @groupSetDefaultPage.
  ///
  /// In en, this message translates to:
  /// **'Set as default page'**
  String get groupSetDefaultPage;

  /// No description provided for @groupFeatures.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get groupFeatures;

  /// No description provided for @groupOnlyAdminsFeatures.
  ///
  /// In en, this message translates to:
  /// **'Only admins can change features in this group.'**
  String get groupOnlyAdminsFeatures;

  /// No description provided for @groupCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get groupCurrencyTitle;

  /// No description provided for @groupOnlyAdminsCurrency.
  ///
  /// In en, this message translates to:
  /// **'Only admins can change the currency.'**
  String get groupOnlyAdminsCurrency;

  /// No description provided for @groupPermissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get groupPermissions;

  /// No description provided for @groupMembersCanEditFeatures.
  ///
  /// In en, this message translates to:
  /// **'Members can change features'**
  String get groupMembersCanEditFeatures;

  /// No description provided for @groupMembersCanInvite.
  ///
  /// In en, this message translates to:
  /// **'Members can create invite links'**
  String get groupMembersCanInvite;

  /// No description provided for @groupMembersCanDeleteRecipes.
  ///
  /// In en, this message translates to:
  /// **'Members can delete recipes'**
  String get groupMembersCanDeleteRecipes;

  /// No description provided for @groupMembersCanEditExpenses.
  ///
  /// In en, this message translates to:
  /// **'Members can edit and delete all expenses'**
  String get groupMembersCanEditExpenses;

  /// No description provided for @groupInviteLinks.
  ///
  /// In en, this message translates to:
  /// **'Invite links'**
  String get groupInviteLinks;

  /// No description provided for @groupCreateInvite.
  ///
  /// In en, this message translates to:
  /// **'Create invite link'**
  String get groupCreateInvite;

  /// No description provided for @groupNoInvites.
  ///
  /// In en, this message translates to:
  /// **'No active invite links.'**
  String get groupNoInvites;

  /// No description provided for @groupInviteExpires.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Expires in 1 day} other{Expires in {days} days}}'**
  String groupInviteExpires(int days);

  /// No description provided for @groupRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get groupRevoke;

  /// No description provided for @groupJoinedViaLink.
  ///
  /// In en, this message translates to:
  /// **'Joined via this link ({count})'**
  String groupJoinedViaLink(int count);

  /// No description provided for @groupRemoveAll.
  ///
  /// In en, this message translates to:
  /// **'Remove all'**
  String get groupRemoveAll;

  /// No description provided for @groupCanViewRecipes.
  ///
  /// In en, this message translates to:
  /// **'Can view recipes'**
  String get groupCanViewRecipes;

  /// No description provided for @groupMakeFullMember.
  ///
  /// In en, this message translates to:
  /// **'Make full member'**
  String get groupMakeFullMember;

  /// No description provided for @groupMakeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get groupMakeAdmin;

  /// No description provided for @groupRemoveFromGroup.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get groupRemoveFromGroup;

  /// No description provided for @groupRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get groupRoleAdmin;

  /// No description provided for @groupRoleMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get groupRoleMember;

  /// No description provided for @groupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your groups'**
  String get groupsTitle;

  /// No description provided for @groupsNew.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupsNew;

  /// No description provided for @groupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'You are not a member of any groups yet.'**
  String get groupsEmpty;

  /// No description provided for @groupFallbackName.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get groupFallbackName;

  /// No description provided for @groupsCopyRecipes.
  ///
  /// In en, this message translates to:
  /// **'Copy recipes'**
  String get groupsCopyRecipes;

  /// No description provided for @groupsShareInvite.
  ///
  /// In en, this message translates to:
  /// **'Share invite'**
  String get groupsShareInvite;

  /// No description provided for @groupsIngredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get groupsIngredients;

  /// No description provided for @groupsPublicRecipes.
  ///
  /// In en, this message translates to:
  /// **'Public recipes'**
  String get groupsPublicRecipes;

  /// No description provided for @groupsAppSettings.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get groupsAppSettings;

  /// No description provided for @groupsViewerGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups you can view recipes from'**
  String get groupsViewerGroups;

  /// No description provided for @groupCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the group: {error}'**
  String groupCreateFailed(String error);

  /// No description provided for @groupCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new group'**
  String get groupCreateTitle;

  /// No description provided for @groupCreateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'With different friends, your family or anyone else.'**
  String get groupCreateSubtitle;

  /// No description provided for @groupCreateFeatures.
  ///
  /// In en, this message translates to:
  /// **'What would you like to use?'**
  String get groupCreateFeatures;

  /// No description provided for @groupCreateButton.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get groupCreateButton;

  /// No description provided for @joinOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong opening this invite.'**
  String get joinOpenFailed;

  /// No description provided for @joinFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not join the group.'**
  String get joinFailed;

  /// No description provided for @joinInviteInvalid.
  ///
  /// In en, this message translates to:
  /// **'This invite link is invalid.'**
  String get joinInviteInvalid;

  /// No description provided for @joinInviteExpired.
  ///
  /// In en, this message translates to:
  /// **'This invite link has expired.'**
  String get joinInviteExpired;

  /// No description provided for @joinGroup.
  ///
  /// In en, this message translates to:
  /// **'Join group'**
  String get joinGroup;

  /// No description provided for @joinInvitedTo.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been invited to join'**
  String get joinInvitedTo;

  /// No description provided for @joinMembersCount.
  ///
  /// In en, this message translates to:
  /// **'Members ({count})'**
  String joinMembersCount(int count);

  /// No description provided for @joinAdminTag.
  ///
  /// In en, this message translates to:
  /// **'admin'**
  String get joinAdminTag;

  /// No description provided for @joinOpenGroup.
  ///
  /// In en, this message translates to:
  /// **'Open group'**
  String get joinOpenGroup;

  /// No description provided for @joinInvitedToRecipes.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been invited to view recipes from'**
  String get joinInvitedToRecipes;

  /// No description provided for @joinOpenRecipes.
  ///
  /// In en, this message translates to:
  /// **'Open recipes'**
  String get joinOpenRecipes;

  /// No description provided for @joinViewRecipes.
  ///
  /// In en, this message translates to:
  /// **'View recipes'**
  String get joinViewRecipes;

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonTryAgain;

  /// No description provided for @featureShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Shopping List'**
  String get featureShoppingList;

  /// No description provided for @featureRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get featureRecipes;

  /// No description provided for @featureTodos.
  ///
  /// In en, this message translates to:
  /// **'To-Do\'s'**
  String get featureTodos;

  /// No description provided for @featureMoney.
  ///
  /// In en, this message translates to:
  /// **'Money Splitting'**
  String get featureMoney;

  /// No description provided for @featureShoppingListBlurb.
  ///
  /// In en, this message translates to:
  /// **'Shared lists that stay in sync for everyone.'**
  String get featureShoppingListBlurb;

  /// No description provided for @featureRecipesBlurb.
  ///
  /// In en, this message translates to:
  /// **'Collect recipes and plan meals together.'**
  String get featureRecipesBlurb;

  /// No description provided for @featureTodosBlurb.
  ///
  /// In en, this message translates to:
  /// **'Split chores and tasks with your group.'**
  String get featureTodosBlurb;

  /// No description provided for @featureMoneyBlurb.
  ///
  /// In en, this message translates to:
  /// **'Track and split shared expenses.'**
  String get featureMoneyBlurb;

  /// No description provided for @onboardingDefaultGroupName.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s Group'**
  String onboardingDefaultGroupName(String name);

  /// No description provided for @authEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get authEnterPassword;

  /// No description provided for @authUserNotFound.
  ///
  /// In en, this message translates to:
  /// **'No account found with this email address.'**
  String get authUserNotFound;

  /// No description provided for @authWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong email address or password.'**
  String get authWrongPassword;

  /// No description provided for @authInvalidEmailShort.
  ///
  /// In en, this message translates to:
  /// **'Invalid email address.'**
  String get authInvalidEmailShort;

  /// No description provided for @authUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled.'**
  String get authUserDisabled;

  /// No description provided for @authTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please try again later.'**
  String get authTooManyRequests;

  /// No description provided for @authSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Please try again.'**
  String get authSignInFailed;

  /// No description provided for @onboardingInviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite link copied'**
  String get onboardingInviteCopied;

  /// No description provided for @onboardingAlmostThere.
  ///
  /// In en, this message translates to:
  /// **'Almost there!'**
  String get onboardingAlmostThere;

  /// No description provided for @onboardingJoinInfo.
  ///
  /// In en, this message translates to:
  /// **'To join a group, one of your friends has to invite you. Ask them to send you an invite link, then open it to join their group.'**
  String get onboardingJoinInfo;

  /// No description provided for @commonGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get commonGotIt;

  /// No description provided for @authAnonymousDisabled.
  ///
  /// In en, this message translates to:
  /// **'Anonymous sign-in is disabled. Please try again later.'**
  String get authAnonymousDisabled;

  /// No description provided for @authStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not get you started. Please try again.'**
  String get authStartFailed;

  /// No description provided for @authSignUpFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete sign up. Please try again.'**
  String get authSignUpFailed;

  /// No description provided for @onboardingCreateGroupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create your group. Please try again.'**
  String get onboardingCreateGroupFailed;

  /// No description provided for @authLogin.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get authLogin;

  /// No description provided for @onboardingChooseName.
  ///
  /// In en, this message translates to:
  /// **'Choose the name the others in your group will see:'**
  String get onboardingChooseName;

  /// No description provided for @onboardingNameHint.
  ///
  /// In en, this message translates to:
  /// **'The name others will see'**
  String get onboardingNameHint;

  /// No description provided for @onboardingNiceToMeetYou.
  ///
  /// In en, this message translates to:
  /// **'Nice to meet you, {name}!'**
  String onboardingNiceToMeetYou(String name);

  /// No description provided for @onboardingDietaryQuestion.
  ///
  /// In en, this message translates to:
  /// **'Any dietary preferences? (optional)'**
  String get onboardingDietaryQuestion;

  /// No description provided for @onboardingHowToStart.
  ///
  /// In en, this message translates to:
  /// **'How would you like to start?'**
  String get onboardingHowToStart;

  /// No description provided for @onboardingNewGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Start a group and invite your friends or family.'**
  String get onboardingNewGroupHint;

  /// No description provided for @onboardingJoinGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Someone already invited you? Join their group.'**
  String get onboardingJoinGroupHint;

  /// No description provided for @onboardingFirstGroup.
  ///
  /// In en, this message translates to:
  /// **'You can create more groups later, with friends, family or anyone else. Let\'s start with your first one:'**
  String get onboardingFirstGroup;

  /// No description provided for @onboardingWhichFeatures.
  ///
  /// In en, this message translates to:
  /// **'Which features would you like to use with this group?'**
  String get onboardingWhichFeatures;

  /// No description provided for @onboardingGroupReady.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is ready!'**
  String onboardingGroupReady(String name);

  /// No description provided for @onboardingInviteBody.
  ///
  /// In en, this message translates to:
  /// **'Together Planner is better with company. Invite your friends or family by sharing your group link: anyone who opens it can join and start planning with you.'**
  String get onboardingInviteBody;

  /// No description provided for @onboardingShareInvite.
  ///
  /// In en, this message translates to:
  /// **'Share invite link'**
  String get onboardingShareInvite;

  /// No description provided for @onboardingInviteLater.
  ///
  /// In en, this message translates to:
  /// **'You can create an invite link any time from your group settings.'**
  String get onboardingInviteLater;

  /// No description provided for @onboardingTermsBefore.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the '**
  String get onboardingTermsBefore;

  /// No description provided for @onboardingTermsBetween.
  ///
  /// In en, this message translates to:
  /// **' and the '**
  String get onboardingTermsBetween;

  /// No description provided for @onboardingTermsAfter.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get onboardingTermsAfter;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Let\'s plan together'**
  String get onboardingStart;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get onboardingSkip;

  /// No description provided for @onboardingSaveContinue.
  ///
  /// In en, this message translates to:
  /// **'Save & continue'**
  String get onboardingSaveContinue;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @onboardingInvitedBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been invited to a group: create an account or sign in to join.'**
  String get onboardingInvitedBanner;

  /// No description provided for @onboardingCreateToJoin.
  ///
  /// In en, this message translates to:
  /// **'Create an account to join'**
  String get onboardingCreateToJoin;

  /// No description provided for @onboardingHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get onboardingHaveAccount;

  /// No description provided for @shoppingAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {name}'**
  String shoppingAdded(String name);

  /// No description provided for @shoppingAddedAnother.
  ///
  /// In en, this message translates to:
  /// **'Added another {name}'**
  String shoppingAddedAnother(String name);

  /// No description provided for @shoppingAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add “{name}” to the list'**
  String shoppingAddFailed(String name);

  /// No description provided for @groupSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch groups faster'**
  String get groupSwitchTitle;

  /// No description provided for @groupSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'Hold the More tab, slide your finger to a group and let go to switch to it.'**
  String get groupSwitchBody;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @homeNoGroup.
  ///
  /// In en, this message translates to:
  /// **'You are not a member of any group yet. Ask someone to send you an invite link to their group or create your own below.'**
  String get homeNoGroup;

  /// No description provided for @homeProfileSettings.
  ///
  /// In en, this message translates to:
  /// **'Profile Settings'**
  String get homeProfileSettings;

  /// No description provided for @homeComingSoon.
  ///
  /// In en, this message translates to:
  /// **'{feature} coming soon'**
  String homeComingSoon(String feature);

  /// No description provided for @updateStoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the store'**
  String get updateStoreFailed;

  /// No description provided for @updateRequired.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequired;

  /// No description provided for @updateRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'This version of the app is no longer supported. Please update to continue.'**
  String get updateRequiredBody;

  /// No description provided for @updateVersions.
  ///
  /// In en, this message translates to:
  /// **'Installed {installed} · required {required}'**
  String updateVersions(String installed, String required);

  /// No description provided for @updateOpenStore.
  ///
  /// In en, this message translates to:
  /// **'Open {store}'**
  String updateOpenStore(String store);

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @dateTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get dateTomorrow;

  /// No description provided for @aiLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used all your AI generations for this month. Your limit resets at the start of next month.'**
  String get aiLimitReached;

  /// No description provided for @aiNotInPlan.
  ///
  /// In en, this message translates to:
  /// **'That AI feature isn\'t part of your current plan.'**
  String get aiNotInPlan;

  /// No description provided for @aiPlanCopyPublic.
  ///
  /// In en, this message translates to:
  /// **'Copy public recipes'**
  String get aiPlanCopyPublic;

  /// No description provided for @aiPlanSearch.
  ///
  /// In en, this message translates to:
  /// **'Search suggestions'**
  String get aiPlanSearch;

  /// No description provided for @aiPlanGeneration.
  ///
  /// In en, this message translates to:
  /// **'Recipe generation'**
  String get aiPlanGeneration;

  /// No description provided for @aiPlanPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{count}/mo'**
  String aiPlanPerMonth(int count);

  /// No description provided for @aiPlanNewInMealPlans.
  ///
  /// In en, this message translates to:
  /// **'New recipes in meal plans'**
  String get aiPlanNewInMealPlans;

  /// No description provided for @aiPlanImageGeneration.
  ///
  /// In en, this message translates to:
  /// **'Image generation'**
  String get aiPlanImageGeneration;

  /// No description provided for @aiPlanImageEnhancement.
  ///
  /// In en, this message translates to:
  /// **'Image enhancement'**
  String get aiPlanImageEnhancement;

  /// No description provided for @aiPlanPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get aiPlanPlans;

  /// No description provided for @aiPlanFootnote.
  ///
  /// In en, this message translates to:
  /// **'* If anyone in your group is on Smart or higher, the smart meal planner is unlocked for everyone in that group.'**
  String get aiPlanFootnote;

  /// No description provided for @aiPlanUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited generations, {used} used this month'**
  String aiPlanUnlimited(int used);

  /// No description provided for @aiPlanNoGeneration.
  ///
  /// In en, this message translates to:
  /// **'This plan has no AI recipe generation'**
  String get aiPlanNoGeneration;

  /// No description provided for @aiPlanRemaining.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {limit} generations left this month'**
  String aiPlanRemaining(int remaining, int limit);

  /// No description provided for @aiPlanYourPlan.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get aiPlanYourPlan;

  /// No description provided for @aiPlanFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature'**
  String get aiPlanFeature;

  /// No description provided for @shoppingEmpty1.
  ///
  /// In en, this message translates to:
  /// **'Nothing on the list.'**
  String get shoppingEmpty1;

  /// No description provided for @shoppingEmpty2.
  ///
  /// In en, this message translates to:
  /// **'The basket is echoing.'**
  String get shoppingEmpty2;

  /// No description provided for @shoppingEmpty3.
  ///
  /// In en, this message translates to:
  /// **'Not even a lemon in here.'**
  String get shoppingEmpty3;

  /// No description provided for @shoppingEmpty4.
  ///
  /// In en, this message translates to:
  /// **'Suspiciously empty.'**
  String get shoppingEmpty4;

  /// No description provided for @shoppingEmpty5.
  ///
  /// In en, this message translates to:
  /// **'A blank slate. Or a blank fridge.'**
  String get shoppingEmpty5;

  /// No description provided for @shoppingEmpty6.
  ///
  /// In en, this message translates to:
  /// **'Dinner is a rumour at this point.'**
  String get shoppingEmpty6;

  /// No description provided for @shoppingEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add something down there'**
  String get shoppingEmptyHint;

  /// No description provided for @shoppingItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get shoppingItem;

  /// No description provided for @shoppingItemRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String shoppingItemRemoved(String name);

  /// No description provided for @shoppingItemsRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count} items removed'**
  String shoppingItemsRemoved(int count);

  /// No description provided for @shoppingAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add item to shopping list'**
  String get shoppingAddHint;

  /// No description provided for @shoppingSourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Where this came from'**
  String get shoppingSourcesTitle;

  /// No description provided for @shoppingSourcesNone.
  ///
  /// In en, this message translates to:
  /// **'This item is not from any recipe.'**
  String get shoppingSourcesNone;

  /// No description provided for @shoppingAddedByYou.
  ///
  /// In en, this message translates to:
  /// **'Added by you'**
  String get shoppingAddedByYou;

  /// No description provided for @shoppingRestAddedByYou.
  ///
  /// In en, this message translates to:
  /// **'Rest added by you'**
  String get shoppingRestAddedByYou;

  /// No description provided for @shoppingAddedBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {name}'**
  String shoppingAddedBy(String name);

  /// No description provided for @shoppingRestAddedBy.
  ///
  /// In en, this message translates to:
  /// **'Rest added by {name}'**
  String shoppingRestAddedBy(String name);

  /// No description provided for @shoppingItemName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get shoppingItemName;

  /// No description provided for @shoppingItemDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get shoppingItemDescription;

  /// No description provided for @shoppingItemAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get shoppingItemAmount;

  /// No description provided for @ingredientAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add item…'**
  String get ingredientAddHint;

  /// No description provided for @ingredientAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Error adding item'**
  String get ingredientAddFailed;

  /// No description provided for @ingredientLastDone.
  ///
  /// In en, this message translates to:
  /// **'Last marked done'**
  String get ingredientLastDone;

  /// No description provided for @ingredientStartTyping.
  ///
  /// In en, this message translates to:
  /// **'Start typing to add an item.'**
  String get ingredientStartTyping;

  /// No description provided for @adminDeleteIngredientQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete ingredient?'**
  String get adminDeleteIngredientQuestion;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String commonError(String error);

  /// No description provided for @adminIconRegenerating.
  ///
  /// In en, this message translates to:
  /// **'Icon regenerating…'**
  String get adminIconRegenerating;

  /// No description provided for @adminBackfillQuestion.
  ///
  /// In en, this message translates to:
  /// **'Backfill \"suggest\"?'**
  String get adminBackfillQuestion;

  /// No description provided for @adminBackfillBody.
  ///
  /// In en, this message translates to:
  /// **'Classifies every ingredient that has no suggest flag yet via the AI, in batches. Values you set by hand are never overwritten. Costs tokens.'**
  String get adminBackfillBody;

  /// No description provided for @adminRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get adminRun;

  /// No description provided for @adminBackfilling.
  ///
  /// In en, this message translates to:
  /// **'Backfilling…'**
  String get adminBackfilling;

  /// No description provided for @adminBackfillResult.
  ///
  /// In en, this message translates to:
  /// **'Updated {updated}, {remaining} left'**
  String adminBackfillResult(String updated, String remaining);

  /// No description provided for @adminBackfill.
  ///
  /// In en, this message translates to:
  /// **'Backfill \"suggest\"'**
  String get adminBackfill;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @commonSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get commonSaved;

  /// No description provided for @adminEditIngredient.
  ///
  /// In en, this message translates to:
  /// **'Edit ingredient'**
  String get adminEditIngredient;

  /// No description provided for @adminNameIn.
  ///
  /// In en, this message translates to:
  /// **'Name ({language})'**
  String adminNameIn(String language);

  /// No description provided for @adminSynonymsIn.
  ///
  /// In en, this message translates to:
  /// **'Synonyms ({language})'**
  String adminSynonymsIn(String language);

  /// No description provided for @adminDefaultUnit.
  ///
  /// In en, this message translates to:
  /// **'Default unit'**
  String get adminDefaultUnit;

  /// No description provided for @adminSuggestWhileTyping.
  ///
  /// In en, this message translates to:
  /// **'Suggest while typing'**
  String get adminSuggestWhileTyping;

  /// No description provided for @adminSuggestWhileTypingHint.
  ///
  /// In en, this message translates to:
  /// **'On for anything a supermarket or drugstore sells. Off for things you never put in a grocery basket (fridge, bowl, clothing); those are still found when the name is typed out in full.'**
  String get adminSuggestWhileTypingHint;

  /// No description provided for @adminRegenerateIcon.
  ///
  /// In en, this message translates to:
  /// **'Regenerate icon'**
  String get adminRegenerateIcon;

  /// No description provided for @recipeUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed recipe'**
  String get recipeUnnamed;

  /// No description provided for @recipeReadingLink.
  ///
  /// In en, this message translates to:
  /// **'Reading link…'**
  String get recipeReadingLink;

  /// No description provided for @swipeYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn to swipe'**
  String get swipeYourTurn;

  /// No description provided for @swipeWaitingFor.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Waiting for 1 other} other{Waiting for {count} others}}'**
  String swipeWaitingFor(int count);

  /// No description provided for @swipeResultsIn.
  ///
  /// In en, this message translates to:
  /// **'Results are in'**
  String get swipeResultsIn;

  /// No description provided for @mealPlannerTileLabel.
  ///
  /// In en, this message translates to:
  /// **'Smart Meal\nPlanner'**
  String get mealPlannerTileLabel;

  /// No description provided for @durationMin.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMin(int minutes);

  /// No description provided for @swipeLoveIt.
  ///
  /// In en, this message translates to:
  /// **'Love it'**
  String get swipeLoveIt;

  /// No description provided for @swipeYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get swipeYes;

  /// No description provided for @swipeNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get swipeNo;

  /// No description provided for @recipeAddToShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Add to shopping list'**
  String get recipeAddToShoppingList;

  /// No description provided for @commonSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get commonSkip;

  /// No description provided for @recipeNoSteps.
  ///
  /// In en, this message translates to:
  /// **'No steps available.'**
  String get recipeNoSteps;

  /// No description provided for @recipeGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating recipe…'**
  String get recipeGenerating;

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String durationMinutesShort(int minutes);

  /// No description provided for @recipeCreateEnterText.
  ///
  /// In en, this message translates to:
  /// **'Please enter some text'**
  String get recipeCreateEnterText;

  /// No description provided for @recipeCreateTooShort.
  ///
  /// In en, this message translates to:
  /// **'Please enter at least 3 characters'**
  String get recipeCreateTooShort;

  /// No description provided for @recipeNew.
  ///
  /// In en, this message translates to:
  /// **'New recipe'**
  String get recipeNew;

  /// No description provided for @recipeCreateFieldAi.
  ///
  /// In en, this message translates to:
  /// **'Name, idea or link'**
  String get recipeCreateFieldAi;

  /// No description provided for @recipeCreateHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Grandma\'s lasagna'**
  String get recipeCreateHint;

  /// No description provided for @recipeCreateHintAi.
  ///
  /// In en, this message translates to:
  /// **'e.g. Grandma\'s lasagna or a link'**
  String get recipeCreateHintAi;

  /// No description provided for @aiLimitReachedShort.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used all your AI generations for this month.'**
  String get aiLimitReachedShort;

  /// No description provided for @recipeCreateFromWebsite.
  ///
  /// In en, this message translates to:
  /// **'Create recipe from website'**
  String get recipeCreateFromWebsite;

  /// No description provided for @recipeCreateEmpty.
  ///
  /// In en, this message translates to:
  /// **'Create empty recipe'**
  String get recipeCreateEmpty;

  /// No description provided for @recipeCreateWithAi.
  ///
  /// In en, this message translates to:
  /// **'Create with AI'**
  String get recipeCreateWithAi;

  /// No description provided for @recipeGenerateNeedsName.
  ///
  /// In en, this message translates to:
  /// **'Give the recipe a name first'**
  String get recipeGenerateNeedsName;

  /// No description provided for @recipeGenerateFromNameHint.
  ///
  /// In en, this message translates to:
  /// **'Writes ingredients, steps and a picture to go with the name.'**
  String get recipeGenerateFromNameHint;

  /// No description provided for @recipeAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add recipe'**
  String get recipeAddButton;

  /// No description provided for @recipeAddFromLink.
  ///
  /// In en, this message translates to:
  /// **'Create from link'**
  String get recipeAddFromLink;

  /// No description provided for @recipeCreateFromPhotos.
  ///
  /// In en, this message translates to:
  /// **'Create from photos'**
  String get recipeCreateFromPhotos;

  /// No description provided for @swipeDragHere.
  ///
  /// In en, this message translates to:
  /// **'Drag a recipe here'**
  String get swipeDragHere;

  /// No description provided for @swipeNothingPlanned.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned'**
  String get swipeNothingPlanned;

  /// No description provided for @swipeLoved.
  ///
  /// In en, this message translates to:
  /// **'{name} loved this'**
  String swipeLoved(String name);

  /// No description provided for @swipeLiked.
  ///
  /// In en, this message translates to:
  /// **'{name} liked this'**
  String swipeLiked(String name);

  /// No description provided for @recipeSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get recipeSuggestions;

  /// No description provided for @recipesEmptyPlusContinued.
  ///
  /// In en, this message translates to:
  /// **'tap + for your own'**
  String get recipesEmptyPlusContinued;

  /// No description provided for @recipesEmptyPlus.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add your own recipe'**
  String get recipesEmptyPlus;

  /// No description provided for @recipesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Looks so empty here!'**
  String get recipesEmptyTitle;

  /// No description provided for @recipesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'This group has no recipes yet.'**
  String get recipesEmptyBody;

  /// No description provided for @recipesEmptyTryPlanner.
  ///
  /// In en, this message translates to:
  /// **'Try the Smart Meal Planner above'**
  String get recipesEmptyTryPlanner;

  /// No description provided for @recipesEmptyCopyContinued.
  ///
  /// In en, this message translates to:
  /// **'copy recipes from another group'**
  String get recipesEmptyCopyContinued;

  /// No description provided for @recipesEmptyCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy recipes from another group'**
  String get recipesEmptyCopy;

  /// No description provided for @recipesEmptyShare.
  ///
  /// In en, this message translates to:
  /// **'or share a link, image, or video from social media\nto the app.'**
  String get recipesEmptyShare;

  /// No description provided for @recipesShareTip.
  ///
  /// In en, this message translates to:
  /// **'Did you know? You can also add recipes by tapping Share on a website, image or social media video and choosing Together Planner.'**
  String get recipesShareTip;

  /// No description provided for @recipeDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this recipe.'**
  String get recipeDeleteFailed;

  /// No description provided for @recipeDeleteNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Only the group admin and the person who added this recipe can delete it. The admin can change this in the group settings.'**
  String get recipeDeleteNotAllowed;

  /// No description provided for @recipeSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this recipe.'**
  String get recipeSaveFailed;

  /// No description provided for @recipeGenerateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate this recipe.'**
  String get recipeGenerateFailed;

  /// No description provided for @recipeAdoptFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not adopt this recipe.'**
  String get recipeAdoptFailed;

  /// No description provided for @recipePhotosCapped.
  ///
  /// In en, this message translates to:
  /// **'Only the first {count} photos are used.'**
  String recipePhotosCapped(int count);

  /// No description provided for @mealPlanShoppingFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the shopping list.'**
  String get mealPlanShoppingFailed;

  /// No description provided for @mealPlanShoppingNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing to add. These recipes have no ingredients.'**
  String get mealPlanShoppingNothing;

  /// No description provided for @recipeServings.
  ///
  /// In en, this message translates to:
  /// **'Servings'**
  String get recipeServings;

  /// No description provided for @recipeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search recipes'**
  String get recipeSearchHint;

  /// No description provided for @sharedSelectGroupFirst.
  ///
  /// In en, this message translates to:
  /// **'Select or create your own group first.'**
  String get sharedSelectGroupFirst;

  /// No description provided for @sharedUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update this recipe.'**
  String get sharedUpdateFailed;

  /// No description provided for @sharedLeaveQuestion.
  ///
  /// In en, this message translates to:
  /// **'Stop viewing recipes?'**
  String get sharedLeaveQuestion;

  /// No description provided for @sharedLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'You can be invited again later.'**
  String get sharedLeaveBody;

  /// No description provided for @sharedLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get sharedLeave;

  /// No description provided for @sharedNoRecipes.
  ///
  /// In en, this message translates to:
  /// **'No recipes to show yet.'**
  String get sharedNoRecipes;

  /// No description provided for @sharedNoDestGroup.
  ///
  /// In en, this message translates to:
  /// **'No group available to copy to.'**
  String get sharedNoDestGroup;

  /// No description provided for @recipeRejectedInappropriate.
  ///
  /// In en, this message translates to:
  /// **'This request can\'t be turned into a recipe.'**
  String get recipeRejectedInappropriate;

  /// No description provided for @recipeRejectedNotRecipe.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t look like a dish or recipe. Try a dish name, ingredient or a recipe photo or link.'**
  String get recipeRejectedNotRecipe;

  /// No description provided for @recipeGenerationUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Could not finish generating this recipe.'**
  String get recipeGenerationUnfinished;

  /// No description provided for @recipeAddIngredientHint.
  ///
  /// In en, this message translates to:
  /// **'Add ingredient…'**
  String get recipeAddIngredientHint;

  /// No description provided for @recipeEnhanceImageFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not enhance the image.'**
  String get recipeEnhanceImageFailed;

  /// No description provided for @recipeRotateImageFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not rotate the image.'**
  String get recipeRotateImageFailed;

  /// No description provided for @recipeGenerateImageFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate an image.'**
  String get recipeGenerateImageFailed;

  /// No description provided for @recipeGenerateIngredientsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate ingredients.'**
  String get recipeGenerateIngredientsFailed;

  /// No description provided for @recipeGenerateStepsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate steps.'**
  String get recipeGenerateStepsFailed;

  /// No description provided for @recipeShareText.
  ///
  /// In en, this message translates to:
  /// **'Check out this recipe on Together Planner: {link}'**
  String recipeShareText(String link);

  /// No description provided for @recipeShareTextNamed.
  ///
  /// In en, this message translates to:
  /// **'Check out \"{name}\" on Together Planner: {link}'**
  String recipeShareTextNamed(String name, String link);

  /// No description provided for @recipeShareSubject.
  ///
  /// In en, this message translates to:
  /// **'Together Planner recipe'**
  String get recipeShareSubject;

  /// No description provided for @recipeShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not share this recipe.'**
  String get recipeShareFailed;

  /// No description provided for @recipeViewerEduTitle.
  ///
  /// In en, this message translates to:
  /// **'Share all your recipes at once'**
  String get recipeViewerEduTitle;

  /// No description provided for @recipeViewerEduBody.
  ///
  /// In en, this message translates to:
  /// **'Sharing lots of recipes one by one? You can invite someone as a recipe viewer instead. They can browse every recipe in this group and save any of them to their own recipes.'**
  String get recipeViewerEduBody;

  /// No description provided for @recipeViewerEduInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite a viewer'**
  String get recipeViewerEduInvite;

  /// No description provided for @recipeSaveToGroup.
  ///
  /// In en, this message translates to:
  /// **'Save to recipes in {group}'**
  String recipeSaveToGroup(String group);

  /// No description provided for @recipeSaveToOwn.
  ///
  /// In en, this message translates to:
  /// **'Save in own recipes'**
  String get recipeSaveToOwn;

  /// No description provided for @recipeShare.
  ///
  /// In en, this message translates to:
  /// **'Share recipe'**
  String get recipeShare;

  /// No description provided for @recipeDeletePublicTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete public recipe'**
  String get recipeDeletePublicTitle;

  /// No description provided for @recipeDeletePublicBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this public recipe? This action cannot be undone.'**
  String get recipeDeletePublicBody;

  /// No description provided for @recipeDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete recipe'**
  String get recipeDeleteTitle;

  /// No description provided for @recipeDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this recipe? This action cannot be undone.'**
  String get recipeDeleteBody;

  /// No description provided for @recipeNameHint.
  ///
  /// In en, this message translates to:
  /// **'Recipe name'**
  String get recipeNameHint;

  /// No description provided for @recipeTagsHint.
  ///
  /// In en, this message translates to:
  /// **'#tag1 #tag2…'**
  String get recipeTagsHint;

  /// No description provided for @recipeGenerateWithAi.
  ///
  /// In en, this message translates to:
  /// **'Generate with AI'**
  String get recipeGenerateWithAi;

  /// No description provided for @recipeClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get recipeClearAll;

  /// No description provided for @recipeScaleTo.
  ///
  /// In en, this message translates to:
  /// **'Scale amounts to {servings} servings'**
  String recipeScaleTo(String servings);

  /// No description provided for @recipeServingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{servings} serving} other{{servings} servings}}'**
  String recipeServingsCount(num count, String servings);

  /// No description provided for @recipeAddIngredient.
  ///
  /// In en, this message translates to:
  /// **'Add ingredient'**
  String get recipeAddIngredient;

  /// No description provided for @recipeSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get recipeSteps;

  /// No description provided for @recipeAddStep.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get recipeAddStep;

  /// No description provided for @recipeEnhanceWithAi.
  ///
  /// In en, this message translates to:
  /// **'Enhance with AI'**
  String get recipeEnhanceWithAi;

  /// No description provided for @recipeRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get recipeRotate;

  /// No description provided for @recipePrepNoteHint.
  ///
  /// In en, this message translates to:
  /// **'preparation note…'**
  String get recipePrepNoteHint;

  /// No description provided for @recipeAiBadge.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get recipeAiBadge;

  /// No description provided for @styleQuickEasy.
  ///
  /// In en, this message translates to:
  /// **'Quick & Easy'**
  String get styleQuickEasy;

  /// No description provided for @styleHighProtein.
  ///
  /// In en, this message translates to:
  /// **'High Protein'**
  String get styleHighProtein;

  /// No description provided for @styleComfortFood.
  ///
  /// In en, this message translates to:
  /// **'Comfort Food'**
  String get styleComfortFood;

  /// No description provided for @styleBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget-Friendly'**
  String get styleBudget;

  /// No description provided for @styleOnePot.
  ///
  /// In en, this message translates to:
  /// **'One-Pot / Low Effort'**
  String get styleOnePot;

  /// No description provided for @styleMealPrep.
  ///
  /// In en, this message translates to:
  /// **'Meal-Prep Friendly'**
  String get styleMealPrep;

  /// No description provided for @swipeThinCollection.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You have only 1 own recipe to swipe through, and we\'d suggest around {deckSize} for this many days.} other{You have only {count} own recipes to swipe through, and we\'d suggest around {deckSize} for this many days.}}'**
  String swipeThinCollection(int count, int deckSize);

  /// No description provided for @swipeAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'A swipe session is already running for this group.'**
  String get swipeAlreadyRunning;

  /// No description provided for @swipeNotEnoughRecipes.
  ///
  /// In en, this message translates to:
  /// **'There aren\'t enough recipes to swipe on yet.'**
  String get swipeNotEnoughRecipes;

  /// No description provided for @swipeStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the session. Please try again.'**
  String get swipeStartFailed;

  /// No description provided for @mealPlanHowManyDays.
  ///
  /// In en, this message translates to:
  /// **'How many days?'**
  String get mealPlanHowManyDays;

  /// No description provided for @mealPlanAddSide.
  ///
  /// In en, this message translates to:
  /// **'Add a side recipe'**
  String get mealPlanAddSide;

  /// No description provided for @mealPlanHowManyPeople.
  ///
  /// In en, this message translates to:
  /// **'For how many people?'**
  String get mealPlanHowManyPeople;

  /// No description provided for @mealPlanStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get mealPlanStyle;

  /// No description provided for @mealPlanNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Anything else? e.g. \"use up the zucchini\"…'**
  String get mealPlanNotesHint;

  /// No description provided for @swipeWhosSwiping.
  ///
  /// In en, this message translates to:
  /// **'Who\'s swiping?'**
  String get swipeWhosSwiping;

  /// No description provided for @swipeRecipePool.
  ///
  /// In en, this message translates to:
  /// **'Recipe pool'**
  String get swipeRecipePool;

  /// No description provided for @swipeIncludePublic.
  ///
  /// In en, this message translates to:
  /// **'Include public recipes'**
  String get swipeIncludePublic;

  /// No description provided for @swipeIncludePublicHint.
  ///
  /// In en, this message translates to:
  /// **'Mix in main dishes from the community'**
  String get swipeIncludePublicHint;

  /// No description provided for @mealPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan the next days'**
  String get mealPlanTitle;

  /// No description provided for @swipeStart.
  ///
  /// In en, this message translates to:
  /// **'Start swiping'**
  String get swipeStart;

  /// No description provided for @mealPlanGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate plan'**
  String get mealPlanGenerate;

  /// No description provided for @mealPlanSideFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add a side recipe this time.'**
  String get mealPlanSideFailed;

  /// No description provided for @mealPlanNoOtherExtra.
  ///
  /// In en, this message translates to:
  /// **'Could not find another extra right now.'**
  String get mealPlanNoOtherExtra;

  /// No description provided for @mealPlanSwapExtraFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not swap the extra. Please try again.'**
  String get mealPlanSwapExtraFailed;

  /// No description provided for @mealPlanAlreadyPlanned.
  ///
  /// In en, this message translates to:
  /// **'This time window is already fully planned.'**
  String get mealPlanAlreadyPlanned;

  /// No description provided for @mealPlanGenerateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate a plan. Please try again.'**
  String get mealPlanGenerateFailed;

  /// No description provided for @mealPlanSwapDayFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not swap this day. Please try again.'**
  String get mealPlanSwapDayFailed;

  /// No description provided for @mealPlanAdding.
  ///
  /// In en, this message translates to:
  /// **'Adding your plan…'**
  String get mealPlanAdding;

  /// No description provided for @mealPlanCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while creating your plan.'**
  String get mealPlanCreateFailed;

  /// No description provided for @mealPlanYourPlan.
  ///
  /// In en, this message translates to:
  /// **'Your meal plan'**
  String get mealPlanYourPlan;

  /// No description provided for @mealPlanConfirm.
  ///
  /// In en, this message translates to:
  /// **'Looks good! Add to meal plan'**
  String get mealPlanConfirm;

  /// No description provided for @mealPlanFindingExtra.
  ///
  /// In en, this message translates to:
  /// **'Finding something extra…'**
  String get mealPlanFindingExtra;

  /// No description provided for @mealPlanLoading1.
  ///
  /// In en, this message translates to:
  /// **'Curating your meals…'**
  String get mealPlanLoading1;

  /// No description provided for @mealPlanLoading2.
  ///
  /// In en, this message translates to:
  /// **'Balancing your week…'**
  String get mealPlanLoading2;

  /// No description provided for @mealPlanLoading3.
  ///
  /// In en, this message translates to:
  /// **'Mixing in some variety…'**
  String get mealPlanLoading3;

  /// No description provided for @mealPlanLoading4.
  ///
  /// In en, this message translates to:
  /// **'Almost there…'**
  String get mealPlanLoading4;

  /// No description provided for @mealPlanAdditionallyQuestion.
  ///
  /// In en, this message translates to:
  /// **'Additionally?'**
  String get mealPlanAdditionallyQuestion;

  /// No description provided for @mealPlanAdditionally.
  ///
  /// In en, this message translates to:
  /// **'Additionally'**
  String get mealPlanAdditionally;

  /// No description provided for @mealPlanNotAdded.
  ///
  /// In en, this message translates to:
  /// **'Not added'**
  String get mealPlanNotAdded;

  /// No description provided for @mealPlanAlongside.
  ///
  /// In en, this message translates to:
  /// **'Alongside {day}'**
  String mealPlanAlongside(String day);

  /// No description provided for @mealPlanOtherExtra.
  ///
  /// In en, this message translates to:
  /// **'Suggest a different extra'**
  String get mealPlanOtherExtra;

  /// No description provided for @mealPlanRegenerateDay.
  ///
  /// In en, this message translates to:
  /// **'Regenerate this day'**
  String get mealPlanRegenerateDay;

  /// No description provided for @mealPlanDontAddExtra.
  ///
  /// In en, this message translates to:
  /// **'Don\'t add this extra'**
  String get mealPlanDontAddExtra;

  /// No description provided for @mealPlanSkipDay.
  ///
  /// In en, this message translates to:
  /// **'Skip this day'**
  String get mealPlanSkipDay;

  /// No description provided for @mealPlanSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get mealPlanSkipped;

  /// No description provided for @mealPlanRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get mealPlanRestore;

  /// No description provided for @swipeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this session.'**
  String get swipeLoadFailed;

  /// No description provided for @swipeClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'This vote was closed'**
  String get swipeClosedTitle;

  /// No description provided for @swipeClosedBody.
  ///
  /// In en, this message translates to:
  /// **'Someone cancelled it, or it expired before everyone swiped.'**
  String get swipeClosedBody;

  /// No description provided for @swipeNotParticipantTitle.
  ///
  /// In en, this message translates to:
  /// **'Not part of this vote'**
  String get swipeNotParticipantTitle;

  /// No description provided for @swipeNotParticipantBody.
  ///
  /// In en, this message translates to:
  /// **'You weren\'t included when this session was started.'**
  String get swipeNotParticipantBody;

  /// No description provided for @swipeSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your picks. Please try again.'**
  String get swipeSaveFailed;

  /// No description provided for @swipeProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String swipeProgress(int done, int total);

  /// No description provided for @swipeUpHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe up to love it'**
  String get swipeUpHint;

  /// No description provided for @swipePicksIn.
  ///
  /// In en, this message translates to:
  /// **'Your picks are in'**
  String get swipePicksIn;

  /// No description provided for @swipePicksInBody.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} have swiped. We\'ll let you know when the results are ready.'**
  String swipePicksInBody(int done, int total);

  /// No description provided for @swipeWaitingOnSomeone.
  ///
  /// In en, this message translates to:
  /// **'Waiting on someone who isn\'t swiping?'**
  String get swipeWaitingOnSomeone;

  /// No description provided for @swipeCloseNow.
  ///
  /// In en, this message translates to:
  /// **'Close voting now'**
  String get swipeCloseNow;

  /// No description provided for @swipeCloseQuestion.
  ///
  /// In en, this message translates to:
  /// **'Close voting?'**
  String get swipeCloseQuestion;

  /// No description provided for @swipeCloseBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person hasn\'t swiped yet. Their picks won\'t count.} other{{count} people haven\'t swiped yet. Their picks won\'t count.}}'**
  String swipeCloseBody(int count);

  /// No description provided for @swipeClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get swipeClose;

  /// No description provided for @swipeResultsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the results.'**
  String get swipeResultsLoadFailed;

  /// No description provided for @swipeConfirmedByOther.
  ///
  /// In en, this message translates to:
  /// **'Someone else just confirmed the plan.'**
  String get swipeConfirmedByOther;

  /// No description provided for @swipeDiscardQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard this vote?'**
  String get swipeDiscardQuestion;

  /// No description provided for @swipeDiscardBodyOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Nothing will be planned, and the picks from you and 1 other person are gone. You can always start a new round.} other{Nothing will be planned, and the picks from you and {count} other people are gone. You can always start a new round.}}'**
  String swipeDiscardBodyOthers(int count);

  /// No description provided for @swipeDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing will be planned and your picks are gone. You can always start a new round.'**
  String get swipeDiscardBody;

  /// No description provided for @swipeKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get swipeKeep;

  /// No description provided for @swipeDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get swipeDiscard;

  /// No description provided for @swipeDiscardFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not discard the vote. Please try again.'**
  String get swipeDiscardFailed;

  /// No description provided for @swipeEveryoneLoved.
  ///
  /// In en, this message translates to:
  /// **'Everyone loved it'**
  String get swipeEveryoneLoved;

  /// No description provided for @swipeEveryoneLiked.
  ///
  /// In en, this message translates to:
  /// **'Everyone liked it'**
  String get swipeEveryoneLiked;

  /// No description provided for @swipeAFavourite.
  ///
  /// In en, this message translates to:
  /// **'A favourite'**
  String get swipeAFavourite;

  /// No description provided for @swipeLikedBy.
  ///
  /// In en, this message translates to:
  /// **'{count} liked it'**
  String swipeLikedBy(int count);

  /// No description provided for @swipeResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get swipeResults;

  /// No description provided for @swipeDropToRemove.
  ///
  /// In en, this message translates to:
  /// **'Drop a recipe here to take it off its day'**
  String get swipeDropToRemove;

  /// No description provided for @swipeThePlan.
  ///
  /// In en, this message translates to:
  /// **'The plan'**
  String get swipeThePlan;

  /// No description provided for @swipeDiscardTooltip.
  ///
  /// In en, this message translates to:
  /// **'Discard this vote'**
  String get swipeDiscardTooltip;

  /// No description provided for @swipeNoAgreementTitle.
  ///
  /// In en, this message translates to:
  /// **'No agreement this time'**
  String get swipeNoAgreementTitle;

  /// No description provided for @swipeNoAgreementBody.
  ///
  /// In en, this message translates to:
  /// **'Nobody swiped right on anything, so there\'s nothing to plan. Start another round whenever you like.'**
  String get swipeNoAgreementBody;

  /// No description provided for @swipeAddDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 day to the plan} other{Add {count} days to the plan}}'**
  String swipeAddDays(int count);

  /// No description provided for @swipeApproveForEveryone.
  ///
  /// In en, this message translates to:
  /// **'Approve for everyone'**
  String get swipeApproveForEveryone;

  /// No description provided for @swipeAlsoLiked.
  ///
  /// In en, this message translates to:
  /// **'Also liked'**
  String get swipeAlsoLiked;

  /// No description provided for @swipeAlsoLikedCount.
  ///
  /// In en, this message translates to:
  /// **'Also liked ({count})'**
  String swipeAlsoLikedCount(int count);

  /// No description provided for @swipeDragToSwap.
  ///
  /// In en, this message translates to:
  /// **'Drag by the handle to swap in.'**
  String get swipeDragToSwap;

  /// No description provided for @swipePlanAdded.
  ///
  /// In en, this message translates to:
  /// **'This plan has been added to your meal plan.'**
  String get swipePlanAdded;

  /// No description provided for @swipePlanConfirmedBy.
  ///
  /// In en, this message translates to:
  /// **'{name} confirmed this plan. It\'s already in your meal plan.'**
  String swipePlanConfirmedBy(String name);

  /// No description provided for @recipeCategoryMainDish.
  ///
  /// In en, this message translates to:
  /// **'Main dish'**
  String get recipeCategoryMainDish;

  /// No description provided for @recipeCategorySideDish.
  ///
  /// In en, this message translates to:
  /// **'Side dish'**
  String get recipeCategorySideDish;

  /// No description provided for @recipeCategoryBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get recipeCategoryBreakfast;

  /// No description provided for @recipeCategorySnack.
  ///
  /// In en, this message translates to:
  /// **'Snack'**
  String get recipeCategorySnack;

  /// No description provided for @recipeCategoryBaking.
  ///
  /// In en, this message translates to:
  /// **'Baking'**
  String get recipeCategoryBaking;

  /// No description provided for @recipeCategoryDessert.
  ///
  /// In en, this message translates to:
  /// **'Dessert'**
  String get recipeCategoryDessert;

  /// No description provided for @recipeCategorySauce.
  ///
  /// In en, this message translates to:
  /// **'Sauce & dip'**
  String get recipeCategorySauce;

  /// No description provided for @recipeCategoryDrink.
  ///
  /// In en, this message translates to:
  /// **'Drink'**
  String get recipeCategoryDrink;

  /// No description provided for @adminCategorised.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Categorised 1 recipe.} other{Categorised {count} recipes.}}'**
  String adminCategorised(int count);

  /// No description provided for @adminCategorisedWithFailures.
  ///
  /// In en, this message translates to:
  /// **'Categorised {count} recipes, {failed} could not be classified.'**
  String adminCategorisedWithFailures(int count, int failed);

  /// No description provided for @adminBackfillFailed.
  ///
  /// In en, this message translates to:
  /// **'Backfill failed: {error}'**
  String adminBackfillFailed(String error);

  /// No description provided for @adminBackfillCategories.
  ///
  /// In en, this message translates to:
  /// **'Backfill missing categories'**
  String get adminBackfillCategories;

  /// No description provided for @adminAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get adminAllCategories;

  /// No description provided for @adminUncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get adminUncategorized;

  /// No description provided for @adminGenerateImage.
  ///
  /// In en, this message translates to:
  /// **'Generate image'**
  String get adminGenerateImage;

  /// No description provided for @adminResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved {count}/{total} ingredients'**
  String adminResolved(String count, String total);

  /// No description provided for @adminResolveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not resolve ingredients.'**
  String get adminResolveFailed;

  /// No description provided for @adminResolveIngredients.
  ///
  /// In en, this message translates to:
  /// **'Resolve ingredients'**
  String get adminResolveIngredients;

  /// No description provided for @authPasswordLength.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get authPasswordLength;

  /// No description provided for @authPasswordUppercase.
  ///
  /// In en, this message translates to:
  /// **'An uppercase letter'**
  String get authPasswordUppercase;

  /// No description provided for @authPasswordLowercase.
  ///
  /// In en, this message translates to:
  /// **'A lowercase letter'**
  String get authPasswordLowercase;

  /// No description provided for @authPasswordNumber.
  ///
  /// In en, this message translates to:
  /// **'A number'**
  String get authPasswordNumber;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPassword;

  /// No description provided for @authPasswordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match.'**
  String get authPasswordsDontMatch;

  /// No description provided for @shoppingNewTag.
  ///
  /// In en, this message translates to:
  /// **'new'**
  String get shoppingNewTag;

  /// No description provided for @sharedCopyingTo.
  ///
  /// In en, this message translates to:
  /// **'Copying to: {group}'**
  String sharedCopyingTo(String group);

  /// No description provided for @moneyByYou.
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get moneyByYou;

  /// No description provided for @portionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Adjust portions'**
  String get portionsTitle;

  /// No description provided for @portionsHint.
  ///
  /// In en, this message translates to:
  /// **'Type the portions, or the amount of one ingredient. Everything else scales with it.'**
  String get portionsHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
