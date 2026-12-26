import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'core/app_lock.dart';
import 'core/local_data.dart';
import 'core/reminders.dart';
import 'core/session.dart';
import 'i18n/app_language.dart';
import 'screens/auth_screen.dart';
import 'screens/app_shell.dart';
import 'theme/app_colors.dart';
import 'widgets/brand_logo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalData.instance.ensureLoaded();
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.example.ilm_nafi.audio',
      androidNotificationChannelName: 'Qur\'an recitation',
      androidNotificationOngoing: true,
    );
  } catch (_) {
    // Background controls are best-effort; playback still works in-app.
  }
  try {
    await RemindersService.instance.init();
    await RemindersService.instance.syncFromPrefs();
  } catch (_) {}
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
            pageTransitionsTheme: const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: _SoftPageTransitionsBuilder(),
                TargetPlatform.iOS: _SoftPageTransitionsBuilder(),
                TargetPlatform.macOS: _SoftPageTransitionsBuilder(),
                TargetPlatform.windows: _SoftPageTransitionsBuilder(),
                TargetPlatform.linux: _SoftPageTransitionsBuilder(),
                TargetPlatform.fuchsia: _SoftPageTransitionsBuilder(),
              },
            ),
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.forest,
              brightness: Brightness.light,
            ).copyWith(
              primary: AppColors.forest,
              onPrimary: Colors.white,
              surface: AppColors.surface,
            ),
            splashFactory: InkSparkle.splashFactory,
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

/// Smooth shared transition for every pushed page: a short upward slide with
/// a gentle fade, reversing on pop.
class _SoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SoftPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: animation, curve: const Interval(0, .75, curve: Curves.easeOut)),
      ),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(.055, .025), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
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
  static const _minimumSplash = Duration(milliseconds: 1500);

  SessionStatus _lastStatus = SessionStatus.checking;
  bool _splashElapsed = false;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    SessionController.instance.addListener(_onSessionChanged);
    // Restore a stored session on launch, behind the branded splash.
    SessionController.instance.bootstrap();
    unawaited(LocalData.instance.ensureLoaded());
    _splashTimer = Timer(_minimumSplash, () {
      if (mounted) setState(() => _splashElapsed = true);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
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
          final status = SessionController.instance.status;
          final Widget child;
          if (!_splashElapsed || status == SessionStatus.checking) {
            child = const _SplashScreen(key: ValueKey('splash'));
          } else if (status == SessionStatus.signedIn) {
            child = AppLockGate(
              key: const ValueKey('shell'),
              child: const AppShell(),
            );
          } else {
            child = const AuthScreen(key: ValueKey('auth'));
          }
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 560),
            reverseDuration: const Duration(milliseconds: 360),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.center,
              children: [
                ...previousChildren,
                ?currentChild,
              ],
            ),
            transitionBuilder: (child, animation) {
              final fade = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
                reverseCurve: Curves.easeIn,
              );
              final scale = Tween<double>(begin: .965, end: 1).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic),
              );
              return FadeTransition(
                opacity: fade,
                child: ScaleTransition(scale: scale, child: child),
              );
            },
            child: child,
          );
        },
      );
}


class _SplashScreen extends StatelessWidget {
  const _SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.deepForest,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(size: 88, light: true),
              const SizedBox(height: 36),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: AppColors.gold,
                  backgroundColor: Color(0x22FFFFFF),
                ),
              ),
            ],
          ),
        ),
      );
}
