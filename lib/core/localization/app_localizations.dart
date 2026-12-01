import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('en'), Locale('sw')];
  static const delegate = _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    final value = Localizations.of<AppLocalizations>(context, AppLocalizations);
    assert(value != null, 'AppLocalizations is missing from this context.');
    return value!;
  }

  static const _english = <String, String>{
    'appName': 'Smart Manager',
    'dashboard': 'Dashboard',
    'transactions': 'Transactions',
    'buses': 'Buses',
    'reports': 'Reports',
    'language': 'Language',
    'english': 'English',
    'swahili': 'Kiswahili',
    'chooseLanguage': 'Choose your language',
    'languageIntro': "Pick the language you're most comfortable with.",
    'supportUs': 'Buy us a coffee',
    'supportComingSoon': 'Thank you for supporting Smart Manager. Donation options are coming soon.',
    'premium': 'Premium',
    'goPremium': 'Go Premium',
    'premiumSubtitle': 'Unlimited reports. No ads.',
    'premiumBenefitReports': 'Unlimited report generation and sharing',
    'premiumBenefitAds': 'Ad-free experience',
    'premiumBenefitSupport': 'Support Smart Manager',
    'premiumActive': 'Premium is active',
    'premiumFree': 'Free plan',
    'premiumPlan': 'Plan',
    'premiumValidUntil': 'Valid until',
    'monthlyPlan': 'Monthly',
    'yearlyPlan': 'Yearly',
    'choosePlan': 'Choose a plan',
    'restorePurchases': 'Restore purchases',
    'buyNow': 'Buy now',
    'purchasePending': 'Purchase is pending. Please wait.',
    'purchaseFailed':
        'We could not confirm this purchase. Try Restore purchases.',
    'purchaseCancelled': 'Purchase cancelled.',
    'signInToPurchase': 'Sign in with a real account before buying Premium.',
    'billingUnavailable':
        'Google Play billing is not available on this device.',
    'loadingPlans': 'Loading plans…',
    'productsNotFound': 'Premium plans are not available yet. Publish them in Google Play Console first.',
    'reportsUsedToday': 'Reports used today',
    'reportsRemaining': 'reports left today',
    'reportLimitReached': 'Daily report limit reached',
    'reportLimitBody': 'Free accounts can generate or share 3 reports per day. Upgrade to Premium for unlimited reports and an ad-free app.',
    'maybeLater': 'Maybe later',
    'unlimited': 'Unlimited',
    'subscriptionNote':
        'Billed by Google Play. Renews automatically until cancelled.',
    'close': 'Close',
    'navigation': 'Menu',
    'comingSoon': 'This section is coming soon.',
    'goodMorning': 'Good morning',
    'goodAfternoon': 'Good afternoon',
    'goodEvening': 'Good evening',
    'hello': 'Hello',
    'accountOptions': 'Account options',
    'settings': 'Settings',
    'appearance': 'Appearance',
    'darkMode': 'Dark mode',
    'darkModeDescription': 'Use a darker look that is easier on the eyes.',
    'lightMode': 'Light mode',
    'guestAccount': 'Guest account',
    'themeSaveFailed': 'Could not save your theme preference.',
    'endGuestSession': 'End guest session',
    'signOut': 'Sign out',
    'printPdfReport': 'Print PDF report',
    'income': 'Income',
    'expenses': 'Expenses',
    'netProfit': 'Net profit',
    'onDevice': 'On device',
    'quickActions': 'Quick actions',
    'recordIncome': 'Record income',
    'recordExpense': 'Record expense',
    'recentTransactions': 'Recent transactions',
    'viewAll': 'View all',
    'noTransactionsForDate': 'No transactions for this date',
    'searchCategoryOrBus': 'Search category or bus',
    'noTransactionsFound': 'No transactions found',
    'deleteTransaction': 'Delete transaction?',
    'financialRecordRemoved': 'This financial record will be removed.',
    'cancel': 'Cancel',
    'delete': 'Delete',
    'recordIncomeTitle': 'Record income',
    'recordExpenseTitle': 'Record expense',
    'enterAmount': 'Enter an amount',
    'enterValidAmount': 'Enter a valid positive amount',
    'amountTzs': 'Amount (TZS)',
    'category': 'Category',
    'busRegistration': 'Bus registration number',
    'enterBusRegistration': 'Enter a bus registration number',
    'paymentMethod': 'Payment method',
    'descriptionOptional': 'Description (optional)',
    'saveTransaction': 'Save transaction',
    'fareCollection': 'Fare collection',
    'charter': 'Charter',
    'otherIncome': 'Other income',
    'fuel': 'Fuel',
    'maintenanceRepairs': 'Maintenance and repairs',
    'parkingFees': 'Parking fees',
    'governmentFees': 'Government fees and permits',
    'staffAllowances': 'Staff allowances',
    'cleaning': 'Cleaning',
    'otherExpenses': 'Other expenses',
    'cash': 'Cash',
    'mobileMoney': 'Mobile money',
    'bank': 'Bank',
    'card': 'Card',
    'skip': 'Skip',
    'next': 'Next',
    'getStarted': 'Get Started',
    'onboardingIncomeTitle': 'Manage daily income',
    'onboardingIncomeBody': 'Record every fare collection quickly and know exactly how much your buses earn.',
    'onboardingExpenseTitle': 'Track every expense',
    'onboardingExpenseBody': 'Organize fuel, repairs, permits and other operating costs by bus and category.',
    'onboardingReportsTitle': 'Share professional reports',
    'onboardingReportsBody': 'Create accurate daily, weekly and monthly reports ready to send to supervisors.',
    'createAccount': 'Create your account',
    'welcomeBack': 'Welcome back',
    'signupSubtitle':
        'Set up your workspace and take control of your finances.',
    'loginSubtitle': 'Sign in to pick up where you left off.',
    'fullName': 'Full name',
    'emailAddress': 'Email address',
    'password': 'Password',
    'confirmPassword': 'Confirm password',
    'hidePassword': 'Hide password',
    'showPassword': 'Show password',
    'forgotPassword': 'Forgot password?',
    'continueAsGuest': 'Continue as guest',
    'alreadyHaveAccount': 'Already have an account?',
    'newToApp': 'New to Smart Manager?',
    'signIn': 'Sign in',
    'resetEmailSent': 'Password reset email sent. Check your inbox.',
    'enterEmail': 'Enter your email address',
    'validEmail': 'Enter a valid email address',
    'enterPassword': 'Enter your password',
    'passwordLength': 'Use at least 6 characters',
    'enterFullName': 'Enter your full name',
    'passwordsNoMatch': 'Passwords do not match',
    'firebaseUnavailable':
        'Firebase is unavailable. Email sign-in requires Firebase setup.',
    'brandHeadline': 'Run your business with clarity.',
    'brandBody':
        'A calmer, clearer way to manage every trip, transaction and decision.',
    'privacyNote': 'Your business data, organized and protected.',
    'incorrectCredentials': 'Email or password is incorrect.',
    'emailInUse': 'An account already exists for this email. Try signing in.',
    'weakPassword': 'Choose a stronger password with at least 6 characters.',
    'accountDisabled':
        'This account has been disabled. Contact your administrator.',
    'tooManyAttempts': 'Too many attempts. Wait a moment and try again.',
    'enableEmailAuth': 'Enable Email/Password in Firebase Console under Authentication > Sign-in method. Firestore is not required.',
    'checkConnection': 'Check your internet connection and try again.',
    'authFailed': 'Authentication failed. Please try again.',
    'resetEmailPrompt':
        'Enter your email address above to reset your password.',
    'firebaseRequestFailed': 'Firebase request failed.',
    'byBus': 'By bus',
    'sharePdfReport': 'Share PDF report',
    'emailPdfReport': 'Email PDF report',
    'reportEmailFailed': 'Could not open the email app. Please try again.',
    'noTransactionsPeriod': 'No transactions in this period',
    'startupFailed': 'Smart Manager could not start. Please try again.',
    'signOutFailed': 'Could not sign out. Please try again.',
    'tryAgain': 'Try again',
    'dataLoadFailed': 'We could not load your data. Please try again.',
    'transactionSaveFailed':
        'Could not save this transaction. Please try again.',
    'transactionDeleteFailed':
        'Could not delete this transaction. Please try again.',
    'reportActionFailed':
        'This report action could not be completed. Please try again.',
    'busUpdateFailed': 'Could not update your fleet. Please try again.',
    'onboardingSaveFailed': 'Your choice could not be saved. Please try again.',
    'guestLocalNotice': 'You are continuing as a guest. Your data will be saved on this device, not in the cloud.',
    'goodMorningDate': 'Good morning',
  };

  static const _swahili = <String, String>{
    'appName': 'Smart Manager',
    'dashboard': 'Dashibodi',
    'transactions': 'Miamala',
    'buses': 'Mabasi',
    'reports': 'Ripoti',
    'language': 'Lugha',
    'english': 'Kiingereza',
    'swahili': 'Kiswahili',
    'chooseLanguage': 'Chagua lugha yako',
    'languageIntro': 'Chagua lugha unayoipendelea.',
    'supportUs': 'Nunua kahawa kwa ajili yetu',
    'supportComingSoon': 'Asante kwa kuunga mkono Smart Manager. Njia za kuchangia zitapatikana hivi karibuni.',
    'premium': 'Premium',
    'goPremium': 'Pata Premium',
    'premiumSubtitle': 'Ripoti bila kikomo. Hakuna matangazo.',
    'premiumBenefitReports': 'Tengeneza na shiriki ripoti bila kikomo',
    'premiumBenefitAds': 'Matumizi bila matangazo',
    'premiumBenefitSupport': 'Iunge mkono Smart Manager',
    'premiumActive': 'Premium imewashwa',
    'premiumFree': 'Mpango wa bure',
    'premiumPlan': 'Mpango',
    'premiumValidUntil': 'Halali hadi',
    'monthlyPlan': 'Kila mwezi',
    'yearlyPlan': 'Kila mwaka',
    'choosePlan': 'Chagua mpango',
    'restorePurchases': 'Rejesha ununuzi',
    'buyNow': 'Nunua sasa',
    'purchasePending': 'Ununuzi unasubiriwa. Tafadhali subiri.',
    'purchaseFailed':
        'Imeshindwa kuthibitisha ununuzi. Jaribu Rejesha ununuzi.',
    'purchaseCancelled': 'Ununuzi umeghairiwa.',
    'signInToPurchase': 'Ingia na akaunti halisi kabla ya kununua Premium.',
    'billingUnavailable':
        'Malipo ya Google Play hayapatikani kwenye kifaa hiki.',
    'loadingPlans': 'Inapakia mipango…',
    'productsNotFound': 'Mipango ya Premium bado haipatikani. Ichapishwe kwanza kwenye Google Play Console.',
    'reportsUsedToday': 'Ripoti zilizotumika leo',
    'reportsRemaining': 'ripoti zimesalia leo',
    'reportLimitBody': 'Akaunti za bure zinaweza kutengeneza au kushiriki ripoti 3 kwa siku. Pata Premium kwa ripoti bila kikomo na bila matangazo.',
    'reportLimitReached': 'Kikomo cha ripoti za leo kimfikia',
    'maybeLater': 'Baadaye',
    'unlimited': 'Bila kikomo',
    'subscriptionNote':
        'Inalipwa na Google Play. Inajirudisha kiotomatiki hadi kughairiwa.',
    'close': 'Funga',
    'navigation': 'Menyu',
    'comingSoon': 'Sehemu hii itapatikana hivi karibuni.',
    'goodMorning': 'Habari za asubuhi',
    'goodAfternoon': 'Habari za mchana',
    'goodEvening': 'Habari za jioni',
    'hello': 'Habari',
    'accountOptions': 'Chaguo za akaunti',
    'settings': 'Mipangilio',
    'appearance': 'Muonekano',
    'darkMode': 'Hali ya giza',
    'darkModeDescription': 'Tumia muonekano wa giza unaopumzisha macho.',
    'lightMode': 'Hali ya mwanga',
    'guestAccount': 'Akaunti ya mgeni',
    'themeSaveFailed': 'Imeshindwa kuhifadhi muonekano uliochagua.',
    'endGuestSession': 'Toka kwenye akaunti ya mgeni',
    'signOut': 'Toka',
    'printPdfReport': 'Chapisha ripoti ya PDF',
    'income': 'Mapato',
    'expenses': 'Matumizi',
    'netProfit': 'Faida halisi',
    'onDevice': 'Kwenye kifaa',
    'quickActions': 'Vitendo vya haraka',
    'recordIncome': 'Rekodi mapato',
    'recordExpense': 'Rekodi matumizi',
    'recentTransactions': 'Miamala ya hivi karibuni',
    'viewAll': 'Tazama yote',
    'noTransactionsForDate': 'Hakuna miamala ya tarehe hii',
    'searchCategoryOrBus': 'Tafuta aina au basi',
    'noTransactionsFound': 'Hakuna miamala iliyopatikana',
    'deleteTransaction': 'Ufute muamala?',
    'financialRecordRemoved': 'Rekodi hii ya fedha itaondolewa.',
    'cancel': 'Ghairi',
    'delete': 'Futa',
    'recordIncomeTitle': 'Rekodi mapato',
    'recordExpenseTitle': 'Rekodi matumizi',
    'enterAmount': 'Weka kiasi',
    'enterValidAmount': 'Weka kiasi sahihi zaidi ya sifuri',
    'amountTzs': 'Kiasi (TZS)',
    'category': 'Aina',
    'busRegistration': 'Namba ya usajili wa basi',
    'enterBusRegistration': 'Weka namba ya usajili wa basi',
    'paymentMethod': 'Njia ya malipo',
    'descriptionOptional': 'Maelezo (si lazima)',
    'saveTransaction': 'Hifadhi muamala',
    'fareCollection': 'Nauli',
    'charter': 'Safari ya kukodi',
    'otherIncome': 'Mapato mengine',
    'fuel': 'Mafuta',
    'maintenanceRepairs': 'Matengenezo na ukarabati',
    'parkingFees': 'Ada ya maegesho',
    'governmentFees': 'Ada na vibali vya serikali',
    'staffAllowances': 'Posho za wafanyakazi',
    'cleaning': 'Usafi',
    'otherExpenses': 'Matumizi mengine',
    'cash': 'Taslimu',
    'mobileMoney': 'Pesa za simu',
    'bank': 'Benki',
    'card': 'Kadi',
    'skip': 'Ruka',
    'next': 'Endelea',
    'getStarted': 'Anza',
    'onboardingIncomeTitle': 'Simamia mapato ya kila siku',
    'onboardingIncomeBody':
        'Rekodi nauli kwa haraka na ujue mapato halisi ya mabasi yako.',
    'onboardingExpenseTitle': 'Fuatilia kila matumizi',
    'onboardingExpenseBody': 'Panga mafuta, matengenezo, vibali na gharama nyingine kulingana na basi na aina.',
    'onboardingReportsTitle': 'Shiriki ripoti za kitaalamu',
    'onboardingReportsBody': 'Tengeneza ripoti sahihi za kila siku, wiki na mwezi kwa ajili ya wasimamizi.',
    'createAccount': 'Fungua akaunti',
    'welcomeBack': 'Karibu tena',
    'signupSubtitle': 'Sanidi nafasi yako ya kazi na udhibiti fedha zako.',
    'loginSubtitle': 'Ingia ili uendelee ulipoishia.',
    'fullName': 'Jina kamili',
    'emailAddress': 'Barua pepe',
    'password': 'Nenosiri',
    'confirmPassword': 'Thibitisha nenosiri',
    'hidePassword': 'Ficha nenosiri',
    'showPassword': 'Onyesha nenosiri',
    'forgotPassword': 'Umesahau nenosiri?',
    'continueAsGuest': 'Endelea kama mgeni',
    'alreadyHaveAccount': 'Tayari una akaunti?',
    'newToApp': 'Mgeni wa Smart Manager?',
    'signIn': 'Ingia',
    'resetEmailSent':
        'Barua ya kubadilisha nenosiri imetumwa. Angalia kikasha chako.',
    'enterEmail': 'Weka barua pepe yako',
    'validEmail': 'Weka barua pepe sahihi',
    'enterPassword': 'Weka nenosiri lako',
    'passwordLength': 'Tumia angalau herufi 6',
    'enterFullName': 'Weka jina lako kamili',
    'passwordsNoMatch': 'Manenosiri hayalingani',
    'firebaseUnavailable': 'Firebase haipatikani. Ingia kwa barua pepe baada ya kusanidi Firebase.',
    'brandHeadline': 'Simamia biashara yako kwa uwazi.',
    'brandBody':
        'Njia rahisi na iliyo wazi ya kusimamia safari, miamala na maamuzi.',
    'privacyNote': 'Taarifa za biashara yako zimepangwa na kulindwa.',
    'incorrectCredentials': 'Barua pepe au nenosiri si sahihi.',
    'emailInUse': 'Akaunti tayari ipo kwa barua pepe hii. Jaribu kuingia.',
    'weakPassword': 'Chagua nenosiri imara lenye angalau herufi 6.',
    'accountDisabled': 'Akaunti hii imezimwa. Wasiliana na msimamizi.',
    'tooManyAttempts':
        'Umejaribu mara nyingi. Subiri kidogo kisha ujaribu tena.',
    'enableEmailAuth': 'Washa Email/Password kwenye Firebase Console: Authentication > Sign-in method. Firestore haihitajiki.',
    'checkConnection': 'Angalia muunganisho wa intaneti kisha ujaribu tena.',
    'authFailed': 'Imeshindikana kuthibitisha akaunti. Jaribu tena.',
    'resetEmailPrompt':
        'Weka barua pepe yako hapo juu ili kubadilisha nenosiri.',
    'firebaseRequestFailed': 'Ombi la Firebase limeshindwa.',
    'byBus': 'Kwa basi',
    'sharePdfReport': 'Shiriki ripoti ya PDF',
    'emailPdfReport': 'Tuma ripoti ya PDF kwa barua pepe',
    'reportEmailFailed':
        'Imeshindwa kufungua programu ya barua pepe. Jaribu tena.',
    'noTransactionsPeriod': 'Hakuna miamala katika kipindi hiki',
    'startupFailed': 'Smart Manager imeshindwa kuanza. Jaribu tena.',
    'signOutFailed': 'Imeshindwa kutoka. Jaribu tena.',
    'tryAgain': 'Jaribu tena',
    'dataLoadFailed': 'Imeshindwa kupakia taarifa zako. Tafadhali jaribu tena.',
    'transactionSaveFailed':
        'Imeshindwa kuhifadhi muamala huu. Tafadhali jaribu tena.',
    'transactionDeleteFailed':
        'Imeshindwa kufuta muamala huu. Tafadhali jaribu tena.',
    'reportActionFailed':
        'Imeshindwa kukamilisha ripoti hii. Tafadhali jaribu tena.',
    'busUpdateFailed':
        'Imeshindwa kusasisha mabasi yako. Tafadhali jaribu tena.',
    'onboardingSaveFailed':
        'Chaguo lako halijahifadhiwa. Tafadhali jaribu tena.',
    'guestLocalNotice': 'Unaendelea kama mgeni. Taarifa zako zitahifadhiwa kwenye kifaa hiki, si kwenye wingu.',
    'goodMorningDate': 'Habari za asubuhi',
  };

  String text(String key) {
    final translations = locale.languageCode == 'sw' ? _swahili : _english;
    return translations[key] ?? _english[key] ?? key;
  }

  String category(String value) {
    final key = switch (value) {
      'Fare collection' => 'fareCollection',
      'Charter' => 'charter',
      'Other income' => 'otherIncome',
      'Fuel' => 'fuel',
      'Maintenance and repairs' => 'maintenanceRepairs',
      'Parking fees' => 'parkingFees',
      'Government fees and permits' => 'governmentFees',
      'Staff allowances' => 'staffAllowances',
      'Cleaning' => 'cleaning',
      'Other expenses' => 'otherExpenses',
      _ => null,
    };
    return key == null ? value : text(key);
  }

  String payment(String value) {
    final key = switch (value) {
      'Cash' => 'cash',
      'Mobile money' => 'mobileMoney',
      'Bank' => 'bank',
      'Card' => 'card',
      _ => null,
    };
    return key == null ? value : text(key);
  }
}

