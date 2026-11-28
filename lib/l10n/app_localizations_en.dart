// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Managevity';

  @override
  String get appSubtitle => 'Unofficial client for Sportivity';

  @override
  String get disclaimer => 'Not affiliated with or endorsed by b.o.s.s. or Sportivity.';

  @override
  String get loginUser => 'Email or username';

  @override
  String get loginPassword => 'Password';

  @override
  String get loginShowPassword => 'Show password';

  @override
  String get loginHidePassword => 'Hide password';

  @override
  String get loginRemember => 'Stay signed in';

  @override
  String get loginRememberHint =>
      'Stores your password in this device\'s keychain so an expired session renews itself.';

  @override
  String get loginRememberWeb =>
      'Keeps your password in this browser, encrypted, so you stay signed in. Leave this off on a computer you share.';

  @override
  String get loginButton => 'Sign in';

  @override
  String get loginForgot => 'Forgot password?';

  @override
  String get loginForgotSent => 'Request sent. Check your email.';

  @override
  String get loginForgotNeedsUser => 'Enter your email or username first.';

  @override
  String get fieldRequired => 'Required';

  @override
  String get locationTitle => 'Choose your location';

  @override
  String get locationNone => 'No locations found.';

  @override
  String get tabSchedule => 'Schedule';

  @override
  String get tabMyLessons => 'My lessons';

  @override
  String get tabBusy => 'Busyness';

  @override
  String get tabMore => 'More';

  @override
  String get today => 'Today';

  @override
  String get scheduleEmpty => 'No lessons on this day.';

  @override
  String get scheduleFilter => 'Filter by activity';

  @override
  String get scheduleFilterAll => 'All';

  @override
  String scheduleEarlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count earlier lessons',
      one: '1 earlier lesson',
    );
    return '$_temp0';
  }

  @override
  String get scheduleNoMoreToday => 'No more lessons today.';

  @override
  String get schedulePickDate => 'Other date';

  @override
  String get scheduleNextLesson => 'Your next lesson';

  @override
  String get myLessonsEmpty => 'You have no booked lessons.';

  @override
  String get lessonBook => 'Book';

  @override
  String get lessonJoinWaitingList => 'Join waiting list';

  @override
  String get lessonCancel => 'Cancel booking';

  @override
  String get lessonCancelConfirm => 'Cancel this booking?';

  @override
  String get lessonBooked => 'Booked';

  @override
  String get lessonWaitingList => 'Waiting list';

  @override
  String get lessonFull => 'Full';

  @override
  String get lessonAttended => 'Attended';

  @override
  String get lessonPast => 'This lesson is over.';

  @override
  String get lessonStarted => 'This lesson has already started.';

  @override
  String get lessonTrainer => 'Trainer';

  @override
  String get lessonRoom => 'Room';

  @override
  String get lessonLike => 'Favourite';

  @override
  String get lessonBuyTitle => 'This lesson costs money';

  @override
  String get lessonBuyUnknownAmount =>
      'This lesson is not covered by your membership. Booking it means you will be charged.';

  @override
  String get lessonBuyConfirm => 'Buy and book';

  @override
  String get actionDone => 'Done';

  @override
  String get actionFailed => 'Failed';

  @override
  String get back => 'Back';

  @override
  String get retry => 'Retry';

  @override
  String get close => 'Close';

  @override
  String get save => 'Save';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get busyTitle => 'Busyness';

  @override
  String get busyEmpty => 'No busyness data.';

  @override
  String get busyWeek => 'Typical week';

  @override
  String get busyDay => 'Today by hour';

  @override
  String get moreNews => 'News';

  @override
  String get moreNotifications => 'Notifications';

  @override
  String get moreInvoices => 'Invoices';

  @override
  String get moreProfile => 'My details';

  @override
  String get moreMemberships => 'Memberships';

  @override
  String get moreFavourites => 'Favourite lessons';

  @override
  String get moreContact => 'Contact';

  @override
  String get moreRules => 'House rules';

  @override
  String get moreSync => 'Calendar sync';

  @override
  String get moreLocation => 'Change location';

  @override
  String get moreLogout => 'Sign out';

  @override
  String get logoutConfirmTitle => 'Sign out?';

  @override
  String get logoutConfirmBody =>
      'Your stored password and the offline copy of your lessons are removed from this device. Calendar sync is switched off; events that are already in your calendar stay there.';

  @override
  String get moreAbout => 'About this app';

  @override
  String get listEmpty => 'Nothing to show.';

  @override
  String get invoiceOpen => 'Open PDF';

  @override
  String get invoiceMail => 'Email to me';

  @override
  String get profileAddress => 'Address';

  @override
  String get profileHouseNumber => 'House number';

  @override
  String get profileAddition => 'Addition';

  @override
  String get profileZip => 'Postcode';

  @override
  String get profileCity => 'City';

  @override
  String get profilePhone => 'Phone';

  @override
  String get profileMobile => 'Mobile';

  @override
  String get profileBalance => 'Balance';

  @override
  String get profileSaved => 'Details saved';

  @override
  String get membershipActive => 'Active';

  @override
  String get membershipInactive => 'Inactive';

  @override
  String get membershipUntil => 'Runs until';

  @override
  String get membershipVisitsLeft => 'Visits left';

  @override
  String get membershipCreditsLeft => 'Booking credits left';

  @override
  String get membershipUnlimited => 'Unlimited';

  @override
  String get membershipAddons => 'Add-ons';

  @override
  String get membershipReadOnly =>
      'Freezing, cancelling and withdrawing are requests to your gym; it confirms them. Taking out or converting a membership goes through your gym.';

  @override
  String get syncTarget => 'Sync to';

  @override
  String get syncOff => 'Off';

  @override
  String get syncDevice => 'Calendar on this device';

  @override
  String get syncDeviceHint =>
      'A calendar account on your phone, for example a Nextcloud calendar via DAVx5.';

  @override
  String get syncCalDav => 'CalDAV (Nextcloud)';

  @override
  String get syncCalDavHint => 'Straight to the server, without going through the device.';

  @override
  String get syncServerUrl => 'Server URL';

  @override
  String get syncServerUrlHint => 'https://cloud.example.org';

  @override
  String get syncUsername => 'Username';

  @override
  String get syncAppPassword => 'App password';

  @override
  String get syncAppPasswordHint =>
      'Create an app password in Nextcloud under Settings → Security. Do not use your normal password.';

  @override
  String get syncFindCalendars => 'Find calendars';

  @override
  String get syncChooseCalendar => 'Choose a calendar';

  @override
  String get syncNoCalendars => 'No writable calendars found.';

  @override
  String get syncCurrent => 'Current calendar';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncLastRun => 'Last sync';

  @override
  String get syncNever => 'Never';

  @override
  String get syncExplain =>
      'One way: your booked lessons appear in the calendar and disappear when cancelled. The app only touches events it created itself.';

  @override
  String get syncDemoNote => 'The demo does not write to your calendar.';

  @override
  String get syncFailing => 'The last sync failed';

  @override
  String get syncWebNeedsProxy =>
      'In the browser CalDAV only works if this site\'s administrator configured a Nextcloud server.';

  @override
  String syncResult(int created, int updated, int deleted) {
    return '$created new, $updated updated, $deleted removed';
  }

  @override
  String lessonSpotsFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spots free',
      one: '1 spot free',
      zero: 'No spots free',
    );
    return '$_temp0';
  }

  @override
  String lessonGoing(int count) {
    return '$count going';
  }

  @override
  String lessonBuyAmount(String amount) {
    return 'This lesson is not covered by your membership and costs $amount.';
  }

  @override
  String get busyMorning => 'Morning';

  @override
  String get busyAfternoon => 'Afternoon';

  @override
  String get busyEvening => 'Evening';

  @override
  String get busyQuiet => 'Quiet';

  @override
  String get busyNormal => 'Average';

  @override
  String get busyBusy => 'Busy';

  @override
  String get busyWeekHint => 'Compared with the busiest moment of the week.';

  @override
  String get invoiceFilterAll => 'All';

  @override
  String get invoiceFilterOpen => 'Outstanding';

  @override
  String get invoicesNoneOpen => 'Everything is paid.';

  @override
  String get invoiceStatusOpen => 'Outstanding';

  @override
  String get invoiceStatusPaid => 'Paid';

  @override
  String invoicesOpenTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices outstanding',
      one: '1 invoice outstanding',
    );
    return '$_temp0';
  }

  @override
  String get invoiceFetching => 'Fetching PDF…';

  @override
  String invoiceSavedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String get syncReminder => 'Reminder';

  @override
  String get syncReminderNone => 'None';

  @override
  String syncReminderMinutes(int minutes) {
    return '$minutes minutes before';
  }

  @override
  String get myLessonsUpcoming => 'Upcoming';

  @override
  String get myLessonsHistory => 'History';

  @override
  String get myLessonsHistoryEmpty => 'No earlier lessons found.';

  @override
  String get eventWaitingList => 'Note: you are on the waiting list.';

  @override
  String eventSpots(int max) {
    return 'Participants: at most $max';
  }

  @override
  String get moreSectionLessons => 'Lessons';

  @override
  String get moreSectionGym => 'Gym';

  @override
  String get moreSectionAccount => 'Account';

  @override
  String get moreSectionApp => 'App';

  @override
  String get lessonParticipants => 'Participants';

  @override
  String get lessonAbout => 'About this lesson';

  @override
  String lessonGoingOfMax(int count, int max) {
    return '$count of $max going';
  }

  @override
  String get membershipPrice => 'Price';

  @override
  String get membershipLocation => 'Location';

  @override
  String get invoiceChartTitle => 'Per month';

  @override
  String invoiceChartTotal(String amount, int months) {
    return '$amount in the last $months months';
  }

  @override
  String get invoiceChartPaid => 'Paid';

  @override
  String get invoiceChartOpen => 'Outstanding';

  @override
  String get errorNotLoggedIn => 'You are not signed in.';

  @override
  String get errorLoginFailed => 'Sign-in failed.';

  @override
  String get errorTokenRejected => 'Signed in, but the server rejects the session.';

  @override
  String get errorNetwork => 'No connection to the server.';

  @override
  String errorServer(int status) {
    return 'The server returned an error ($status).';
  }

  @override
  String get errorLessonNotFound => 'Lesson not found.';

  @override
  String get errorNoPdf => 'No PDF received.';

  @override
  String get errorCalendarUnavailable => 'The calendar is not available.';

  @override
  String get errorCalendarPermission => 'No access to the device calendar.';

  @override
  String get errorCalendarAuth => 'The calendar server rejects the credentials.';

  @override
  String get errorCalendarNotFound => 'No CalDAV server found at this address.';

  @override
  String errorCalendarFailed(int status) {
    return 'The calendar server returned an error ($status).';
  }

  @override
  String get refresh => 'Refresh';

  @override
  String get photoChange => 'Change photo';

  @override
  String get photoCamera => 'Take a photo';

  @override
  String get photoGallery => 'Choose from gallery';

  @override
  String get photoConfirmTitle => 'Use this photo?';

  @override
  String get photoConfirmBody =>
      'This replaces the ID photo your gym has of you. It may be used at the desk or the entrance gate to recognise you: pick a clear photo of your face.';

  @override
  String get photoUpload => 'Upload';

  @override
  String get photoUploaded => 'Photo updated';

  @override
  String get photoInvalid => 'This file is not an image that can be read.';

  @override
  String get errorUnexpected => 'Something unexpected went wrong. Please try again.';

  @override
  String errorRefreshFailed(String reason) {
    return 'Refresh failed: $reason';
  }

  @override
  String get demoBanner => 'Demo environment: made-up data, nothing is really booked.';

  @override
  String get offlineBanner => 'Offline: showing what was loaded earlier.';

  @override
  String syncFailedFor(String subject, String reason) {
    return '$subject: $reason';
  }

  @override
  String get syncRemoveFailed => 'Could not remove an event from the calendar';

  @override
  String get aboutTitle => 'About Managevity';

  @override
  String get aboutLink => 'About this app';

  @override
  String get aboutIntro =>
      'Book your gym classes and get them into your own calendar. An independent, open-source client for gyms that use Sportivity.';

  @override
  String get aboutFeatureDesktopTitle => 'Also on your computer';

  @override
  String get aboutFeatureDesktopBody =>
      'Not just a phone app: it runs on Android, on Linux, and in any browser on any computer. Same features everywhere, and wide screens get a layout that uses the space.';

  @override
  String get aboutFeaturePrivacyTitle => 'Privacy friendly';

  @override
  String get aboutFeaturePrivacyBody =>
      'No ads, no analytics, no tracking, and no server of our own: the app talks only to your gym\'s Sportivity server and, if you turn it on, to your own calendar. Paying happens in your browser, on your gym\'s payment page. Your password is kept in your device\'s keychain; a browser only keeps it if you ask it to, and then encrypted. The source code is open for anyone to check.';

  @override
  String get aboutFeatureCalendarTitle => 'Syncs to your calendar';

  @override
  String get aboutFeatureCalendarBody =>
      'Booked classes appear in your calendar and disappear when you cancel: straight to Nextcloud or any other CalDAV server, or to a calendar on your phone. With the trainer, the room, the address and an optional reminder. It only ever touches events it created itself.';

  @override
  String get aboutFeatureMoreTitle => 'And the rest';

  @override
  String get aboutFeatureMoreBody =>
      'Timetable with filters, waiting lists, favourites, your class history with who taught it, how busy the gym is, invoices as PDF with a monthly chart, your details and ID photo, news. Also your membership: bring a guest, switch add-ons, freeze or cancel, top up your credit, pay what is outstanding and browse what the gym offers, always after a question that shows what it means. Works offline with what was loaded earlier. Dutch and English, light and dark.';

  @override
  String get aboutDemoTitle => 'Try it without an account';

  @override
  String get aboutDemoBody =>
      'Sign in with username demo and password demo for a built-in demo with made-up data. Nothing is really booked.';

  @override
  String get aboutDemoButton => 'Open the demo';

  @override
  String get aboutLicences => 'Open-source licences';

  @override
  String get aboutSource => 'Free software under the GPL-3.0 licence.';

  @override
  String get aboutWebNote =>
      'In the web version, requests pass through the proxy of whoever hosts that website.';

  @override
  String get confirmSureTitle => 'Are you sure?';

  @override
  String get confirmIrreversible => 'This cannot be undone from the app.';

  @override
  String get moreGuests => 'Guests';

  @override
  String get guestsEmpty => 'No guests signed up.';

  @override
  String get guestsNotAllowed => 'You cannot bring a guest right now.';

  @override
  String get guestAdd => 'Sign up a guest';

  @override
  String get guestName => 'Name';

  @override
  String get guestNameRequired => 'Enter a name';

  @override
  String get guestEmail => 'Email (optional)';

  @override
  String get guestMobile => 'Mobile (optional)';

  @override
  String get guestDate => 'Date of visit';

  @override
  String guestAddConfirm(String name, String date) {
    return '$name is signed up as your guest for $date.';
  }

  @override
  String get guestRemove => 'Remove';

  @override
  String guestRemoveConfirm(String name) {
    return 'Remove $name from your guests?';
  }

  @override
  String get guestVisited => 'Visited';

  @override
  String get undo => 'Undo';

  @override
  String get profileLookup => 'Look up address';

  @override
  String get profileLookupNotFound => 'No address found for this postcode and house number.';

  @override
  String get profileGymTitle => 'Your gym and you';

  @override
  String get profileLanguage => 'Language of messages from your gym';

  @override
  String profileLanguageSaved(String language) {
    return 'The gym will write to you in $language.';
  }

  @override
  String languageName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'nl_NL': 'Dutch',
      'en_GB': 'English',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get optInTitle => 'Your gym may contact you by';

  @override
  String get optInEmail => 'Email and newsletters';

  @override
  String get optInCalls => 'Phone';

  @override
  String get optInWhatsapp => 'WhatsApp';

  @override
  String optInSaved(String what, String state) {
    String _temp0 = intl.Intl.selectLogic(state, {'on': 'on', 'other': 'off'});
    return 'Saved: $what $_temp0.';
  }

  @override
  String get balanceTitle => 'Credit';

  @override
  String get balanceTopUp => 'Top up';

  @override
  String get balanceTopUpChoose => 'How much do you want to add?';

  @override
  String balanceTopUpConfirm(String amount) {
    return 'You top up your credit by $amount.';
  }

  @override
  String get paymentInBrowser =>
      'You pay in your browser, on the payment page of your gym. Come back to the app afterwards.';

  @override
  String get paymentToPage => 'To the payment page';

  @override
  String get paymentOpened => 'Payment page opened. This screen refreshes when you come back.';

  @override
  String get paymentCouldNotOpen => 'The payment page could not be opened.';

  @override
  String get invoicesPay => 'Pay';

  @override
  String invoicesPayConfirm(String amount) {
    return 'You pay the outstanding amount of $amount.';
  }

  @override
  String get addonTurnOn => 'Turn on';

  @override
  String get addonTurnOff => 'Turn off';

  @override
  String get addonFrom => 'From';

  @override
  String addonConfirmOn(String name, String date) {
    return '$name is turned on from $date.';
  }

  @override
  String addonConfirmOff(String name, String date) {
    return '$name is turned off from $date.';
  }

  @override
  String addonPrice(String price) {
    return 'Price: $price';
  }

  @override
  String get addonServerSays => 'Your gym says:';

  @override
  String get addonMandatory => 'Required';

  @override
  String get confirm => 'Confirm';

  @override
  String get next => 'Next';

  @override
  String get membershipFreeze => 'Freeze';

  @override
  String get membershipCancel => 'Cancel membership';

  @override
  String get membershipWithdraw => 'Withdraw';

  @override
  String get membershipTerminated => 'Cancelled';

  @override
  String get changeReason => 'Reason';

  @override
  String get changeReasonRequired => 'Choose a reason';

  @override
  String get changeFrom => 'From';

  @override
  String get changeUntil => 'Until';

  @override
  String freezeConfirm(String name, String from, String until) {
    return '$name is frozen from $from up to and including $until.';
  }

  @override
  String cancelConfirm(String name, String date) {
    return 'You cancel $name as of $date.';
  }

  @override
  String withdrawConfirm(String name) {
    return 'You use your right of withdrawal for $name: the membership is dissolved.';
  }

  @override
  String changeReasonLine(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get changeIsRequest => 'This is a request to your gym, which confirms it.';

  @override
  String get changeSend => 'Send request';

  @override
  String get moreOffers => 'Memberships on offer';

  @override
  String get offersSwitchTitle => 'Switch membership';

  @override
  String get membershipSeeSwitch => 'Switch options';

  @override
  String offerPaymentMethod(String method) {
    return 'Payment: $method';
  }

  @override
  String get offerPromotion => 'Promotion';

  @override
  String get offerStartToday => 'When starting today';

  @override
  String get offerTotal => 'Total';

  @override
  String get offerConditions => 'Conditions';

  @override
  String get offerRequired => 'required';

  @override
  String get offerIbanRequired => 'A bank account (IBAN) is required.';

  @override
  String get offerViaGym =>
      'Taking out this membership, or switching to it, goes through your gym.';

  @override
  String get accountsTitle => 'Accounts';

  @override
  String get accountsHint =>
      'Lessons are shown for all accounts together. Profile, membership, invoices and the calendar sync are those of the account you pick here.';

  @override
  String get accountsAdd => 'Add account';

  @override
  String accountsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '1 account',
    );
    return '$_temp0';
  }

  @override
  String accountNumbered(int number) {
    return 'Account $number';
  }

  @override
  String get accountNeedsLogin => 'Signed out. Sign in again';

  @override
  String accountNeedsLoginBanner(String name) {
    return '$name is signed out. Tap to sign in again.';
  }

  @override
  String get accountNoLocation => 'No location chosen yet';

  @override
  String accountSignOut(String name) {
    return 'Sign out $name';
  }

  @override
  String get accountSwitch => 'Switch account';

  @override
  String accountShownFor(String name) {
    return 'Showing $name';
  }

  @override
  String get loginAddTitle => 'Add account';

  @override
  String get loginAgainTitle => 'Sign in again';

  @override
  String get lessonWhoTitle => 'Who is going';

  @override
  String get lessonNotBooked => 'Not booked';

  @override
  String get lessonBookAll => 'Book for everyone';

  @override
  String lessonForAccount(String name) {
    return 'For $name';
  }

  @override
  String accountResult(String name, String result) {
    return '$name: $result';
  }

  @override
  String get scheduleLocation => 'Location';

  @override
  String syncUseAccount(String name) {
    return 'Use the calendar sign-in of $name';
  }
}
