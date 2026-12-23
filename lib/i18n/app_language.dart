import 'package:flutter/widgets.dart';

class AppLanguageOption {
  final String code;
  final String name;
  final String nativeName;

  const AppLanguageOption(this.code, this.name, this.nativeName);

  Locale get locale => Locale(code);
}

class AppLanguage {
  static final ValueNotifier<Locale> current = ValueNotifier(const Locale('en'));

  static const supported = [
    AppLanguageOption('en', 'English', 'English'),
    AppLanguageOption('ar', 'Arabic', 'العربية'),
    AppLanguageOption('fr', 'French', 'Français'),
    AppLanguageOption('ha', 'Hausa', 'Hausa'),
    AppLanguageOption('ur', 'Urdu', 'اُردُو'),
    AppLanguageOption('tr', 'Turkish', 'Türkçe'),
    AppLanguageOption('id', 'Indonesian', 'Bahasa Indonesia'),
    AppLanguageOption('ms', 'Malay', 'Bahasa Melayu'),
    AppLanguageOption('bn', 'Bengali', 'বাংলা'),
    AppLanguageOption('fa', 'Persian', 'فارسی'),
    AppLanguageOption('es', 'Spanish', 'Español'),
    AppLanguageOption('sw', 'Swahili', 'Kiswahili'),
    AppLanguageOption('so', 'Somali', 'Soomaali'),
    AppLanguageOption('yo', 'Yoruba', 'Yorùbá'),
  ];

  static AppLanguageOption optionFor(Locale locale) {
    return supported.firstWhere(
      (option) => option.code == locale.languageCode,
      orElse: () => supported.first,
    );
  }

  static void set(Locale locale) => current.value = locale;
}

class AppStrings {
  final Locale locale;
  const AppStrings(this.locale);

  bool get isArabic => locale.languageCode == 'ar';
  String _text(String english, String arabic) => isArabic ? arabic : english;

  String get home => _text('Home', 'الرئيسية');
  String get quran => _text("Qur'an", 'القرآن');
  String get practice => _text('Practice', 'الممارسة');
  String get learn => _text('Learn', 'التعلّم');
  String get profile => _text('Profile', 'الملف الشخصي');
  String get settings => _text('Settings', 'الإعدادات');
  String get language => _text('Language', 'اللغة');
  String get languageUpdated => _text('Language updated', 'تم تحديث اللغة');
  String get languageUpdatedMessage => _text('The app is now using your selected language.', 'يستخدم التطبيق الآن اللغة التي اخترتها.');
  String get account => _text('ACCOUNT', 'الحساب');
  String get preferences => _text('PREFERENCES', 'التفضيلات');
  String get quranAudio => _text('QUR’AN & AUDIO', 'القرآن والصوت');
  String get about => _text('ABOUT', 'حول التطبيق');
  String get personalDetails => _text('Personal details', 'البيانات الشخصية');
  String get privacySecurity => _text('Privacy & security', 'الخصوصية والأمان');
  String get notifications => _text('Notifications', 'الإشعارات');
  String get darkMode => _text('Dark mode', 'الوضع الداكن');
  String get downloadAudio => _text('Download audio', 'تنزيل الصوت');
  String get defaultReciter => _text('Default reciter', 'القارئ الافتراضي');
  String get aboutIlmNafi => _text('About Ilm Nafi', 'حول علم نافع');
  String get termsPrivacy => _text('Terms & privacy', 'الشروط والخصوصية');
}

class AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => AppLanguage.supported.any((option) => option.code == locale.languageCode);

  @override
  Future<AppStrings> load(Locale locale) async => AppStrings(locale);

  @override
  bool shouldReload(covariant AppStringsDelegate old) => true;
}

extension AppStringsContext on BuildContext {
  AppStrings get strings => Localizations.of<AppStrings>(this, AppStrings) ?? const AppStrings(Locale('en'));
}
