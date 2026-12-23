import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'i18n/app_language.dart';
import 'screens/auth_screen.dart';
import 'theme/app_colors.dart';

void main() => runApp(const IlmNafiApp());

class IlmNafiApp extends StatelessWidget {
  const IlmNafiApp({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Locale>(
        valueListenable: AppLanguage.current,
        builder: (context, locale, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Ilm Nafi',
          locale: locale,
          supportedLocales: AppLanguage.supported.map((language) => language.locale).toList(),
          localizationsDelegates: const [
            AppStringsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection: const {'ar', 'fa', 'ur'}.contains(locale.languageCode) ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: AppColors.cream,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.forest,
            brightness: Brightness.light,
          ).copyWith(
            primary: AppColors.forest,
            onPrimary: Colors.white,
            surface: AppColors.surface,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: AppColors.surface,
            labelStyle: const TextStyle(color: AppColors.muted),
            floatingLabelStyle: const TextStyle(color: AppColors.forest),
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
            ),
          ),
          textTheme: const TextTheme(
            headlineLarge: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, letterSpacing: -1),
            headlineSmall: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800),
            titleLarge: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700),
            titleMedium: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700),
            bodyLarge: TextStyle(color: AppColors.ink),
            bodyMedium: TextStyle(color: AppColors.muted),
          ),
          ),
          home: const AuthScreen(),
        ),
      );
}
