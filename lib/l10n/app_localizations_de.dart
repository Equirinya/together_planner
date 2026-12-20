// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get moneyCategoryGroceries => 'Lebensmittel';

  @override
  String get moneyCategoryEatingOut => 'Essen gehen';

  @override
  String get moneyCategoryHome => 'Wohnen';

  @override
  String get moneyCategoryBills => 'Rechnungen';

  @override
  String get moneyCategoryTransport => 'Mobilität';

  @override
  String get moneyCategoryTravel => 'Reisen';

  @override
  String get moneyCategoryFun => 'Freizeit';

  @override
  String get moneyCategoryHealth => 'Gesundheit';

  @override
  String get moneyCategoryGifts => 'Geschenke';

  @override
  String get moneyCategoryOther => 'Sonstiges';

  @override
  String get splitModeEqual => 'Gleichmäßig';

  @override
  String get splitModeShares => 'Anteile';

  @override
  String get splitModePercent => 'Prozent';

  @override
  String get splitModeExact => 'Beträge';

  @override
  String get splitModeAdjustment => 'Plus / Minus';

  @override
  String get splitModeSettlement => 'Zahlung';

  @override
  String get splitModeEqualHint => 'Alle zahlen gleich viel';

  @override
  String get splitModeSharesHint => 'Gewichtet, z. B. 2 : 1';

  @override
  String get splitModePercentHint => 'Muss zusammen 100 % ergeben';

  @override
  String get splitModeExactHint => 'Jeden Anteil eintippen';

  @override
  String get splitModeAdjustmentHint =>
      'Aufschläge zusätzlich zur gleichen Aufteilung';

  @override
  String get splitModeSettlementHint => 'Eine Zahlung zwischen zwei Personen';

  @override
  String get splitErrorNoAmount => 'Gib zuerst einen Betrag ein.';

  @override
  String get splitErrorTooLarge => 'Dieser Betrag ist zu groß.';

  @override
  String get splitErrorNobody => 'Wähle aus, zwischen wem aufgeteilt wird.';

  @override
  String get splitErrorPickOne => 'Wähle mindestens eine Person aus.';

  @override
  String get splitErrorNegativeShares => 'Anteile können nicht negativ sein.';

  @override
  String get splitErrorTooManyShares => 'Das sind zu viele Anteile.';

  @override
  String get splitErrorNoShares => 'Gib mindestens einer Person einen Anteil.';

  @override
  String get splitErrorNegativePercent =>
      'Prozentwerte können nicht negativ sein.';

  @override
  String splitErrorPercentOver(String percent) {
    return '$percent % zu viel';
  }

  @override
  String splitErrorPercentUnder(String percent) {
    return 'Noch $percent % zu verteilen';
  }

  @override
  String get splitErrorNegativeAmounts => 'Beträge können nicht negativ sein.';

  @override
  String get splitErrorSumMismatch =>
      'Die Anteile ergeben nicht den Gesamtbetrag.';

  @override
  String get splitErrorExtrasTooLarge =>
      'Die Aufschläge sind zusammen höher als der Gesamtbetrag.';

  @override
  String get splitErrorNegativeResult =>
      'Dann hätte jemand einen negativen Anteil.';

  @override
  String get moneyYou => 'Du';

  @override
  String get moneySomeone => 'Jemand';

  @override
  String get dateToday => 'Heute';

  @override
  String get dateYesterday => 'Gestern';

  @override
  String get commonLoading => 'Wird geladen…';

  @override
  String moneyClaimLinked(String name) {
    return 'Du bist jetzt mit $name verknüpft.';
  }

  @override
  String get moneyClaimFailed =>
      'Die Verknüpfung mit dieser Person hat nicht geklappt.';

  @override
  String get moneyAddExpenseButton => 'Ausgabe';

  @override
  String get moneyClaimQuestion => 'Bist du eine dieser Personen?';

  @override
  String get moneyClaimExplanation =>
      'Sie wurden eingetragen, bevor du beigetreten bist. Wenn du dich auswählst, werden ihre Ausgaben deinem Konto zugeordnet.';

  @override
  String moneyClaimIAm(String name) {
    return 'Ich bin $name';
  }

  @override
  String get moneyClaimNone => 'Keine davon';

  @override
  String moneyInvalidEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge gehen nicht auf',
      one: '1 Eintrag geht nicht auf',
    );
    return '$_temp0';
  }

  @override
  String get moneyInvalidEntriesHint =>
      'Sie werden im Saldo nicht berücksichtigt. Zum Korrigieren tippen.';

  @override
  String get moneyEveryoneSettled => 'Alle sind quitt';

  @override
  String get moneyYouSettled => 'Du bist quitt';

  @override
  String moneyYouAreOwed(String amount) {
    return 'Du bekommst $amount';
  }

  @override
  String moneyYouOwe(String amount) {
    return 'Du schuldest $amount';
  }

  @override
  String get moneyBalancesAndPayments => 'Salden und Zahlungen';

  @override
  String get moneySettleUp => 'Ausgleichen';

  @override
  String get moneyPeople => 'Personen';

  @override
  String get moneyEmpty =>
      'Noch keine Ausgaben. Trag die erste ein, sie wird dann zwischen den ausgewählten Personen aufgeteilt.';

  @override
  String moneyAllSettledOn(String date) {
    return 'Alles ausgeglichen · $date';
  }

  @override
  String get moneyShowEarlier => 'Frühere Ausgaben anzeigen';

  @override
  String moneyPaymentTitle(String from, String to) {
    return '$from hat $to bezahlt';
  }

  @override
  String get moneyExpense => 'Ausgabe';

  @override
  String moneyPeoplePaid(int count, String amount) {
    return '$count Personen haben $amount bezahlt';
  }

  @override
  String moneyYouPaidAmount(String amount) {
    return 'Du hast $amount bezahlt';
  }

  @override
  String moneyPersonPaidAmount(String name, String amount) {
    return '$name hat $amount bezahlt';
  }

  @override
  String get moneyNotInvolved => 'nicht beteiligt';

  @override
  String get moneyLabelYouPaid => 'du hast gezahlt';

  @override
  String get moneyLabelYouReceived => 'du hast erhalten';

  @override
  String get moneyLabelYouLent => 'du bekommst';

  @override
  String get moneyLabelYouOwe => 'du schuldest';

  @override
  String get moneyLabelYourShare => 'dein Anteil';

  @override
  String moneyPersonSettled(String name) {
    return '$name ist quitt';
  }

  @override
  String moneyPersonIsOwed(String name, String amount) {
    return '$name bekommt $amount';
  }

  @override
  String moneyPersonOwes(String name, String amount) {
    return '$name schuldet $amount';
  }

  @override
  String get moneyPersonEmpty =>
      'Für diese Person ist noch nichts eingetragen.';

  @override
  String get moneyPayment => 'Zahlung';

  @override
  String moneyDateAndTotal(String date, String amount) {
    return '$date · gesamt $amount';
  }

  @override
  String get languageTitle => 'Sprache';

  @override
  String get languageSystemDefault => 'Systemsprache';

  @override
  String languageFollowsDevice(String language) {
    return 'Wie auf deinem Gerät ($language)';
  }

  @override
  String languageDeviceUnavailable(String language) {
    return 'Deine Gerätesprache ($language) ist noch nicht verfügbar, daher wird Englisch verwendet';
  }

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get moneyRecord => 'Eintragen';

  @override
  String get moneyRecordPaymentQuestion => 'Diese Zahlung eintragen?';

  @override
  String moneyRecordPaymentBody(String from, String to, String amount) {
    return '$from zahlt $to $amount.\n\nDie Zahlung wird nur eingetragen. Die App überweist kein Geld.';
  }

  @override
  String get moneyRecordPaymentFailed =>
      'Die Zahlung konnte nicht eingetragen werden.';

  @override
  String get moneyEveryoneSettledSentence => 'Alle sind quitt.';

  @override
  String get moneyHeaderPayments => 'ZAHLUNGEN';

  @override
  String get moneyHeaderBalances => 'SALDEN';

  @override
  String get moneyHeaderSpending => 'AUSGABEN';

  @override
  String get moneyOnlyMyPayments => 'Nur Zahlungen, an denen ich beteiligt bin';

  @override
  String get moneyNoPaymentsForYou =>
      'Du bist an keiner der offenen Zahlungen beteiligt.';

  @override
  String get moneyRecordAPayment => 'Zahlung eintragen';

  @override
  String get moneyRecordAPaymentHint =>
      'Für eine Zahlung, die schon erfolgt ist';

  @override
  String get moneyChoosePeriod => 'Zeitraum wählen';

  @override
  String get moneyLoadEarlierFailed =>
      'Die früheren Ausgaben konnten nicht geladen werden.';

  @override
  String moneySinceSettleUp(String date) {
    return 'Seit dem Ausgleich am $date';
  }

  @override
  String moneySince(String date) {
    return 'Seit $date';
  }

  @override
  String get moneyAllTime => 'Gesamter Zeitraum';

  @override
  String get moneyFigureYouPaid => 'Von dir bezahlt';

  @override
  String get moneyFigureYourShare => 'Dein Anteil';

  @override
  String get moneyFigureGroupSpent => 'Gruppe gesamt';

  @override
  String get moneyNoLongerInGroup => 'nicht mehr in der Gruppe';

  @override
  String moneyYouPay(String name) {
    return 'Du zahlst $name';
  }

  @override
  String moneyPaysYou(String name) {
    return '$name zahlt dir';
  }

  @override
  String moneyPays(String from, String to) {
    return '$from zahlt $to';
  }

  @override
  String get moneyMarkAsPaid => 'Als bezahlt markieren';

  @override
  String get moneyWhatDoesThisCover => 'Wofür ist diese Zahlung?';

  @override
  String moneyAndMore(int count) {
    return 'und $count weitere';
  }

  @override
  String moneySettledByOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ausgeglichen durch diese und $count weitere Zahlungen.',
      one: 'Ausgeglichen durch diese und 1 weitere Zahlung.',
    );
    return '$_temp0';
  }

  @override
  String moneyYouOweName(String name) {
    return 'Du schuldest $name';
  }

  @override
  String moneyNameOwesYou(String name) {
    return '$name schuldet dir';
  }

  @override
  String moneyNameOwesName(String debtor, String creditor) {
    return '$debtor schuldet $creditor';
  }

  @override
  String get moneyFrom => 'Von';

  @override
  String get moneyTo => 'An';

  @override
  String get moneyAmount => 'Betrag';

  @override
  String get moneyNoteOptional => 'Notiz (optional)';

  @override
  String get commonSave => 'Speichern';

  @override
  String get moneyAddPersonFailed =>
      'Die Person konnte nicht hinzugefügt werden.';

  @override
  String moneyLinkPersonTo(String name) {
    return '$name verknüpfen mit';
  }

  @override
  String get moneyLinkNobody => 'Niemandem (Verknüpfung lösen)';

  @override
  String get moneyLinkFailed => 'Die Verknüpfung konnte nicht geändert werden.';

  @override
  String get moneyAddPerson => 'Person hinzufügen';

  @override
  String get moneyMembers => 'Mitglieder';

  @override
  String get moneyNotInGroupYet => 'Noch nicht in der Gruppe';

  @override
  String get moneyNotInGroupYetHint =>
      'Füge hier jemanden hinzu, um schon vor der Anmeldung mit ihm aufzuteilen. Nach dem Beitritt kann er sich selbst auswählen und der Verlauf wird übernommen.';

  @override
  String get moneyNobodyYet => 'Noch niemand.';

  @override
  String get moneyNoteYou => 'du';

  @override
  String get moneyNoteHidden => 'beim Aufteilen ausgeblendet';

  @override
  String moneyNoteAlsoAddedAs(String names) {
    return 'auch eingetragen als $names';
  }

  @override
  String get moneyChangeFailed => 'Das konnte nicht geändert werden.';

  @override
  String get moneyUnlinkFailed => 'Die Verknüpfung konnte nicht gelöst werden.';

  @override
  String get moneyShowInSplitting => 'Beim Aufteilen anzeigen';

  @override
  String get moneyHideFromSplitting => 'Beim Aufteilen ausblenden';

  @override
  String moneyUnlinkName(String name) {
    return 'Verknüpfung mit $name lösen';
  }

  @override
  String get moneyLinkedToFormer =>
      'verknüpft mit jemandem, der die Gruppe verlassen hat';

  @override
  String get moneyArchived => 'archiviert';

  @override
  String get moneyNotLinked => 'mit keinem Konto verknüpft';

  @override
  String get moneyRenameFailed => 'Umbenennen hat nicht geklappt.';

  @override
  String get moneyArchiveFailed => 'Archivieren hat nicht geklappt.';

  @override
  String get moneyRename => 'Umbenennen';

  @override
  String get moneyUnarchive => 'Wiederherstellen';

  @override
  String get moneyArchive => 'Archivieren';

  @override
  String get moneyThatsMe => 'Das bin ich';

  @override
  String get moneyLinkToMember => 'Mit Mitglied verknüpfen…';

  @override
  String get moneyAddAPerson => 'Person hinzufügen';

  @override
  String get moneyName => 'Name';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get moneyDeletePaymentQuestion => 'Diese Zahlung löschen?';

  @override
  String get moneyDeleteExpenseQuestion => 'Diese Ausgabe löschen?';

  @override
  String get moneyDeleteBody => 'Die Salden werden ohne sie neu berechnet.';

  @override
  String get moneyDeleteFailed => 'Löschen hat nicht geklappt.';

  @override
  String get moneyHeaderPaidBy => 'BEZAHLT VON';

  @override
  String get moneyHeaderReceivedBy => 'ERHALTEN VON';

  @override
  String get moneyHeaderSplitBetween => 'AUFGETEILT AUF';

  @override
  String moneySplitModeLine(String mode) {
    return 'Aufteilung: $mode';
  }

  @override
  String get moneyHeaderNote => 'NOTIZ';

  @override
  String get moneyHeaderPhoto => 'FOTO';

  @override
  String get moneyHeaderEditHistory => 'ÄNDERUNGSVERLAUF';

  @override
  String get moneyEntryInvalid =>
      'Dieser Eintrag geht nicht auf und wird deshalb im Saldo nicht berücksichtigt.';

  @override
  String moneyAddedBy(String name) {
    return 'Eingetragen von $name';
  }

  @override
  String moneyAddedAndEditedBy(String creator, String editor) {
    return 'Eingetragen von $creator, zuletzt geändert von $editor';
  }

  @override
  String get moneyFieldName => 'Bezeichnung';

  @override
  String get moneyFieldDate => 'Datum';

  @override
  String get moneyFieldCategory => 'Kategorie';

  @override
  String get moneyFieldNote => 'Notiz';

  @override
  String get moneyFieldPhoto => 'Foto';

  @override
  String get moneyFieldPaidBy => 'Bezahlt von';

  @override
  String get moneyFieldSplit => 'Aufteilung';

  @override
  String get moneyPhotoAdded => 'Hinzugefügt';

  @override
  String get moneyPhotoRemoved => 'Entfernt';

  @override
  String get moneyPhotoReplaced => 'Ersetzt';

  @override
  String get moneyEditExpense => 'Ausgabe bearbeiten';

  @override
  String get moneyYouPaidThis => 'Du hast das bezahlt';

  @override
  String get moneyYouReceivedThis => 'Du hast das erhalten';

  @override
  String moneyYouGetBack(String amount) {
    return 'Du bekommst $amount zurück';
  }

  @override
  String get moneyYouPaidYourShare => 'Du hast genau deinen Anteil bezahlt';

  @override
  String moneyShareCount(num count, String shares) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$shares Anteile',
      one: '$shares Anteil',
    );
    return '$_temp0';
  }

  @override
  String get moneyEvenShare => 'gleicher Anteil';

  @override
  String moneyOnTop(String amount) {
    return '+$amount zusätzlich';
  }

  @override
  String moneyOff(String amount) {
    return '-$amount weniger';
  }

  @override
  String get moneyErrorNoName => 'Gib der Ausgabe eine Bezeichnung.';

  @override
  String get moneyErrorNoAmount => 'Gib einen Betrag ein.';

  @override
  String moneyErrorPayersOver(String paid, String total) {
    return 'Die Zahlenden ergeben $paid, mehr als der Gesamtbetrag von $total.';
  }

  @override
  String moneyErrorPayersUnder(String paid, String total) {
    return 'Die Zahlenden ergeben $paid von $total.';
  }

  @override
  String moneyErrorAssignedOver(String amount) {
    return '$amount zu viel verteilt.';
  }

  @override
  String moneyErrorAssignedUnder(String amount) {
    return 'Noch $amount zu verteilen.';
  }

  @override
  String get commonTakePhoto => 'Foto aufnehmen';

  @override
  String get commonChooseFromGallery => 'Aus Galerie auswählen';

  @override
  String moneySaveFailed(String error) {
    return 'Die Ausgabe konnte nicht gespeichert werden. $error';
  }

  @override
  String get moneyNewExpense => 'Neue Ausgabe';

  @override
  String get moneyHeaderSplit => 'AUFTEILUNG';

  @override
  String get moneyHeaderDetails => 'DETAILS';

  @override
  String get moneyWhatWasIt => 'Wofür war es?';

  @override
  String get commonSaveChanges => 'Änderungen speichern';

  @override
  String get moneyAddExpense => 'Ausgabe hinzufügen';

  @override
  String get moneyNoCategory => 'Keine Kategorie';

  @override
  String get moneyPayersAddUp => 'Die Zahlenden gehen auf.';

  @override
  String moneyAmountOfTotal(String amount, String total) {
    return '$amount von $total';
  }

  @override
  String get moneySeveralPaid => 'Mehrere haben bezahlt';

  @override
  String moneyPaysShare(String amount) {
    return 'zahlt $amount';
  }

  @override
  String get moneyAttachPhoto => 'Foto oder Beleg anhängen';

  @override
  String get commonReplace => 'Ersetzen';

  @override
  String get commonRemove => 'Entfernen';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsPreferences => 'Allgemein';

  @override
  String settingsLanguageSystem(String language) {
    return 'Systemsprache ($language)';
  }

  @override
  String get swipeToPlan => 'Swipe to Plan';

  @override
  String get settingsSwipeToPlanHint =>
      'Gemeinsame Rezeptabstimmungen auf der Rezeptseite anbieten. Eine Abstimmung, an der du schon teilnimmst, bleibt in jedem Fall sichtbar.';

  @override
  String get settingsNotifications => 'Benachrichtigungen';

  @override
  String get settingsAiFeatures => 'KI-Funktionen';

  @override
  String get settingsMealPlanner => 'Smarter Essensplaner';

  @override
  String get settingsMealPlannerHint =>
      'Zugänge zur KI-Essensplanung auf der Rezeptseite anzeigen';

  @override
  String get settingsAiSearch => 'KI-Vorschläge in der Suche';

  @override
  String get settingsAiSearchHint =>
      'Beim Suchen von der KI erstellte Rezeptideen anzeigen';

  @override
  String get settingsAiGeneration => 'KI-Erstellung';

  @override
  String get settingsAiGenerationHint =>
      'Schaltflächen anzeigen, die Inhalte mit KI erstellen oder verbessern';

  @override
  String get settingsAbout => 'Über die App';

  @override
  String get settingsContact => 'Kontakt';

  @override
  String get settingsContactHint => 'Feedback, Fehlermeldungen oder Wünsche';

  @override
  String get settingsWebsite => 'Website';

  @override
  String get settingsPrivacy => 'Datenschutzerklärung';

  @override
  String get settingsTerms => 'Nutzungsbedingungen';

  @override
  String get settingsAboutHint => 'App-Informationen und Lizenzen';

  @override
  String get notificationsTurnOn => 'Benachrichtigungen aktivieren';

  @override
  String get notificationsTurnOnHint =>
      'Erfahre, wenn jemand aus deiner Gruppe etwas ändert';

  @override
  String get notificationsBlocked => 'Benachrichtigungen sind blockiert';

  @override
  String get notificationsBlockedIos =>
      'Dein Gerät blockiert Benachrichtigungen für diese App. Öffne die Einstellungen, tippe auf Mitteilungen und erlaube sie.';

  @override
  String get notificationsBlockedAndroid =>
      'Dein Gerät blockiert Benachrichtigungen für diese App. Aktiviere sie in den Systemeinstellungen.';

  @override
  String get notificationsOpenSettings => 'Einstellungen öffnen';

  @override
  String get settingsRecipeSuggestions => 'Rezeptvorschläge';

  @override
  String get settingsRecipeSuggestionsHint =>
      '„Vorschläge für dich“ auf der Rezeptseite anzeigen';

  @override
  String get settingsSuggestionsOnTop => 'Vorschläge oben anzeigen';

  @override
  String get settingsSuggestionsOnTopHint =>
      'Über deinen Rezepten statt darunter';

  @override
  String get settingsResetSuggestions =>
      'Ausgeblendete Rezeptvorschläge zurücksetzen';

  @override
  String get settingsResetSuggestionsDone =>
      'Ausgeblendete Vorschläge wurden zurückgesetzt';

  @override
  String get notifShoppingTitle => 'Einkaufsliste';

  @override
  String get notifShoppingHint =>
      'Eine Zusammenfassung, wenn jemand etwas hinzufügt oder einkaufen war';

  @override
  String get notifCookingPlanTitle => 'Kochplan';

  @override
  String get notifCookingPlanHint =>
      'Eine Zusammenfassung, wenn jemand Gerichte plant';

  @override
  String get notifSwipeHint =>
      'Wenn eine Essensabstimmung beginnt, endet oder ihr Plan bestätigt wird';

  @override
  String get notifMoneyTitle => 'Finanzen';

  @override
  String get notifMoneyHint =>
      'Wenn eine Ausgabe oder Zahlung eingetragen wird, an der du beteiligt bist';

  @override
  String get notifInfoHeadline => 'Wissen, was sich in deiner Gruppe tut';

  @override
  String get notifInfoBody =>
      'Du bekommst eine Benachrichtigung, wenn jemand eine Ausgabe einträgt, an der du beteiligt bist, oder eine Essensabstimmung startet. Wähle unten aus, worüber du informiert werden möchtest. Das lässt sich jederzeit in den Einstellungen ändern.';

  @override
  String get notifInfoDeniedIos =>
      'Benachrichtigungen sind für diese App deaktiviert. Öffne die Einstellungen, tippe auf Mitteilungen, erlaube sie und kehre dann hierher zurück.';

  @override
  String get notifInfoDeniedAndroid =>
      'Benachrichtigungen sind für diese App deaktiviert. Aktiviere sie in den Geräteeinstellungen und kehre dann hierher zurück.';

  @override
  String get dietVegetarian => 'Vegetarisch';

  @override
  String get dietVegan => 'Vegan';

  @override
  String get dietPescatarian => 'Pescetarisch';

  @override
  String get dietGlutenFree => 'Glutenfrei';

  @override
  String get dietLactoseFree => 'Laktosefrei';

  @override
  String get dietNutFree => 'Nussfrei';

  @override
  String get dietHalal => 'Halal';

  @override
  String get dietKosher => 'Koscher';

  @override
  String get dietJain => 'Jain';

  @override
  String get dietLowCarb => 'Low Carb';

  @override
  String get dietCustomInfo =>
      'Eigene Einträge werden bei Vorschlägen nicht berücksichtigt, aber beim Erstellen von Rezepten verwendet.';

  @override
  String get dietCustomHint => 'z. B. „keine Meeresfrüchte“, „kein Koriander“…';

  @override
  String get commonAdd => 'Hinzufügen';

  @override
  String get dietTitle => 'Ernährungsweise';

  @override
  String get profileNameUpdated => 'Name geändert';

  @override
  String get profileNameFailed => 'Dein Name konnte nicht geändert werden.';

  @override
  String get profileAccountSecured =>
      'Konto gesichert. Du kannst dich jetzt auf jedem Gerät anmelden.';

  @override
  String get profileUnlockAi => 'KI-Funktionen freischalten';

  @override
  String get profileUnlockAiBody =>
      'KI-Funktionen gibt es mit einem vollständigen Konto. Füge eine E-Mail-Adresse und ein Passwort hinzu, um sie freizuschalten. Deine Gruppen und Rezepte bleiben unverändert.';

  @override
  String get commonNotNow => 'Nicht jetzt';

  @override
  String get profileAddEmailPassword => 'E-Mail & Passwort hinzufügen';

  @override
  String get profileLogOutQuestion => 'Abmelden?';

  @override
  String get profileLogOut => 'Abmelden';

  @override
  String get profileDeleteQuestion => 'Konto löschen?';

  @override
  String get profileDeleteBody =>
      'Das passiert sofort und lässt sich nicht rückgängig machen. Folgendes wird endgültig gelöscht:';

  @override
  String get profileDeleteData => 'Alle Daten deines Kontos';

  @override
  String get profileDeleteGroups =>
      'Alle Gruppen, in denen du das letzte Mitglied bist';

  @override
  String get profileDeleteRecipes =>
      'Von dir erstellte Rezepte in Gruppen mit anderen Mitgliedern';

  @override
  String get profileKeepAccount => 'Konto behalten';

  @override
  String get profileDeleteForever => 'Endgültig löschen';

  @override
  String get profileDeleteFailed => 'Dein Konto konnte nicht gelöscht werden.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileNameHeader =>
      'Der Name, den andere Mitglieder deiner Gruppen sehen';

  @override
  String get profileNameTooShort => 'Mindestens 3 Zeichen';

  @override
  String get profileAiPlan => 'KI-Tarif';

  @override
  String get profileAiNeedsAccount =>
      'Füge E-Mail & Passwort hinzu, um KI zu nutzen';

  @override
  String get profileAccount => 'Konto';

  @override
  String get profileGuestAccount => 'Du nutzt ein Gastkonto';

  @override
  String get profileGuestAccountBody =>
      'Füge eine E-Mail-Adresse und ein Passwort hinzu, damit du dich auch auf anderen Geräten anmelden kannst und deine Gruppen und Rezepte nie verlierst.';

  @override
  String get profileEmail => 'E-Mail';

  @override
  String get profileSignedIn => 'Angemeldet';

  @override
  String get profileDeleteAccount => 'Konto löschen';

  @override
  String get authRestartApp =>
      'Bitte starte die App neu und versuche es noch einmal.';

  @override
  String get authEmailInUse =>
      'Mit dieser E-Mail-Adresse gibt es bereits ein Konto.';

  @override
  String get authWeakPassword => 'Dieses Passwort ist zu schwach.';

  @override
  String get authInvalidEmail => 'Bitte gib eine gültige E-Mail-Adresse ein.';

  @override
  String get authOffline => 'Du bist nicht mit dem Internet verbunden.';

  @override
  String get profileAddEmailFailed =>
      'Deine E-Mail-Adresse konnte nicht hinzugefügt werden. Bitte versuche es noch einmal.';

  @override
  String get authUnknownError => 'Ein unbekannter Fehler ist aufgetreten.';

  @override
  String get profileUpgradeSubtitle =>
      'Dein Konto und deine Daten bleiben erhalten:\nDu fügst nur eine Anmeldemöglichkeit hinzu.';

  @override
  String aiUsageLoadFailed(String error) {
    return 'Nutzungsdaten konnten nicht geladen werden: $error';
  }

  @override
  String get aiUsageTitle => 'KI-Nutzung';

  @override
  String get aiUsageByModel => 'Nach Modell';

  @override
  String get aiUsageByFunction => 'Nach Funktion';

  @override
  String get aiUsageByOperation => 'Nach Vorgang';

  @override
  String get aiUsageByUser => 'Nach Nutzer';

  @override
  String get aiUsageEstimatedCost => 'Geschätzte Kosten';

  @override
  String aiUsageStats(
    num calls,
    String tokensIn,
    String tokensOut,
    num images,
  ) {
    return '$calls Aufrufe · $tokensIn rein · $tokensOut raus · $images Bilder';
  }

  @override
  String get aiUsageUnknownUser => 'Unbekannt';

  @override
  String inviteShareRecipes(String link) {
    return 'Sieh dir meine Rezepte im Together Planner an: $link';
  }

  @override
  String inviteShareGroup(String link) {
    return 'Tritt meiner Gruppe im Together Planner bei: $link';
  }

  @override
  String get inviteShareSubject => 'Einladung zum Together Planner';

  @override
  String get inviteCreateFailed =>
      'Der Einladungslink konnte nicht erstellt werden.';

  @override
  String get inviteAs => 'Einladen als';

  @override
  String get groupMembers => 'Mitglieder';

  @override
  String get inviteMembersHint =>
      'Voller Zugriff auf alle Funktionen der Gruppe';

  @override
  String get groupRecipeViewers => 'Rezept-Betrachter';

  @override
  String get inviteRecipeViewersHint =>
      'Können Rezepte nur ansehen und kopieren';

  @override
  String get groupKeepOneFeature =>
      'Mindestens eine Funktion muss aktiv bleiben.';

  @override
  String get groupCurrency => 'Währung der Gruppe';

  @override
  String get groupChangeCurrencyQuestion => 'Währung ändern?';

  @override
  String groupChangeCurrencyBody(String currency) {
    return 'Bestehende Beträge werden nicht umgerechnet. Sie werden ab jetzt einfach in $currency angezeigt.';
  }

  @override
  String get groupChange => 'Ändern';

  @override
  String get groupCurrencyFailed => 'Die Währung konnte nicht geändert werden.';

  @override
  String get groupName => 'Gruppenname';

  @override
  String get groupOnlyAdmin =>
      'Du bist der einzige Admin. Mach vor dem Verlassen jemand anderen zum Admin.';

  @override
  String get groupLeaveQuestion => 'Gruppe verlassen?';

  @override
  String get groupLeaveBody =>
      'Du kannst später über einen Einladungslink wieder beitreten.';

  @override
  String get groupDeleteQuestion => 'Gruppe löschen?';

  @override
  String get groupDeleteBody =>
      'Die Gruppe und alle ihre Daten werden für alle endgültig gelöscht.';

  @override
  String get groupDeleteFailed => 'Die Gruppe konnte nicht gelöscht werden.';

  @override
  String get commonConfirm => 'Bestätigen';

  @override
  String get groupSettings => 'Gruppeneinstellungen';

  @override
  String get groupLeave => 'Gruppe verlassen';

  @override
  String get groupDelete => 'Gruppe löschen';

  @override
  String get groupComingSoon => 'demnächst';

  @override
  String get groupSetDefaultPage => 'Als Startseite festlegen';

  @override
  String get groupFeatures => 'Funktionen';

  @override
  String get groupOnlyAdminsFeatures =>
      'In dieser Gruppe können nur Admins die Funktionen ändern.';

  @override
  String get groupCurrencyTitle => 'Währung';

  @override
  String get groupOnlyAdminsCurrency => 'Nur Admins können die Währung ändern.';

  @override
  String get groupPermissions => 'Berechtigungen';

  @override
  String get groupMembersCanEditFeatures =>
      'Mitglieder dürfen Funktionen ändern';

  @override
  String get groupMembersCanInvite =>
      'Mitglieder dürfen Einladungslinks erstellen';

  @override
  String get groupMembersCanDeleteRecipes =>
      'Mitglieder dürfen Rezepte löschen';

  @override
  String get groupMembersCanEditExpenses =>
      'Mitglieder dürfen alle Ausgaben bearbeiten und löschen';

  @override
  String get groupInviteLinks => 'Einladungslinks';

  @override
  String get groupCreateInvite => 'Einladungslink erstellen';

  @override
  String get groupNoInvites => 'Keine aktiven Einladungslinks.';

  @override
  String groupInviteExpires(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Läuft in $days Tagen ab',
      one: 'Läuft in 1 Tag ab',
    );
    return '$_temp0';
  }

  @override
  String get groupRevoke => 'Widerrufen';

  @override
  String groupJoinedViaLink(int count) {
    return 'Über diesen Link beigetreten ($count)';
  }

  @override
  String get groupRemoveAll => 'Alle entfernen';

  @override
  String get groupCanViewRecipes => 'Kann Rezepte ansehen';

  @override
  String get groupMakeFullMember => 'Zum Mitglied machen';

  @override
  String get groupMakeAdmin => 'Zum Admin machen';

  @override
  String get groupRemoveFromGroup => 'Aus der Gruppe entfernen';

  @override
  String get groupRoleAdmin => 'Admin';

  @override
  String get groupRoleMember => 'Mitglied';

  @override
  String get groupsTitle => 'Deine Gruppen';

  @override
  String get groupsNew => 'Neue Gruppe';

  @override
  String get groupsEmpty => 'Du bist noch in keiner Gruppe.';

  @override
  String get groupFallbackName => 'Gruppe';

  @override
  String get groupsCopyRecipes => 'Rezepte kopieren';

  @override
  String get groupsShareInvite => 'Einladung teilen';

  @override
  String get groupsIngredients => 'Zutaten';

  @override
  String get groupsPublicRecipes => 'Öffentliche Rezepte';

  @override
  String get groupsAppSettings => 'App-Einstellungen';

  @override
  String get groupsViewerGroups => 'Gruppen, deren Rezepte du ansehen kannst';

  @override
  String groupCreateFailed(String error) {
    return 'Die Gruppe konnte nicht erstellt werden: $error';
  }

  @override
  String get groupCreateTitle => 'Neue Gruppe erstellen';

  @override
  String get groupCreateSubtitle =>
      'Mit anderen Freunden, deiner Familie oder wem auch immer.';

  @override
  String get groupCreateFeatures => 'Was möchtet ihr nutzen?';

  @override
  String get groupCreateButton => 'Gruppe erstellen';

  @override
  String get joinOpenFailed =>
      'Beim Öffnen der Einladung ist etwas schiefgelaufen.';

  @override
  String get joinFailed => 'Beitritt zur Gruppe hat nicht geklappt.';

  @override
  String get joinInviteInvalid => 'Dieser Einladungslink ist ungültig.';

  @override
  String get joinInviteExpired => 'Dieser Einladungslink ist abgelaufen.';

  @override
  String get joinGroup => 'Gruppe beitreten';

  @override
  String get joinInvitedTo => 'Du wurdest eingeladen in';

  @override
  String joinMembersCount(int count) {
    return 'Mitglieder ($count)';
  }

  @override
  String get joinAdminTag => 'Admin';

  @override
  String get joinOpenGroup => 'Gruppe öffnen';

  @override
  String get joinInvitedToRecipes =>
      'Du wurdest eingeladen, die Rezepte anzusehen von';

  @override
  String get joinOpenRecipes => 'Rezepte öffnen';

  @override
  String get joinViewRecipes => 'Rezepte ansehen';

  @override
  String get commonTryAgain => 'Erneut versuchen';

  @override
  String get featureShoppingList => 'Einkaufsliste';

  @override
  String get featureRecipes => 'Rezepte';

  @override
  String get featureTodos => 'To-dos';

  @override
  String get featureMoney => 'Kosten teilen';

  @override
  String get featureShoppingListBlurb =>
      'Gemeinsame Listen, die für alle aktuell bleiben.';

  @override
  String get featureRecipesBlurb =>
      'Rezepte sammeln und gemeinsam Mahlzeiten planen.';

  @override
  String get featureTodosBlurb => 'Aufgaben in der Gruppe verteilen.';

  @override
  String get featureMoneyBlurb =>
      'Gemeinsame Ausgaben festhalten und aufteilen.';

  @override
  String onboardingDefaultGroupName(String name) {
    return 'Gruppe von $name';
  }

  @override
  String get authEnterPassword => 'Bitte gib dein Passwort ein.';

  @override
  String get authUserNotFound => 'Zu dieser E-Mail-Adresse gibt es kein Konto.';

  @override
  String get authWrongPassword => 'E-Mail-Adresse oder Passwort ist falsch.';

  @override
  String get authInvalidEmailShort => 'Ungültige E-Mail-Adresse.';

  @override
  String get authUserDisabled => 'Dieses Konto wurde deaktiviert.';

  @override
  String get authTooManyRequests =>
      'Zu viele Versuche. Bitte versuche es später noch einmal.';

  @override
  String get authSignInFailed =>
      'Anmeldung fehlgeschlagen. Bitte versuche es noch einmal.';

  @override
  String get onboardingInviteCopied => 'Einladungslink kopiert';

  @override
  String get onboardingAlmostThere => 'Fast geschafft!';

  @override
  String get onboardingJoinInfo =>
      'Um einer Gruppe beizutreten, muss dich jemand einladen. Lass dir einen Einladungslink schicken und öffne ihn, um der Gruppe beizutreten.';

  @override
  String get commonGotIt => 'Verstanden';

  @override
  String get authAnonymousDisabled =>
      'Die Anmeldung ohne Konto ist gerade deaktiviert. Bitte versuche es später noch einmal.';

  @override
  String get authStartFailed =>
      'Der Start hat nicht geklappt. Bitte versuche es noch einmal.';

  @override
  String get authSignUpFailed =>
      'Die Registrierung konnte nicht abgeschlossen werden. Bitte versuche es noch einmal.';

  @override
  String get onboardingCreateGroupFailed =>
      'Deine Gruppe konnte nicht erstellt werden. Bitte versuche es noch einmal.';

  @override
  String get authLogin => 'Anmelden';

  @override
  String get onboardingChooseName =>
      'Wähle den Namen, den die anderen in deiner Gruppe sehen:';

  @override
  String get onboardingNameHint => 'Der Name, den andere sehen';

  @override
  String onboardingNiceToMeetYou(String name) {
    return 'Schön, dich kennenzulernen, $name!';
  }

  @override
  String get onboardingDietaryQuestion =>
      'Hast du eine bestimmte Ernährungsweise? (optional)';

  @override
  String get onboardingHowToStart => 'Wie möchtest du starten?';

  @override
  String get onboardingNewGroupHint =>
      'Erstelle eine Gruppe und lade Freunde oder Familie ein.';

  @override
  String get onboardingJoinGroupHint =>
      'Du wurdest schon eingeladen? Tritt der Gruppe bei.';

  @override
  String get onboardingFirstGroup =>
      'Weitere Gruppen kannst du später erstellen, mit Freunden, Familie oder wem auch immer. Fangen wir mit der ersten an:';

  @override
  String get onboardingWhichFeatures =>
      'Welche Funktionen möchtet ihr in dieser Gruppe nutzen?';

  @override
  String onboardingGroupReady(String name) {
    return '„$name“ ist startklar!';
  }

  @override
  String get onboardingInviteBody =>
      'Gemeinsam macht Together Planner mehr Sinn. Lade Freunde oder Familie ein, indem du den Gruppenlink teilst: Wer ihn öffnet, kann beitreten und mit dir planen.';

  @override
  String get onboardingShareInvite => 'Einladungslink teilen';

  @override
  String get onboardingInviteLater =>
      'Einen Einladungslink kannst du jederzeit in den Gruppeneinstellungen erstellen.';

  @override
  String get onboardingTermsBefore => 'Mit dem Fortfahren stimmst du den ';

  @override
  String get onboardingTermsBetween => ' und der ';

  @override
  String get onboardingTermsAfter => ' zu.';

  @override
  String get commonBack => 'Zurück';

  @override
  String get onboardingStart => 'Gemeinsam planen';

  @override
  String get commonDone => 'Fertig';

  @override
  String get onboardingSkip => 'Erst mal überspringen';

  @override
  String get onboardingSaveContinue => 'Speichern & weiter';

  @override
  String get commonContinue => 'Weiter';

  @override
  String get onboardingInvitedBanner =>
      'Du wurdest in eine Gruppe eingeladen: Erstelle ein Konto oder melde dich an, um beizutreten.';

  @override
  String get onboardingCreateToJoin => 'Konto erstellen und beitreten';

  @override
  String get onboardingHaveAccount => 'Ich habe schon ein Konto';

  @override
  String shoppingAdded(String name) {
    return '$name hinzugefügt';
  }

  @override
  String shoppingAddedAnother(String name) {
    return 'Noch mal $name hinzugefügt';
  }

  @override
  String shoppingAddFailed(String name) {
    return '„$name“ konnte nicht hinzugefügt werden';
  }

  @override
  String get groupSwitchTitle => 'Schneller die Gruppe wechseln';

  @override
  String get groupSwitchBody =>
      'Halte den Tab „Mehr“ gedrückt, zieh den Finger auf eine Gruppe und lass los, um zu wechseln.';

  @override
  String get navMore => 'Mehr';

  @override
  String get homeNoGroup =>
      'Du bist noch in keiner Gruppe. Lass dir einen Einladungslink schicken oder erstelle unten deine eigene Gruppe.';

  @override
  String get homeProfileSettings => 'Profileinstellungen';

  @override
  String homeComingSoon(String feature) {
    return '$feature kommt bald';
  }

  @override
  String get updateStoreFailed => 'Der Store konnte nicht geöffnet werden';

  @override
  String get updateRequired => 'Update erforderlich';

  @override
  String get updateRequiredBody =>
      'Diese Version der App wird nicht mehr unterstützt. Bitte aktualisiere sie, um weiterzumachen.';

  @override
  String updateVersions(String installed, String required) {
    return 'Installiert $installed · erforderlich $required';
  }

  @override
  String updateOpenStore(String store) {
    return '$store öffnen';
  }

  @override
  String get commonUndo => 'Rückgängig';

  @override
  String get dateTomorrow => 'Morgen';

  @override
  String get aiLimitReached =>
      'Du hast alle KI-Erstellungen für diesen Monat aufgebraucht. Dein Kontingent wird zum Monatsanfang zurückgesetzt.';

  @override
  String get aiNotInPlan =>
      'Diese KI-Funktion ist in deinem aktuellen Tarif nicht enthalten.';

  @override
  String get aiPlanCopyPublic => 'Öffentliche Rezepte kopieren';

  @override
  String get aiPlanSearch => 'Suchvorschläge';

  @override
  String get aiPlanGeneration => 'Rezepte erstellen';

  @override
  String aiPlanPerMonth(int count) {
    return '$count/Monat';
  }

  @override
  String get aiPlanNewInMealPlans => 'Neue Rezepte in Essensplänen';

  @override
  String get aiPlanImageGeneration => 'Bilder erstellen';

  @override
  String get aiPlanImageEnhancement => 'Bilder verbessern';

  @override
  String get aiPlanPlans => 'Tarife';

  @override
  String get aiPlanFootnote =>
      '* Hat jemand in deiner Gruppe Smart oder höher, ist der smarte Essensplaner für alle in dieser Gruppe freigeschaltet.';

  @override
  String aiPlanUnlimited(int used) {
    return 'Unbegrenzte Erstellungen, $used in diesem Monat genutzt';
  }

  @override
  String get aiPlanNoGeneration =>
      'Dieser Tarif enthält keine KI-Rezepterstellung';

  @override
  String aiPlanRemaining(int remaining, int limit) {
    return 'Noch $remaining von $limit Erstellungen in diesem Monat';
  }

  @override
  String get aiPlanYourPlan => 'Dein Tarif';

  @override
  String get aiPlanFeature => 'Funktion';

  @override
  String get shoppingEmpty1 => 'Nichts auf der Liste.';

  @override
  String get shoppingEmpty2 => 'Im Korb hallt es.';

  @override
  String get shoppingEmpty3 => 'Nicht mal eine Zitrone hier drin.';

  @override
  String get shoppingEmpty4 => 'Verdächtig leer.';

  @override
  String get shoppingEmpty5 => 'Ein leeres Blatt. Oder ein leerer Kühlschrank.';

  @override
  String get shoppingEmpty6 => 'Das Abendessen ist bisher nur ein Gerücht.';

  @override
  String get shoppingEmptyHint => 'Füge unten etwas hinzu';

  @override
  String get shoppingItem => 'Artikel';

  @override
  String shoppingItemRemoved(String name) {
    return '$name entfernt';
  }

  @override
  String shoppingItemsRemoved(int count) {
    return '$count Artikel entfernt';
  }

  @override
  String get shoppingAddHint => 'Zur Einkaufsliste hinzufügen';

  @override
  String get shoppingSourcesTitle => 'Woher das kommt';

  @override
  String get shoppingSourcesNone => 'Dieser Artikel stammt aus keinem Rezept.';

  @override
  String get shoppingAddedByYou => 'Von dir hinzugefügt';

  @override
  String get shoppingRestAddedByYou => 'Rest von dir hinzugefügt';

  @override
  String shoppingAddedBy(String name) {
    return 'Von $name hinzugefügt';
  }

  @override
  String shoppingRestAddedBy(String name) {
    return 'Rest von $name hinzugefügt';
  }

  @override
  String get shoppingItemName => 'Name';

  @override
  String get shoppingItemDescription => 'Beschreibung';

  @override
  String get shoppingItemAmount => 'Menge';

  @override
  String get ingredientAddHint => 'Artikel hinzufügen…';

  @override
  String get ingredientAddFailed =>
      'Der Artikel konnte nicht hinzugefügt werden';

  @override
  String get ingredientLastDone => 'Zuletzt abgehakt';

  @override
  String get ingredientStartTyping => 'Tippe, um einen Artikel hinzuzufügen.';

  @override
  String get adminDeleteIngredientQuestion => 'Zutat löschen?';

  @override
  String commonError(String error) {
    return 'Fehler: $error';
  }

  @override
  String get adminIconRegenerating => 'Icon wird neu erstellt…';

  @override
  String get adminBackfillQuestion => '„suggest“ nachtragen?';

  @override
  String get adminBackfillBody =>
      'Ordnet jede Zutat ohne suggest-Wert stapelweise per KI ein. Von Hand gesetzte Werte werden nie überschrieben. Kostet Tokens.';

  @override
  String get adminRun => 'Starten';

  @override
  String get adminBackfilling => 'Wird nachgetragen…';

  @override
  String adminBackfillResult(String updated, String remaining) {
    return '$updated aktualisiert, $remaining übrig';
  }

  @override
  String get adminBackfill => '„suggest“ nachtragen';

  @override
  String get commonSearch => 'Suchen';

  @override
  String get commonSaved => 'Gespeichert';

  @override
  String get adminEditIngredient => 'Zutat bearbeiten';

  @override
  String adminNameIn(String language) {
    return 'Name ($language)';
  }

  @override
  String adminSynonymsIn(String language) {
    return 'Synonyme ($language)';
  }

  @override
  String get adminDefaultUnit => 'Standardeinheit';

  @override
  String get adminSuggestWhileTyping => 'Beim Tippen vorschlagen';

  @override
  String get adminSuggestWhileTypingHint =>
      'An für alles, was es im Supermarkt oder in der Drogerie gibt. Aus für Dinge, die nie in den Einkaufskorb kommen (Kühlschrank, Schüssel, Kleidung); sie werden trotzdem gefunden, wenn der Name vollständig eingegeben wird.';

  @override
  String get adminRegenerateIcon => 'Icon neu erstellen';

  @override
  String get recipeUnnamed => 'Unbenanntes Rezept';

  @override
  String get recipeReadingLink => 'Link wird gelesen…';

  @override
  String get swipeYourTurn => 'Du bist dran';

  @override
  String swipeWaitingFor(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Warten auf $count Personen',
      one: 'Warten auf 1 Person',
    );
    return '$_temp0';
  }

  @override
  String get swipeResultsIn => 'Ergebnis ist da';

  @override
  String get mealPlannerTileLabel => 'Smarter\nEssensplaner';

  @override
  String durationMin(int minutes) {
    return '$minutes Min.';
  }

  @override
  String get swipeLoveIt => 'Liebe ich';

  @override
  String get swipeYes => 'Ja';

  @override
  String get swipeNo => 'Nein';

  @override
  String get recipeAddToShoppingList => 'Zur Einkaufsliste hinzufügen';

  @override
  String get commonSkip => 'Überspringen';

  @override
  String get recipeNoSteps => 'Keine Schritte vorhanden.';

  @override
  String get recipeGenerating => 'Rezept wird erstellt…';

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String durationMinutesShort(int minutes) {
    return '$minutes Min.';
  }

  @override
  String get recipeCreateEnterText => 'Bitte gib etwas ein';

  @override
  String get recipeCreateTooShort => 'Bitte gib mindestens 3 Zeichen ein';

  @override
  String get recipeNew => 'Neues Rezept';

  @override
  String get recipeCreateFieldAi => 'Name, Idee oder Link';

  @override
  String get recipeCreateHint => 'z. B. Omas Lasagne';

  @override
  String get recipeCreateHintAi => 'z. B. Omas Lasagne oder ein Link';

  @override
  String get aiLimitReachedShort =>
      'Du hast alle KI-Erstellungen für diesen Monat aufgebraucht.';

  @override
  String get recipeCreateFromWebsite => 'Rezept von Website erstellen';

  @override
  String get recipeCreateEmpty => 'Leeres Rezept erstellen';

  @override
  String get recipeCreateWithAi => 'Mit KI erstellen';

  @override
  String get recipeGenerateNeedsName => 'Gib dem Rezept zuerst einen Namen';

  @override
  String get recipeGenerateFromNameHint =>
      'Schreibt Zutaten, Schritte und ein Bild passend zum Namen.';

  @override
  String get recipeAddButton => 'Neues Rezept';

  @override
  String get recipeAddFromLink => 'Aus Link erstellen';

  @override
  String get recipeCreateFromPhotos => 'Aus Fotos erstellen';

  @override
  String get swipeDragHere => 'Rezept hierher ziehen';

  @override
  String get swipeNothingPlanned => 'Nichts geplant';

  @override
  String swipeLoved(String name) {
    return '$name liebt das';
  }

  @override
  String swipeLiked(String name) {
    return '$name mag das';
  }

  @override
  String get recipeSuggestions => 'Vorschläge';

  @override
  String get recipesEmptyPlusContinued => 'tippe auf + für eigene Rezepte';

  @override
  String get recipesEmptyPlus =>
      'Tippe auf +, um ein eigenes Rezept hinzuzufügen';

  @override
  String get recipesEmptyTitle => 'Hier ist es noch ganz leer!';

  @override
  String get recipesEmptyBody => 'Diese Gruppe hat noch keine Rezepte.';

  @override
  String get recipesEmptyTryPlanner =>
      'Probier oben den smarten Essensplaner aus';

  @override
  String get recipesEmptyCopyContinued =>
      'kopiere Rezepte aus einer anderen Gruppe';

  @override
  String get recipesEmptyCopy => 'Rezepte aus einer anderen Gruppe kopieren';

  @override
  String get recipesEmptyShare =>
      'oder teile einen Link, ein Bild oder ein Video\naus sozialen Medien mit der App.';

  @override
  String get recipesShareTip =>
      'Schon gewusst? Du kannst Rezepte auch hinzufügen, indem du bei einer Website, einem Bild oder einem Social-Media-Video auf Teilen klickst und Together Planner auswählst.';

  @override
  String get recipeDeleteFailed => 'Das Rezept konnte nicht gelöscht werden.';

  @override
  String get recipeDeleteNotAllowed =>
      'Nur die Admins der Gruppe und wer das Rezept hinzugefügt hat, können es löschen. Admins können das in den Gruppeneinstellungen ändern.';

  @override
  String get recipeSaveFailed => 'Das Rezept konnte nicht gespeichert werden.';

  @override
  String get recipeGenerateFailed => 'Das Rezept konnte nicht erstellt werden.';

  @override
  String get recipeAdoptFailed => 'Das Rezept konnte nicht übernommen werden.';

  @override
  String recipePhotosCapped(int count) {
    return 'Nur die ersten $count Fotos werden verwendet.';
  }

  @override
  String get mealPlanShoppingFailed =>
      'Die Einkaufsliste konnte nicht aktualisiert werden.';

  @override
  String get mealPlanShoppingNothing =>
      'Nichts hinzuzufügen. Diese Rezepte haben keine Zutaten.';

  @override
  String get recipeServings => 'Portionen';

  @override
  String get recipeSearchHint => 'Rezepte suchen';

  @override
  String get sharedSelectGroupFirst =>
      'Wähle zuerst eine eigene Gruppe aus oder erstelle eine.';

  @override
  String get sharedUpdateFailed =>
      'Das Rezept konnte nicht aktualisiert werden.';

  @override
  String get sharedLeaveQuestion => 'Rezepte nicht mehr ansehen?';

  @override
  String get sharedLeaveBody => 'Du kannst später erneut eingeladen werden.';

  @override
  String get sharedLeave => 'Verlassen';

  @override
  String get sharedNoRecipes => 'Noch keine Rezepte vorhanden.';

  @override
  String get sharedNoDestGroup => 'Keine Gruppe zum Kopieren vorhanden.';

  @override
  String get recipeRejectedInappropriate =>
      'Daraus lässt sich kein Rezept erstellen.';

  @override
  String get recipeRejectedNotRecipe =>
      'Das sieht nicht nach einem Gericht oder Rezept aus. Versuch es mit einem Gericht, einer Zutat oder einem Rezeptfoto bzw. -link.';

  @override
  String get recipeGenerationUnfinished =>
      'Das Rezept konnte nicht fertig erstellt werden.';

  @override
  String get recipeAddIngredientHint => 'Zutat hinzufügen…';

  @override
  String get recipeEnhanceImageFailed =>
      'Das Bild konnte nicht verbessert werden.';

  @override
  String get recipeRotateImageFailed => 'Das Bild konnte nicht gedreht werden.';

  @override
  String get recipeGenerateImageFailed =>
      'Es konnte kein Bild erstellt werden.';

  @override
  String get recipeGenerateIngredientsFailed =>
      'Es konnten keine Zutaten erstellt werden.';

  @override
  String get recipeGenerateStepsFailed =>
      'Es konnten keine Schritte erstellt werden.';

  @override
  String recipeShareText(String link) {
    return 'Schau dir dieses Rezept im Together Planner an: $link';
  }

  @override
  String recipeShareTextNamed(String name, String link) {
    return 'Schau dir „$name“ im Together Planner an: $link';
  }

  @override
  String get recipeShareSubject => 'Rezept aus dem Together Planner';

  @override
  String get recipeShareFailed => 'Das Rezept konnte nicht geteilt werden.';

  @override
  String get recipeViewerEduTitle => 'Alle Rezepte auf einmal teilen';

  @override
  String get recipeViewerEduBody =>
      'Du teilst viele Rezepte einzeln? Lade stattdessen jemanden als Rezept-Betrachter ein. Diese Person kann alle Rezepte dieser Gruppe ansehen und jedes davon in die eigenen Rezepte übernehmen.';

  @override
  String get recipeViewerEduInvite => 'Betrachter einladen';

  @override
  String recipeSaveToGroup(String group) {
    return 'In Rezepte von $group speichern';
  }

  @override
  String get recipeSaveToOwn => 'In eigenen Rezepten speichern';

  @override
  String get recipeShare => 'Rezept teilen';

  @override
  String get recipeDeletePublicTitle => 'Öffentliches Rezept löschen';

  @override
  String get recipeDeletePublicBody =>
      'Möchtest du dieses öffentliche Rezept wirklich löschen? Das lässt sich nicht rückgängig machen.';

  @override
  String get recipeDeleteTitle => 'Rezept löschen';

  @override
  String get recipeDeleteBody =>
      'Möchtest du dieses Rezept wirklich löschen? Das lässt sich nicht rückgängig machen.';

  @override
  String get recipeNameHint => 'Name des Rezepts';

  @override
  String get recipeTagsHint => '#tag1 #tag2…';

  @override
  String get recipeGenerateWithAi => 'Mit KI erstellen';

  @override
  String get recipeClearAll => 'Alle entfernen';

  @override
  String recipeScaleTo(String servings) {
    return 'Mengen auf $servings Portionen umrechnen';
  }

  @override
  String recipeServingsCount(num count, String servings) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$servings Portionen',
      one: '$servings Portion',
    );
    return '$_temp0';
  }

  @override
  String get recipeAddIngredient => 'Zutat hinzufügen';

  @override
  String get recipeSteps => 'Zubereitung';

  @override
  String get recipeAddStep => 'Schritt hinzufügen';

  @override
  String get recipeEnhanceWithAi => 'Mit KI verbessern';

  @override
  String get recipeRotate => 'Drehen';

  @override
  String get recipePrepNoteHint => 'Zubereitungshinweis…';

  @override
  String get recipeAiBadge => 'KI';

  @override
  String get styleQuickEasy => 'Schnell & einfach';

  @override
  String get styleHighProtein => 'Proteinreich';

  @override
  String get styleComfortFood => 'Soulfood';

  @override
  String get styleBudget => 'Günstig';

  @override
  String get styleOnePot => 'One-Pot / wenig Aufwand';

  @override
  String get styleMealPrep => 'Gut vorzubereiten';

  @override
  String swipeThinCollection(int count, int deckSize) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Du hast nur $count eigene Rezepte zum Durchwischen. Für so viele Tage empfehlen wir etwa $deckSize.',
      one:
          'Du hast nur 1 eigenes Rezept zum Durchwischen. Für so viele Tage empfehlen wir etwa $deckSize.',
    );
    return '$_temp0';
  }

  @override
  String get swipeAlreadyRunning =>
      'In dieser Gruppe läuft bereits eine Abstimmung.';

  @override
  String get swipeNotEnoughRecipes =>
      'Es gibt noch nicht genug Rezepte für eine Abstimmung.';

  @override
  String get swipeStartFailed =>
      'Die Abstimmung konnte nicht gestartet werden. Bitte versuche es noch einmal.';

  @override
  String get mealPlanHowManyDays => 'Wie viele Tage?';

  @override
  String get mealPlanAddSide => 'Beilage dazunehmen';

  @override
  String get mealPlanHowManyPeople => 'Für wie viele Personen?';

  @override
  String get mealPlanStyle => 'Stil';

  @override
  String get mealPlanNotesHint =>
      'Sonst noch was? z. B. „Zucchini aufbrauchen“…';

  @override
  String get swipeWhosSwiping => 'Wer stimmt mit ab?';

  @override
  String get swipeRecipePool => 'Rezeptauswahl';

  @override
  String get swipeIncludePublic => 'Öffentliche Rezepte einbeziehen';

  @override
  String get swipeIncludePublicHint =>
      'Hauptgerichte aus der Community untermischen';

  @override
  String get mealPlanTitle => 'Die nächsten Tage planen';

  @override
  String get swipeStart => 'Abstimmung starten';

  @override
  String get mealPlanGenerate => 'Plan erstellen';

  @override
  String get mealPlanSideFailed =>
      'Diesmal konnte keine Beilage hinzugefügt werden.';

  @override
  String get mealPlanNoOtherExtra =>
      'Gerade wurde keine andere Ergänzung gefunden.';

  @override
  String get mealPlanSwapExtraFailed =>
      'Die Ergänzung konnte nicht getauscht werden. Bitte versuche es noch einmal.';

  @override
  String get mealPlanAlreadyPlanned =>
      'Dieser Zeitraum ist bereits komplett verplant.';

  @override
  String get mealPlanGenerateFailed =>
      'Es konnte kein Plan erstellt werden. Bitte versuche es noch einmal.';

  @override
  String get mealPlanSwapDayFailed =>
      'Dieser Tag konnte nicht getauscht werden. Bitte versuche es noch einmal.';

  @override
  String get mealPlanAdding => 'Plan wird übernommen…';

  @override
  String get mealPlanCreateFailed =>
      'Beim Erstellen deines Plans ist etwas schiefgelaufen.';

  @override
  String get mealPlanYourPlan => 'Dein Essensplan';

  @override
  String get mealPlanConfirm => 'Passt! In den Kochplan übernehmen';

  @override
  String get mealPlanFindingExtra => 'Ergänzung wird gesucht…';

  @override
  String get mealPlanLoading1 => 'Gerichte werden ausgewählt…';

  @override
  String get mealPlanLoading2 => 'Die Woche wird abgestimmt…';

  @override
  String get mealPlanLoading3 => 'Etwas Abwechslung kommt dazu…';

  @override
  String get mealPlanLoading4 => 'Fast fertig…';

  @override
  String get mealPlanAdditionallyQuestion => 'Zusätzlich?';

  @override
  String get mealPlanAdditionally => 'Zusätzlich';

  @override
  String get mealPlanNotAdded => 'Nicht hinzugefügt';

  @override
  String mealPlanAlongside(String day) {
    return '$day, zusätzlich';
  }

  @override
  String get mealPlanOtherExtra => 'Andere Ergänzung vorschlagen';

  @override
  String get mealPlanRegenerateDay => 'Diesen Tag neu planen';

  @override
  String get mealPlanDontAddExtra => 'Diese Ergänzung nicht hinzufügen';

  @override
  String get mealPlanSkipDay => 'Diesen Tag auslassen';

  @override
  String get mealPlanSkipped => 'Ausgelassen';

  @override
  String get mealPlanRestore => 'Wiederherstellen';

  @override
  String get swipeLoadFailed => 'Diese Abstimmung konnte nicht geladen werden.';

  @override
  String get swipeClosedTitle => 'Diese Abstimmung wurde beendet';

  @override
  String get swipeClosedBody =>
      'Jemand hat sie abgebrochen, oder sie ist abgelaufen, bevor alle abgestimmt haben.';

  @override
  String get swipeNotParticipantTitle => 'Nicht Teil dieser Abstimmung';

  @override
  String get swipeNotParticipantBody =>
      'Du warst beim Start dieser Abstimmung nicht dabei.';

  @override
  String get swipeSaveFailed =>
      'Deine Auswahl konnte nicht gespeichert werden. Bitte versuche es noch einmal.';

  @override
  String swipeProgress(int done, int total) {
    return '$done von $total';
  }

  @override
  String get swipeUpHint => 'Nach oben wischen für „Liebe ich“';

  @override
  String get swipePicksIn => 'Deine Auswahl ist gespeichert';

  @override
  String swipePicksInBody(int done, int total) {
    return '$done von $total haben abgestimmt. Du bekommst Bescheid, sobald das Ergebnis da ist.';
  }

  @override
  String get swipeWaitingOnSomeone =>
      'Wartest du auf jemanden, der nicht abstimmt?';

  @override
  String get swipeCloseNow => 'Abstimmung jetzt beenden';

  @override
  String get swipeCloseQuestion => 'Abstimmung beenden?';

  @override
  String swipeCloseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Personen haben noch nicht abgestimmt. Ihre Auswahl zählt dann nicht.',
      one: '1 Person hat noch nicht abgestimmt. Ihre Auswahl zählt dann nicht.',
    );
    return '$_temp0';
  }

  @override
  String get swipeClose => 'Beenden';

  @override
  String get swipeResultsLoadFailed =>
      'Das Ergebnis konnte nicht geladen werden.';

  @override
  String get swipeConfirmedByOther =>
      'Jemand anderes hat den Plan gerade bestätigt.';

  @override
  String get swipeDiscardQuestion => 'Diese Abstimmung verwerfen?';

  @override
  String swipeDiscardBodyOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Es wird nichts geplant, und die Auswahl von dir und $count weiteren Personen geht verloren. Du kannst jederzeit eine neue Runde starten.',
      one:
          'Es wird nichts geplant, und die Auswahl von dir und 1 weiteren Person geht verloren. Du kannst jederzeit eine neue Runde starten.',
    );
    return '$_temp0';
  }

  @override
  String get swipeDiscardBody =>
      'Es wird nichts geplant und deine Auswahl geht verloren. Du kannst jederzeit eine neue Runde starten.';

  @override
  String get swipeKeep => 'Behalten';

  @override
  String get swipeDiscard => 'Verwerfen';

  @override
  String get swipeDiscardFailed =>
      'Die Abstimmung konnte nicht verworfen werden. Bitte versuche es noch einmal.';

  @override
  String get swipeEveryoneLoved => 'Alle lieben es';

  @override
  String get swipeEveryoneLiked => 'Alle mögen es';

  @override
  String get swipeAFavourite => 'Ein Favorit';

  @override
  String swipeLikedBy(int count) {
    return '$count mögen es';
  }

  @override
  String get swipeResults => 'Ergebnis';

  @override
  String get swipeDropToRemove =>
      'Rezept hier ablegen, um es von seinem Tag zu entfernen';

  @override
  String get swipeThePlan => 'Der Plan';

  @override
  String get swipeDiscardTooltip => 'Abstimmung verwerfen';

  @override
  String get swipeNoAgreementTitle => 'Diesmal keine Einigung';

  @override
  String get swipeNoAgreementBody =>
      'Niemand hat etwas nach rechts gewischt, daher gibt es nichts zu planen. Starte jederzeit eine neue Runde.';

  @override
  String swipeAddDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage in den Plan übernehmen',
      one: '1 Tag in den Plan übernehmen',
    );
    return '$_temp0';
  }

  @override
  String get swipeApproveForEveryone => 'Für alle bestätigen';

  @override
  String get swipeAlsoLiked => 'Ebenfalls gemocht';

  @override
  String swipeAlsoLikedCount(int count) {
    return 'Ebenfalls gemocht ($count)';
  }

  @override
  String get swipeDragToSwap => 'Am Griff ziehen, um zu tauschen.';

  @override
  String get swipePlanAdded => 'Dieser Plan steht jetzt in eurem Kochplan.';

  @override
  String swipePlanConfirmedBy(String name) {
    return '$name hat diesen Plan bestätigt. Er steht schon in eurem Kochplan.';
  }

  @override
  String get recipeCategoryMainDish => 'Hauptgericht';

  @override
  String get recipeCategorySideDish => 'Beilage';

  @override
  String get recipeCategoryBreakfast => 'Frühstück';

  @override
  String get recipeCategorySnack => 'Snack';

  @override
  String get recipeCategoryBaking => 'Backen';

  @override
  String get recipeCategoryDessert => 'Dessert';

  @override
  String get recipeCategorySauce => 'Soße & Dip';

  @override
  String get recipeCategoryDrink => 'Getränk';

  @override
  String adminCategorised(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte kategorisiert.',
      one: '1 Rezept kategorisiert.',
    );
    return '$_temp0';
  }

  @override
  String adminCategorisedWithFailures(int count, int failed) {
    return '$count Rezepte kategorisiert, $failed konnten nicht eingeordnet werden.';
  }

  @override
  String adminBackfillFailed(String error) {
    return 'Nachtragen fehlgeschlagen: $error';
  }

  @override
  String get adminBackfillCategories => 'Fehlende Kategorien nachtragen';

  @override
  String get adminAllCategories => 'Alle Kategorien';

  @override
  String get adminUncategorized => 'Ohne Kategorie';

  @override
  String get adminGenerateImage => 'Bild erstellen';

  @override
  String adminResolved(String count, String total) {
    return '$count/$total Zutaten zugeordnet';
  }

  @override
  String get adminResolveFailed =>
      'Die Zutaten konnten nicht zugeordnet werden.';

  @override
  String get adminResolveIngredients => 'Zutaten zuordnen';

  @override
  String get authPasswordLength => 'Mindestens 8 Zeichen';

  @override
  String get authPasswordUppercase => 'Ein Großbuchstabe';

  @override
  String get authPasswordLowercase => 'Ein Kleinbuchstabe';

  @override
  String get authPasswordNumber => 'Eine Ziffer';

  @override
  String get authPassword => 'Passwort';

  @override
  String get authHidePassword => 'Passwort verbergen';

  @override
  String get authShowPassword => 'Passwort anzeigen';

  @override
  String get authConfirmPassword => 'Passwort bestätigen';

  @override
  String get authPasswordsDontMatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get shoppingNewTag => 'neu';

  @override
  String sharedCopyingTo(String group) {
    return 'Kopieren nach: $group';
  }

  @override
  String get moneyByYou => 'dir';

  @override
  String get portionsTitle => 'Portionen anpassen';

  @override
  String get portionsHint =>
      'Gib die Portionen ein oder die Menge einer Zutat. Alles andere passt sich an.';
}
