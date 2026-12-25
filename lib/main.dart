import 'dart:async';
import 'dart:math' as math;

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
            child = const AppShell(key: ValueKey('shell'));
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

class _SplashScreen extends StatefulWidget {
  const _SplashScreen({super.key});

  @override
  State<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<_SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  late final Animation<double> _markScale = Tween<double>(begin: .72, end: 1).animate(
    CurvedAnimation(parent: _intro, curve: const Interval(0, .62, curve: Curves.easeOutBack)),
  );
  late final Animation<double> _markFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0, .38, curve: Curves.easeOut),
  );
  late final Animation<Offset> _titleOffset = Tween<Offset>(begin: const Offset(0, .35), end: Offset.zero).animate(
    CurvedAnimation(parent: _intro, curve: const Interval(.25, .75, curve: Curves.easeOutCubic)),
  );
  late final Animation<double> _titleFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(.25, .72, curve: Curves.easeOut),
  );
  late final Animation<double> _bar = Tween<double>(begin: 0, end: 1).animate(
    CurvedAnimation(parent: _intro, curve: const Interval(.35, 1, curve: Curves.easeInOutCubic)),
  );

  @override
  void dispose() {
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.deepForest,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0D3833), AppColors.deepForest, Color(0xFF17574E)],
                ),
              ),
            ),
            const CustomPaint(painter: _SplashPatternPainter()),
            SafeArea(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: _markFade,
                      child: ScaleTransition(
                        scale: _markScale,
                        child: AnimatedBuilder(
                          animation: _pulse,
                          builder: (context, child) => Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(78 * .31),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.gold.withValues(alpha: .16 + .12 * _pulse.value),
                                  blurRadius: 46 + 18 * _pulse.value,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: child,
                          ),
                          child: const BrandMark(size: 78, light: true),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FadeTransition(
                      opacity: _titleFade,
                      child: SlideTransition(
                        position: _titleOffset,
                        child: const Column(
                          children: [
                            Text(
                              'Ilm Nafi',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.8,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Beneficial knowledge, every day',
                              style: TextStyle(
                                color: Color(0xFFB9D8C8),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: .2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 46),
                    AnimatedBuilder(
                      animation: _bar,
                      builder: (context, _) => SizedBox(
                        width: 132,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SizedBox(
                            height: 3.5,
                            child: Stack(
                              children: [
                                Container(color: Colors.white.withValues(alpha: .14)),
                                FractionallySizedBox(
                                  widthFactor: _bar.value.clamp(0.02, 1).toDouble(),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.gold,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeTransition(
                      opacity: _titleFade,
                      child: const Text(
                        'QUR\'AN  ·  HADITH  ·  PRAYER  ·  PRACTICE',
                        style: TextStyle(
                          color: Color(0x99B9D8C8),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

/// Faint geometric star lattice with soft concentric halos behind the splash.
class _SplashPatternPainter extends CustomPainter {
  const _SplashPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .4);
    final halo = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.gold.withValues(alpha: .13),
          AppColors.gold.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * .75));
    canvas.drawCircle(center, size.width * .75, halo);

    final line = Paint()
      ..color = Colors.white.withValues(alpha: .045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final step = size.width / 6;
    for (var y = -step; y < size.height + step; y += step) {
      for (var x = -step; x < size.width + step; x += step) {
        final offset = ((y / step).round().isEven) ? step / 2 : 0.0;
        _drawStar(canvas, Offset(x + offset, y), step * .36, line);
      }
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    const points = 8;
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * .44;
      final angle = -1.5708 + i * 3.14159265 / points;
      final point = Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SplashPatternPainter oldDelegate) => false;
}
