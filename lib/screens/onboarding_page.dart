import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/local_data.dart';
import '../core/reminders.dart';
import '../core/session.dart';
import '../i18n/app_language.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/player_widgets.dart';
import '../widgets/reader_settings.dart';
import 'prayer_settings_page.dart';
import 'reminders_page.dart';

/// First-run setup guide: prayer location, language, notifications, reciter
/// and reading appearance. Everything is optional and can be changed later.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int _step = 0;

  static const _steps = 5;

  Future<void> _next() async {
    if (_step < _steps - 1) {
      setState(() => _step++);
      return;
    }
    LocalData.instance.onboardingDone = true;
    if (mounted) {
      showSnack(context, 'You are all set. Welcome to Ilm Nafi.');
      Navigator.pop(context);
    }
  }

  void _back() {
    if (_step == 0) {
      Navigator.pop(context);
    } else {
      setState(() => _step--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = SessionController.instance.settings;
    final hasLocation = settings.hasPrayerLocation;
    return Scaffold(
      backgroundColor: AppColors.deepForest,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(children: [
              IconButton(
                onPressed: _back,
                icon: const Icon(CupertinoIcons.chevron_left, color: Colors.white),
              ),
              const Spacer(),
              Text('${_step + 1} OF $_steps',
                  style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4)),
              const Spacer(),
              TextButton(
                onPressed: () {
                  LocalData.instance.onboardingDone = true;
                  Navigator.pop(context);
                },
                child: const Text('Skip',
                    style: TextStyle(color: Colors.white54, fontSize: 12)),
              ),
            ]),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (_step + 1) / _steps,
                minHeight: 4,
                color: AppColors.gold,
                backgroundColor: Colors.white.withValues(alpha: .12),
              ),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: SingleChildScrollView(
                key: ValueKey(_step),
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ..._content(hasLocation),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
            child: FilledButton(
              onPressed: _next,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.deepForest,
                minimumSize: const Size.fromHeight(52),
              ),
              child: Text(_step == _steps - 1 ? 'Start using Ilm Nafi' : 'Continue'),
            ),
          ),
        ]),
      ),
    );
  }

  List<Widget> _content(bool hasLocation) {
    switch (_step) {
      case 0:
        return [
          const _Art(icon: CupertinoIcons.book, label: 'QUR\'AN · HADITH · DU\'A'),
          const SizedBox(height: 26),
          const Text('Welcome to Ilm Nafi',
              style: TextStyle(
                  color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 10),
          const Text(
            'A quiet place for the Qur\'an, authentic hadith, everyday remembrance and prayer. Content is shown verbatim with its source credited.',
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.6),
          ),
          const SizedBox(height: 20),
          const _StepHint('Everything here is sourced from QuranEnc, Sunnah.com and HadeethEnc through the Ilm Nafi API.'),
        ];
      case 1:
        return [
          const _Art(icon: CupertinoIcons.location_solid, label: 'PRAYER'),
          const SizedBox(height: 26),
          const Text('Set your prayer location',
              style: TextStyle(
                  color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 10),
          Text(
            hasLocation
                ? 'Your location is already saved. You can switch cities or calculation methods at any time.'
                : 'Ilm Nafi uses your coordinates and timezone to calculate accurate prayer times and alerts.',
            style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.6),
          ),
          const SizedBox(height: 20),
          _ActionCard(
            icon: hasLocation ? CupertinoIcons.check_mark_circled : CupertinoIcons.location,
            title: hasLocation ? 'Location saved' : 'Set location & calculation',
            subtitle: hasLocation ? 'Tap to review your prayer setup' : 'Coordinates, timezone and method',
            onTap: () async {
              await showPrayerSettingsSheet(context);
              if (mounted) setState(() {});
            },
          ),
        ];
      case 2:
        return [
          const _Art(icon: CupertinoIcons.bell, label: 'REMINDERS'),
          const SizedBox(height: 26),
          const Text('Stay consistent',
              style: TextStyle(
                  color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 10),
          const Text(
            'Choose gentle reminders for adhkar, the daily hadith and prayer. You can change or silence them later.',
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.6),
          ),
          const SizedBox(height: 20),
          _ActionCard(
            icon: CupertinoIcons.bell,
            title: 'Set up reminders',
            subtitle: 'Adhkar, hadith, prayer and scholarships',
            onTap: () async {
              await RemindersService.instance.requestPermission();
              if (!mounted) return;
              await Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const RemindersPage()));
              if (mounted) setState(() {});
            },
          ),
        ];
      case 3:
        return [
          const _Art(icon: CupertinoIcons.mic_fill, label: 'RECITATION'),
          const SizedBox(height: 26),
          const Text('Choose your reciter',
              style: TextStyle(
                  color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 10),
          const Text(
            'Pick who recites the Qur\'an. The same choice is used on the Home now-playing card and across the app.',
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.6),
          ),
          const SizedBox(height: 20),
          _ActionCard(
            icon: CupertinoIcons.mic,
            title: 'Select a reciter',
            subtitle: 'Full-surah and ayah-by-ayah catalogues',
            onTap: () => showReciterPicker(context),
          ),
        ];
      default:
        return [
          const _Art(icon: CupertinoIcons.textformat_size, label: 'READING'),
          const SizedBox(height: 26),
          const Text('Make the Qur\'an comfortable',
              style: TextStyle(
                  color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 10),
          const Text(
            'Adjust Arabic and translation size, and choose a paper tone for the reader.',
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.6),
          ),
          const SizedBox(height: 20),
          _ActionCard(
            icon: CupertinoIcons.textformat_size,
            title: 'Reading appearance',
            subtitle: 'Text size and background',
            onTap: () => showReaderSettings(context),
          ),
          const SizedBox(height: 10),
          _ActionCard(
            icon: CupertinoIcons.globe,
            title: 'Language',
            subtitle: '${AppLanguage.optionFor(AppLanguage.current.value).nativeName} · change in Settings',
            onTap: () => Navigator.pop(context),
          ),
        ];
    }
  }
}

class _Art extends StatelessWidget {
  const _Art({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.gold.withValues(alpha: .22),
              Colors.white.withValues(alpha: .03),
            ],
          ),
          border: Border.all(color: AppColors.gold.withValues(alpha: .25)),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: AppColors.gold, size: 46),
          const SizedBox(height: 12),
          Text(label,
              style: const TextStyle(
                  color: AppColors.gold,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6)),
        ]),
      );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: AppColors.gold, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ]),
              ),
              const Icon(CupertinoIcons.chevron_right, color: Colors.white38, size: 17),
            ]),
          ),
        ),
      );
}

class _StepHint extends StatelessWidget {
  const _StepHint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(text,
            style: const TextStyle(color: Colors.white54, fontSize: 12, height: 1.5)),
      );
}
