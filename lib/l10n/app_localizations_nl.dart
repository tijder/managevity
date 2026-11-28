// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get appTitle => 'Managevity';

  @override
  String get appSubtitle => 'Onofficiële client voor Sportivity';

  @override
  String get disclaimer => 'Niet verbonden aan of goedgekeurd door b.o.s.s. of Sportivity.';

  @override
  String get loginUser => 'E-mailadres of gebruikersnaam';

  @override
  String get loginPassword => 'Wachtwoord';

  @override
  String get loginShowPassword => 'Wachtwoord tonen';

  @override
  String get loginHidePassword => 'Wachtwoord verbergen';

  @override
  String get loginRemember => 'Ingelogd blijven';

  @override
  String get loginRememberHint =>
      'Bewaart je wachtwoord in de sleutelbos van dit apparaat, zodat een verlopen sessie vanzelf wordt vernieuwd.';

  @override
  String get loginRememberWeb =>
      'Bewaart je wachtwoord versleuteld in deze browser, zodat je ingelogd blijft. Laat dit uit op een computer die je deelt.';

  @override
  String get loginButton => 'Inloggen';

  @override
  String get loginForgot => 'Wachtwoord vergeten?';

  @override
  String get loginForgotSent => 'Aanvraag verstuurd. Kijk in je mail.';

  @override
  String get loginForgotNeedsUser => 'Vul eerst je e-mailadres of gebruikersnaam in.';

  @override
  String get fieldRequired => 'Verplicht';

  @override
  String get locationTitle => 'Kies je locatie';

  @override
  String get locationNone => 'Geen locaties gevonden.';

  @override
  String get tabSchedule => 'Rooster';

  @override
  String get tabMyLessons => 'Mijn lessen';

  @override
  String get tabBusy => 'Drukte';

  @override
  String get tabMore => 'Meer';

  @override
  String get today => 'Vandaag';

  @override
  String get scheduleEmpty => 'Geen lessen op deze dag.';

  @override
  String get scheduleFilter => 'Filter op activiteit';

  @override
  String get scheduleFilterAll => 'Alles';

  @override
  String scheduleEarlier(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eerdere lessen',
      one: '1 eerdere les',
    );
    return '$_temp0';
  }

  @override
  String get scheduleNoMoreToday => 'Vandaag geen lessen meer.';

  @override
  String get schedulePickDate => 'Andere datum';

  @override
  String get scheduleNextLesson => 'Je volgende les';

  @override
  String get myLessonsEmpty => 'Je hebt geen lessen geboekt.';

  @override
  String get lessonBook => 'Boeken';

  @override
  String get lessonJoinWaitingList => 'Op de wachtlijst';

  @override
  String get lessonCancel => 'Annuleren';

  @override
  String get lessonCancelConfirm => 'Deze boeking annuleren?';

  @override
  String get lessonBooked => 'Geboekt';

  @override
  String get lessonWaitingList => 'Wachtlijst';

  @override
  String get lessonFull => 'Vol';

  @override
  String get lessonAttended => 'Geweest';

  @override
  String get lessonPast => 'Deze les is al geweest.';

  @override
  String get lessonStarted => 'Deze les is al begonnen.';

  @override
  String get lessonTrainer => 'Trainer';

  @override
  String get lessonRoom => 'Zaal';

  @override
  String get lessonLike => 'Favoriet';

  @override
  String get lessonBuyTitle => 'Deze les kost geld';

  @override
  String get lessonBuyUnknownAmount =>
      'Deze les valt niet binnen je abonnement. Boeken betekent dat hij wordt afgerekend.';

  @override
  String get lessonBuyConfirm => 'Kopen en boeken';

  @override
  String get actionDone => 'Gelukt';

  @override
  String get actionFailed => 'Mislukt';

  @override
  String get back => 'Terug';

  @override
  String get retry => 'Opnieuw proberen';

  @override
  String get close => 'Sluiten';

  @override
  String get save => 'Opslaan';

  @override
  String get errorGeneric => 'Er ging iets mis';

  @override
  String get busyTitle => 'Drukte';

  @override
  String get busyEmpty => 'Geen gegevens over drukte.';

  @override
  String get busyWeek => 'Gemiddelde week';

  @override
  String get busyDay => 'Vandaag per uur';

  @override
  String get moreNews => 'Nieuws';

  @override
  String get moreNotifications => 'Meldingen';

  @override
  String get moreInvoices => 'Facturen';

  @override
  String get moreProfile => 'Mijn gegevens';

  @override
  String get moreMemberships => 'Abonnementen';

  @override
  String get moreFavourites => 'Favoriete lessen';

  @override
  String get moreContact => 'Contact';

  @override
  String get moreRules => 'Huisregels';

  @override
  String get moreSync => 'Agendasync';

  @override
  String get moreLocation => 'Locatie wijzigen';

  @override
  String get moreLogout => 'Uitloggen';

  @override
  String get logoutConfirmTitle => 'Uitloggen?';

  @override
  String get logoutConfirmBody =>
      'Je opgeslagen wachtwoord en de offline kopie van je lessen worden van dit apparaat verwijderd. De agenda-sync gaat uit; afspraken die al in je agenda staan, blijven staan.';

  @override
  String get moreAbout => 'Over deze app';

  @override
  String get listEmpty => 'Niets te tonen.';

  @override
  String get invoiceOpen => 'PDF openen';

  @override
  String get invoiceMail => 'Naar mij mailen';

  @override
  String get profileAddress => 'Adres';

  @override
  String get profileHouseNumber => 'Huisnummer';

  @override
  String get profileAddition => 'Toevoeging';

  @override
  String get profileZip => 'Postcode';

  @override
  String get profileCity => 'Plaats';

  @override
  String get profilePhone => 'Telefoon';

  @override
  String get profileMobile => 'Mobiel';

  @override
  String get profileBalance => 'Saldo';

  @override
  String get profileSaved => 'Gegevens opgeslagen';

  @override
  String get membershipActive => 'Actief';

  @override
  String get membershipInactive => 'Niet actief';

  @override
  String get membershipUntil => 'Loopt tot';

  @override
  String get membershipVisitsLeft => 'Bezoeken over';

  @override
  String get membershipCreditsLeft => 'Reserveringen over';

  @override
  String get membershipUnlimited => 'Onbeperkt';

  @override
  String get membershipAddons => 'Extra\'s';

  @override
  String get membershipReadOnly =>
      'Bevriezen, opzeggen en herroepen zijn verzoeken aan je sportschool; die bevestigt ze. Een abonnement afsluiten of omzetten gaat via je sportschool.';

  @override
  String get syncTarget => 'Synchroniseren naar';

  @override
  String get syncOff => 'Uit';

  @override
  String get syncDevice => 'Agenda op dit apparaat';

  @override
  String get syncDeviceHint =>
      'Een agenda-account op je telefoon, bijvoorbeeld een Nextcloud-agenda via DAVx5.';

  @override
  String get syncCalDav => 'CalDAV (Nextcloud)';

  @override
  String get syncCalDavHint => 'Rechtstreeks naar de server, zonder tussenkomst van het apparaat.';

  @override
  String get syncServerUrl => 'Server-URL';

  @override
  String get syncServerUrlHint => 'https://cloud.example.org';

  @override
  String get syncUsername => 'Gebruikersnaam';

  @override
  String get syncAppPassword => 'App-wachtwoord';

  @override
  String get syncAppPasswordHint =>
      'Maak in Nextcloud een app-wachtwoord aan onder Instellingen → Beveiliging. Gebruik niet je gewone wachtwoord.';

  @override
  String get syncFindCalendars => 'Agenda\'s zoeken';

  @override
  String get syncChooseCalendar => 'Kies een agenda';

  @override
  String get syncNoCalendars => 'Geen schrijfbare agenda\'s gevonden.';

  @override
  String get syncCurrent => 'Huidige agenda';

  @override
  String get syncNow => 'Nu synchroniseren';

  @override
  String get syncLastRun => 'Laatste sync';

  @override
  String get syncNever => 'Nog nooit';

  @override
  String get syncExplain =>
      'Eenrichting: je geboekte lessen komen in de agenda en verdwijnen bij annuleren. De app raakt alleen afspraken aan die hij zelf heeft gemaakt.';

  @override
  String get syncDemoNote => 'De demo schrijft niet naar je agenda.';

  @override
  String get syncFailing => 'De laatste sync is mislukt';

  @override
  String get syncWebNeedsProxy =>
      'In de browser werkt CalDAV alleen als de beheerder van deze site een Nextcloud-server heeft ingesteld.';

  @override
  String syncResult(int created, int updated, int deleted) {
    return '$created nieuw, $updated bijgewerkt, $deleted verwijderd';
  }

  @override
  String lessonSpotsFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plekken vrij',
      one: '1 plek vrij',
      zero: 'Geen plekken vrij',
    );
    return '$_temp0';
  }

  @override
  String lessonGoing(int count) {
    return '$count aangemeld';
  }

  @override
  String lessonBuyAmount(String amount) {
    return 'Deze les valt niet binnen je abonnement en kost $amount.';
  }

  @override
  String get busyMorning => 'Ochtend';

  @override
  String get busyAfternoon => 'Middag';

  @override
  String get busyEvening => 'Avond';

  @override
  String get busyQuiet => 'Rustig';

  @override
  String get busyNormal => 'Gemiddeld';

  @override
  String get busyBusy => 'Druk';

  @override
  String get busyWeekHint => 'Vergeleken met het drukste moment van de week.';

  @override
  String get invoiceFilterAll => 'Alles';

  @override
  String get invoiceFilterOpen => 'Nog te voldoen';

  @override
  String get invoicesNoneOpen => 'Alles is voldaan.';

  @override
  String get invoiceStatusOpen => 'Nog te voldoen';

  @override
  String get invoiceStatusPaid => 'Voldaan';

  @override
  String invoicesOpenTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count facturen nog te voldoen',
      one: '1 factuur nog te voldoen',
    );
    return '$_temp0';
  }

  @override
  String get invoiceFetching => 'PDF ophalen…';

  @override
  String invoiceSavedTo(String path) {
    return 'Opgeslagen in $path';
  }

  @override
  String get syncReminder => 'Herinnering';

  @override
  String get syncReminderNone => 'Geen';

  @override
  String syncReminderMinutes(int minutes) {
    return '$minutes minuten vooraf';
  }

  @override
  String get myLessonsUpcoming => 'Komend';

  @override
  String get myLessonsHistory => 'Geschiedenis';

  @override
  String get myLessonsHistoryEmpty => 'Geen eerdere lessen gevonden.';

  @override
  String get eventWaitingList => 'Let op: je staat op de wachtlijst.';

  @override
  String eventSpots(int max) {
    return 'Deelnemers: maximaal $max';
  }

  @override
  String get moreSectionLessons => 'Lessen';

  @override
  String get moreSectionGym => 'Sportschool';

  @override
  String get moreSectionAccount => 'Account';

  @override
  String get moreSectionApp => 'App';

  @override
  String get lessonParticipants => 'Deelnemers';

  @override
  String get lessonAbout => 'Over deze les';

  @override
  String lessonGoingOfMax(int count, int max) {
    return '$count van $max aangemeld';
  }

  @override
  String get membershipPrice => 'Prijs';

  @override
  String get membershipLocation => 'Locatie';

  @override
  String get invoiceChartTitle => 'Per maand';

  @override
  String invoiceChartTotal(String amount, int months) {
    return '$amount in de laatste $months maanden';
  }

  @override
  String get invoiceChartPaid => 'Voldaan';

  @override
  String get invoiceChartOpen => 'Nog te voldoen';

  @override
  String get errorNotLoggedIn => 'Je bent niet ingelogd.';

  @override
  String get errorLoginFailed => 'Inloggen mislukt.';

  @override
  String get errorTokenRejected => 'Ingelogd, maar de server weigert de sessie.';

  @override
  String get errorNetwork => 'Geen verbinding met de server.';

  @override
  String errorServer(int status) {
    return 'De server gaf een fout ($status).';
  }

  @override
  String get errorLessonNotFound => 'Les niet gevonden.';

  @override
  String get errorNoPdf => 'Geen PDF ontvangen.';

  @override
  String get errorCalendarUnavailable => 'De agenda is niet beschikbaar.';

  @override
  String get errorCalendarPermission => 'Geen toegang tot de agenda van het apparaat.';

  @override
  String get errorCalendarAuth => 'De agendaserver weigert de inloggegevens.';

  @override
  String get errorCalendarNotFound => 'Geen CalDAV-server gevonden op dit adres.';

  @override
  String errorCalendarFailed(int status) {
    return 'De agendaserver gaf een fout ($status).';
  }

  @override
  String get refresh => 'Vernieuwen';

  @override
  String get photoChange => 'Foto wijzigen';

  @override
  String get photoCamera => 'Foto maken';

  @override
  String get photoGallery => 'Kiezen uit galerij';

  @override
  String get photoConfirmTitle => 'Deze foto gebruiken?';

  @override
  String get photoConfirmBody =>
      'Dit vervangt de pasfoto die je sportschool van je heeft. Die kan bij de balie of de toegangspoort gebruikt worden om je te herkennen: kies een duidelijke foto van je gezicht.';

  @override
  String get photoUpload => 'Uploaden';

  @override
  String get photoUploaded => 'Foto bijgewerkt';

  @override
  String get photoInvalid => 'Dit bestand is geen afbeelding die gelezen kan worden.';

  @override
  String get errorUnexpected => 'Er ging iets onverwachts mis. Probeer het opnieuw.';

  @override
  String errorRefreshFailed(String reason) {
    return 'Vernieuwen mislukt: $reason';
  }

  @override
  String get demoBanner => 'Demo-omgeving: verzonnen gegevens, er wordt niets echt geboekt.';

  @override
  String get offlineBanner => 'Offline: je ziet wat eerder is opgehaald.';

  @override
  String syncFailedFor(String subject, String reason) {
    return '$subject: $reason';
  }

  @override
  String get syncRemoveFailed => 'Een afspraak kon niet uit de agenda worden verwijderd';

  @override
  String get aboutTitle => 'Over Managevity';

  @override
  String get aboutLink => 'Informatie over de app';

  @override
  String get aboutIntro =>
      'Boek je sportlessen en zet ze in je eigen agenda. Een onafhankelijke, opensource-client voor sportscholen die Sportivity gebruiken.';

  @override
  String get aboutFeatureDesktopTitle => 'Ook op je computer';

  @override
  String get aboutFeatureDesktopBody =>
      'Niet alleen een telefoon-app: hij draait op Android, op Linux en in elke browser op elke computer. Overal dezelfde mogelijkheden, en een breed scherm krijgt een indeling die de ruimte benut.';

  @override
  String get aboutFeaturePrivacyTitle => 'Privacyvriendelijk';

  @override
  String get aboutFeaturePrivacyBody =>
      'Geen advertenties, geen analytics, geen tracking en geen eigen server: de app praat alleen met de Sportivity-server van je sportschool en, als je dat aanzet, met je eigen agenda. Betalen gebeurt in je browser, op de betaalpagina van je sportschool. Je wachtwoord staat in de sleutelbos van je apparaat; een browser bewaart het alleen als je daarom vraagt, en dan versleuteld. De broncode is openbaar en door iedereen na te kijken.';

  @override
  String get aboutFeatureCalendarTitle => 'Synchroniseert met je agenda';

  @override
  String get aboutFeatureCalendarBody =>
      'Geboekte lessen komen in je agenda en verdwijnen als je annuleert: rechtstreeks naar Nextcloud of een andere CalDAV-server, of naar een agenda op je telefoon. Met trainer, zaal, adres en desgewenst een herinnering. De app raakt alleen afspraken aan die hij zelf heeft gemaakt.';

  @override
  String get aboutFeatureMoreTitle => 'En verder';

  @override
  String get aboutFeatureMoreBody =>
      'Rooster met filters, wachtlijsten, favorieten, je lesgeschiedenis met wie de les gaf, de drukte in de sportschool, facturen als PDF met een grafiek per maand, je gegevens en pasfoto, nieuws. En je abonnement: een gast meenemen, add-ons aan- of uitzetten, bevriezen of opzeggen, tegoed opwaarderen, openstaande facturen betalen en het aanbod van de sportschool bekijken, steeds na een vraag die laat zien wat het betekent. Werkt offline met wat eerder is opgehaald. Nederlands en Engels, licht en donker.';

  @override
  String get aboutDemoTitle => 'Proberen zonder account';

  @override
  String get aboutDemoBody =>
      'Log in met gebruikersnaam demo en wachtwoord demo voor een ingebouwde demo met verzonnen gegevens. Er wordt niets echt geboekt.';

  @override
  String get aboutDemoButton => 'Open de demo';

  @override
  String get aboutLicences => 'Opensource-licenties';

  @override
  String get aboutSource => 'Vrije software onder de GPL-3.0-licentie.';

  @override
  String get aboutWebNote =>
      'In de webversie lopen verzoeken via de proxy van wie die website host.';

  @override
  String get confirmSureTitle => 'Weet je het zeker?';

  @override
  String get confirmIrreversible => 'Dit kun je vanuit de app niet ongedaan maken.';

  @override
  String get moreGuests => 'Gasten';

  @override
  String get guestsEmpty => 'Geen gasten aangemeld.';

  @override
  String get guestsNotAllowed => 'Je kunt nu geen gast meenemen.';

  @override
  String get guestAdd => 'Gast aanmelden';

  @override
  String get guestName => 'Naam';

  @override
  String get guestNameRequired => 'Vul een naam in';

  @override
  String get guestEmail => 'E-mail (optioneel)';

  @override
  String get guestMobile => 'Mobiel (optioneel)';

  @override
  String get guestDate => 'Datum van bezoek';

  @override
  String guestAddConfirm(String name, String date) {
    return '$name wordt aangemeld als je gast op $date.';
  }

  @override
  String get guestRemove => 'Verwijderen';

  @override
  String guestRemoveConfirm(String name) {
    return '$name verwijderen uit je gasten?';
  }

  @override
  String get guestVisited => 'Geweest';

  @override
  String get undo => 'Ongedaan maken';

  @override
  String get profileLookup => 'Adres opzoeken';

  @override
  String get profileLookupNotFound => 'Geen adres gevonden bij deze postcode en dit huisnummer.';

  @override
  String get profileGymTitle => 'Jij en je sportschool';

  @override
  String get profileLanguage => 'Taal van berichten van je sportschool';

  @override
  String profileLanguageSaved(String language) {
    return 'De sportschool schrijft je voortaan in het $language.';
  }

  @override
  String languageName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'nl_NL': 'Nederlands',
      'en_GB': 'Engels',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get optInTitle => 'Je sportschool mag je benaderen via';

  @override
  String get optInEmail => 'E-mail en nieuwsbrieven';

  @override
  String get optInCalls => 'Telefoon';

  @override
  String get optInWhatsapp => 'WhatsApp';

  @override
  String optInSaved(String what, String state) {
    String _temp0 = intl.Intl.selectLogic(state, {'on': 'aan', 'other': 'uit'});
    return 'Opgeslagen: $what $_temp0.';
  }

  @override
  String get balanceTitle => 'Tegoed';

  @override
  String get balanceTopUp => 'Opwaarderen';

  @override
  String get balanceTopUpChoose => 'Hoeveel wil je opwaarderen?';

  @override
  String balanceTopUpConfirm(String amount) {
    return 'Je waardeert je tegoed op met $amount.';
  }

  @override
  String get paymentInBrowser =>
      'Je betaalt in je browser, op de betaalpagina van je sportschool. Kom daarna terug naar de app.';

  @override
  String get paymentToPage => 'Naar de betaalpagina';

  @override
  String get paymentOpened => 'Betaalpagina geopend. Dit scherm ververst zodra je terugkomt.';

  @override
  String get paymentCouldNotOpen => 'De betaalpagina kon niet worden geopend.';

  @override
  String get invoicesPay => 'Betalen';

  @override
  String invoicesPayConfirm(String amount) {
    return 'Je betaalt het openstaande bedrag van $amount.';
  }

  @override
  String get addonTurnOn => 'Aanzetten';

  @override
  String get addonTurnOff => 'Uitzetten';

  @override
  String get addonFrom => 'Vanaf';

  @override
  String addonConfirmOn(String name, String date) {
    return '$name gaat aan per $date.';
  }

  @override
  String addonConfirmOff(String name, String date) {
    return '$name gaat uit per $date.';
  }

  @override
  String addonPrice(String price) {
    return 'Prijs: $price';
  }

  @override
  String get addonServerSays => 'Je sportschool meldt:';

  @override
  String get addonMandatory => 'Verplicht';

  @override
  String get confirm => 'Bevestigen';

  @override
  String get next => 'Volgende';

  @override
  String get membershipFreeze => 'Bevriezen';

  @override
  String get membershipCancel => 'Opzeggen';

  @override
  String get membershipWithdraw => 'Herroepen';

  @override
  String get membershipTerminated => 'Opgezegd';

  @override
  String get changeReason => 'Reden';

  @override
  String get changeReasonRequired => 'Kies een reden';

  @override
  String get changeFrom => 'Vanaf';

  @override
  String get changeUntil => 'Tot en met';

  @override
  String freezeConfirm(String name, String from, String until) {
    return '$name wordt bevroren van $from tot en met $until.';
  }

  @override
  String cancelConfirm(String name, String date) {
    return 'Je zegt $name op per $date.';
  }

  @override
  String withdrawConfirm(String name) {
    return 'Je gebruikt je herroepingsrecht voor $name: het abonnement wordt ontbonden.';
  }

  @override
  String changeReasonLine(String reason) {
    return 'Reden: $reason';
  }

  @override
  String get changeIsRequest => 'Dit is een verzoek aan je sportschool, die het bevestigt.';

  @override
  String get changeSend => 'Verzoek versturen';

  @override
  String get moreOffers => 'Aanbod abonnementen';

  @override
  String get offersSwitchTitle => 'Overstappen';

  @override
  String get membershipSeeSwitch => 'Overstapmogelijkheden';

  @override
  String offerPaymentMethod(String method) {
    return 'Betaling: $method';
  }

  @override
  String get offerPromotion => 'Actie';

  @override
  String get offerStartToday => 'Bij start vandaag';

  @override
  String get offerTotal => 'Totaal';

  @override
  String get offerConditions => 'Voorwaarden';

  @override
  String get offerRequired => 'verplicht';

  @override
  String get offerIbanRequired => 'Een rekeningnummer (IBAN) is verplicht.';

  @override
  String get offerViaGym =>
      'Dit abonnement afsluiten, of ernaar overstappen, gaat via je sportschool.';

  @override
  String get accountsTitle => 'Accounts';

  @override
  String get accountsHint =>
      'Lessen worden voor alle accounts samen getoond. Profiel, abonnement, facturen en de agenda-sync zijn die van het account dat je hier kiest.';

  @override
  String get accountsAdd => 'Account toevoegen';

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
  String get accountNeedsLogin => 'Uitgelogd. Log opnieuw in';

  @override
  String accountNeedsLoginBanner(String name) {
    return '$name is uitgelogd. Tik om opnieuw in te loggen.';
  }

  @override
  String get accountNoLocation => 'Nog geen locatie gekozen';

  @override
  String accountSignOut(String name) {
    return '$name uitloggen';
  }

  @override
  String get accountSwitch => 'Wissel van account';

  @override
  String accountShownFor(String name) {
    return 'Je bekijkt $name';
  }

  @override
  String get loginAddTitle => 'Account toevoegen';

  @override
  String get loginAgainTitle => 'Opnieuw inloggen';

  @override
  String get lessonWhoTitle => 'Wie gaat er';

  @override
  String get lessonNotBooked => 'Niet geboekt';

  @override
  String get lessonBookAll => 'Boek voor iedereen';

  @override
  String lessonForAccount(String name) {
    return 'Voor $name';
  }

  @override
  String accountResult(String name, String result) {
    return '$name: $result';
  }

  @override
  String get scheduleLocation => 'Locatie';

  @override
  String syncUseAccount(String name) {
    return 'Gebruik de agenda-login van $name';
  }
}
