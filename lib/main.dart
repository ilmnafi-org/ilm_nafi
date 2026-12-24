import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/session.dart';
import 'i18n/app_language.dart';
import 'screens/auth_screen.dart';
import 'screens/app_shell.dart';
import 'theme/app_colors.dart';
import 'widgets/brand_logo.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const IlmNafiApp());
}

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
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.forest,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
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
          home: const _SessionGate(),
        ),
      );
}

/// Routes between splash, authentication and the signed-in shell based on the
/// live session. Because it listens to [SessionController], a refresh failure
/// anywhere in the app drops the user straight back to sign-in.
class _SessionGate extends StatefulWidget {
  const _SessionGate();

  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  SessionStatus _lastStatus = SessionStatus.checking;

  @override
  void initState() {
    super.initState();
    SessionController.instance.addListener(_onSessionChanged);
    // Restore a stored session on launch, before the first useful frame.
    SessionController.instance.bootstrap();
  }

  @override
  void dispose() {
    SessionController.instance.removeListener(_onSessionChanged);
    super.dispose();
  }

  /// If the session ends while the user is deep in a pushed route, return to
  /// the root so the sign-in screen is actually visible.
  void _onSessionChanged() {
    final status = SessionController.instance.status;
    if (status == _lastStatus) return;
    final wasSignedIn = _lastStatus == SessionStatus.signedIn;
    _lastStatus = status;
    if (wasSignedIn && status == SessionStatus.signedOut && mounted) {
      final navigator = Navigator.maybeOf(context);
      if (navigator != null && navigator.canPop()) {
        navigator.popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: SessionController.instance,
        builder: (context, _) {
          switch (SessionController.instance.status) {
            case SessionStatus.checking:
              return const _SplashScreen();
            case SessionStatus.signedIn:
              return const AppShell();
            case SessionStatus.signedOut:
              return const AuthScreen();
          }
        },
      );
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.deepForest,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(size: 64, light: true),
              const SizedBox(height: 20),
              const Text(
                'Ilm Nafi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 26),
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      );
}