extension AppLocalizationContext on BuildContext {
  String tr(String key) => AppLocalizations.of(this).text(key);
  String trCategory(String value) => AppLocalizations.of(this).category(value);
  String trPayment(String value) => AppLocalizations.of(this).payment(value);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
    (supported) => supported.languageCode == locale.languageCode,
  );

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

class AppLanguageController extends ChangeNotifier {
  AppLanguageController({required this._locale, required this._preferences});

  Locale _locale;
  final SharedPreferences _preferences;

  Locale get locale => _locale;

  Future<void> setLocale(Locale locale) async {
    if (!AppLocalizations.supportedLocales.contains(locale)) {
      throw ArgumentError.value(locale, 'locale', 'Unsupported language');
    }
    if (_locale == locale) return;

    final saved = await _preferences.setString(
      'language_code',
      locale.languageCode,
    );
    if (!saved) throw StateError('Language preference could not be saved.');
    _locale = locale;
    notifyListeners();
  }
}

class AppLanguageScope extends InheritedWidget {
  const AppLanguageScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final AppLanguageController controller;

  static AppLanguageController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppLanguageScope>();
    assert(scope != null, 'AppLanguageScope is missing from this context.');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(AppLanguageScope oldWidget) =>
      controller != oldWidget.controller;
}
