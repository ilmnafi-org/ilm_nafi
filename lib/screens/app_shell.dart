import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/local_data.dart';
import '../core/reminders.dart';
import '../core/session.dart';
import '../core/snapshots.dart';
import '../i18n/app_language.dart';
import '../models/models.dart';
import '../services/adhkar_service.dart';
import '../services/content_service.dart';
import '../services/hadith_service.dart';
import '../services/prayer_service.dart';
import '../services/quran_audio.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/brand_logo.dart';
import '../widgets/entrance.dart';
import '../widgets/player_widgets.dart';
import 'adhkar_page.dart';
import 'dua_page.dart';
import 'hadith_page.dart';
import 'khatm_page.dart';
import 'learn_page.dart';
import 'library_page.dart';
import 'notifications_page.dart';
import 'onboarding_page.dart';
import 'opportunities_page.dart';
import 'prayer_settings_page.dart';
import 'prayer_tools.dart';
import 'profile_page.dart';
import 'quran_index_page.dart';
import 'quran_playlists_page.dart';
import 'quran_reader_page.dart';
import 'reading_plan_page.dart';
import 'reminders_page.dart';
import 'salah_page.dart';
import 'search_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _HomePage(),
      const QuranBrowsePage(),
      const _PracticePage(),
      const LearnPage(),
      const ProfilePage(),
    ];
    final strings = context.strings;
    final destinations = [
      _Destination(strings.home, CupertinoIcons.house),
      _Destination(strings.quran, CupertinoIcons.book),
      _Destination(strings.practice, CupertinoIcons.bolt),
      _Destination(strings.learn, CupertinoIcons.book_circle),
      _Destination(strings.profile, CupertinoIcons.person),
    ];

    return Scaffold(
      body: Column(children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(.045, 0), end: Offset.zero).animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(key: ValueKey(_selectedIndex), child: pages[_selectedIndex]),
          ),
        ),
        const QuranMiniBar(),
      ]),
      bottomNavigationBar: _BottomNav(
        selectedIndex: _selectedIndex,
        destinations: destinations,
        onSelected: (index) => setState(() => _selectedIndex = index),
      ),
    );
  }
}

class _Destination {
  final String label;
  final IconData icon;
  const _Destination(this.label, this.icon);
}

class _BottomNav extends StatelessWidget {
  final int selectedIndex;
  final List<_Destination> destinations;
  final ValueChanged<int> onSelected;

  const _BottomNav({required this.selectedIndex, required this.destinations, required this.onSelected});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [BoxShadow(color: AppColors.deepForest.withValues(alpha: .08), blurRadius: 20, offset: const Offset(0, -5))],
            border: const Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(destinations.length, (index) {
              final destination = destinations[index];
              final selected = selectedIndex == index;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onSelected(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.mist : Colors.transparent,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(destination.icon, size: 22, color: selected ? AppColors.forest : AppColors.muted),
                        ),
                        const SizedBox(height: 3),
                        Text(destination.label,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                                color: selected ? AppColors.forest : AppColors.muted)),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      );
}

/* -------------------------------------------------------------------------- */
/*                                    Home                                    */
/* -------------------------------------------------------------------------- */

class _HomePage extends StatefulWidget {
  const _HomePage();

  @override
  State<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<_HomePage> {
  final _notifications = const NotificationService();
  late Future<NotificationFeed> _feed = _notifications.inbox(limit: 5);
  int _refreshTick = 0;

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage()));
    if (!mounted) return;
    setState(() {
      _feed = _notifications.inbox(limit: 5);
    });
  }

  Future<void> _refresh() async {
    await SessionController.instance.reloadSettings();
    if (!mounted) return;
    setState(() {
      _feed = _notifications.inbox(limit: 5);
      _refreshTick++;
    });
  }

  @override
  Widget build(BuildContext context) => _PageScaffold(
        child: AnimatedBuilder(
          animation: SessionController.instance,
          builder: (context, _) {
            final user = SessionController.instance.user;
            final settings = SessionController.instance.settings;
            final prayer = settings.prayer;
            final width = MediaQuery.sizeOf(context).width;
            final gutter = width < 380 ? 16.0 : 20.0;
            final prayerKey = ValueKey(
              '${settings.timezone ?? ''}|${prayer?.latitude}|${prayer?.longitude}|'
              '${prayer?.method}|${prayer?.asr}|${prayer?.highLatitude}|$_refreshTick',
            );
            return RefreshIndicator(
              color: AppColors.forest,
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(gutter, 22, gutter, 28),
                children: [
                  Reveal(
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: BrandLogo(compact: true),
                        ),
                      ),
                      Row(children: [
                        IconButton(
                          tooltip: 'Search everything',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const GlobalSearchPage()),
                          ),
                          icon: const Icon(CupertinoIcons.search, color: AppColors.ink),
                        ),
                        FutureBuilder<NotificationFeed>(
                          future: _feed,
                          builder: (context, snapshot) => _BellButton(
                            unread: snapshot.data?.unreadCount ?? 0,
                            onTap: _openNotifications,
                          ),
                        ),
                      ]),
                    ]),
                  ),
                  Reveal(
                    delay: const Duration(milliseconds: 50),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: 24),
                      Text('Assalamu alaikum, ${user?.firstName ?? 'friend'}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 14)),
                      const SizedBox(height: 5),
                      const Text('Make today meaningful.',
                          style: TextStyle(
                              color: AppColors.ink, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.7)),
                    ]),
                  ),
                  const _SetupBanner(),
                  Reveal(
                    delay: const Duration(milliseconds: 100),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: _HomePrayerCard(key: prayerKey),
                    ),
                  ),
                  const _NowPlayingSection(),
                  const _PostSalahPrompt(),
                  const _WorshipSummaryCard(),
                  Reveal(
                    delay: const Duration(milliseconds: 130),
                    child: const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: _HomeReadingPlanCard(),
                    ),
                  ),
                  Reveal(
                    delay: const Duration(milliseconds: 150),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const SizedBox(height: 22),
                      const _SectionHeader(title: "Today's practice", action: 'See all'),
                      const SizedBox(height: 12),
                      const Row(children: [
                        Expanded(child: _AdhkarMiniCard()),
                        SizedBox(width: 12),
                        Expanded(child: _KhatmMiniCard()),
                      ]),
                    ]),
                  ),
                  Reveal(
                    delay: const Duration(milliseconds: 200),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const SizedBox(height: 24),
                      const _SectionHeader(title: 'Continue reading', action: 'Open Qur\'an'),
                      const SizedBox(height: 12),
                      const _ContinueReadingCard(),
                      const SizedBox(height: 12),
                      const _ContinueLearningCard(),
                    ]),
                  ),
                  Reveal(
                    delay: const Duration(milliseconds: 250),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: const _ScholarshipsPreview(),
                    ),
                  ),
                  const _SavedScholarshipsSection(),
                  Reveal(
                    delay: const Duration(milliseconds: 300),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const SizedBox(height: 24),
                      const _SectionHeader(title: 'A moment of remembrance'),
                      const SizedBox(height: 12),
                      const _DuaOfDayCard(),
                    ]),
                  ),
                  Reveal(
                    delay: const Duration(milliseconds: 350),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const SizedBox(height: 24),
                      const _SectionHeader(title: 'Hadith of the day', action: 'All hadith'),
                      const SizedBox(height: 12),
                      const _HadithOfDayCard(),
                    ]),
                  ),
                  Reveal(
                    delay: const Duration(milliseconds: 400),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const SizedBox(height: 24),
                      const _SectionHeader(title: 'Explore Ilm Nafi'),
                      const SizedBox(height: 12),
                      const _QuickLinksGrid(),
                    ]),
                  ),
                ],
              ),
            );
          },
        ),
      );
}

class _SetupBanner extends StatelessWidget {
  const _SetupBanner();

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          if (LocalData.instance.onboardingDone) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Material(
              color: AppColors.gold.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OnboardingPage()),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                  child: Row(children: [
                    const Icon(CupertinoIcons.sparkles, color: AppColors.forest, size: 17),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Finish setting up',
                            style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 2),
                        Text('Prayer, reciter, reminders and reading appearance',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppColors.muted, fontSize: 9.5)),
                      ]),
                    ),
                    IconButton(
                      tooltip: 'Dismiss',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        LocalData.instance.onboardingDone = true;
                      },
                      icon: const Icon(CupertinoIcons.xmark,
                          color: AppColors.muted, size: 15),
                    ),
                  ]),
                ),
              ),
            ),
          );
        },
      );
}

class _PostSalahPrompt extends StatelessWidget {
  const _PostSalahPrompt();

  ({String name, int minutes})? _recentPrayer() {
    final cached = LocalData.instance.cachedPrayerTimes;
    if (cached == null) return null;
    final times = cached['times'];
    if (times is! Map) return null;
    final now = DateTime.now();
    for (final name in PrayerTimes.order) {
      final raw = times[name];
      if (raw is! Map) continue;
      final local = '${raw['local'] ?? ''}';
      final parts = local.split(':');
      if (parts.length < 2) continue;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) continue;
      final at = DateTime(now.year, now.month, now.day, hour, minute);
      final diff = now.difference(at).inMinutes;
      if (diff >= 0 && diff <= 45) {
        return (name: name, minutes: diff);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final recent = _recentPrayer();
    if (recent == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: const Color(0xFFEFF4EC),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AdhkarPage()),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.forest, shape: BoxShape.circle),
                child: const Icon(CupertinoIcons.sun_max, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${Formats.titleCase(recent.name)} adhkar',
                      style: const TextStyle(
                          color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    recent.minutes < 1
                        ? 'The prayer just began. Read the post-salah remembrance.'
                        : 'You prayed ${recent.minutes} min ago — read the post-salah adhkar.',
                    style: const TextStyle(color: AppColors.muted, fontSize: 11, height: 1.3),
                  ),
                ]),
              ),
              const Icon(CupertinoIcons.chevron_right, color: AppColors.forest, size: 16),
            ]),
          ),
        ),
      ),
    );
  }
}

class _WorshipSummaryCard extends StatelessWidget {
  const _WorshipSummaryCard();

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          final data = LocalData.instance;
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Expanded(
                    child: Text('Your worship today',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.mist,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${data.readingStreak} day streak',
                        style: const TextStyle(
                            color: AppColors.forest,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800)),
                  ),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  _SummaryStat(
                    icon: CupertinoIcons.book,
                    value: '${data.todayVerses}',
                    label: 'verses read',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ReadingPlanPage()),
                    ),
                  ),
                  _SummaryStat(
                    icon: CupertinoIcons.check_mark_circled,
                    value: '${data.prayersLoggedOn(DateTime.now())}/5',
                    label: 'prayers logged',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PrayerLogPage()),
                    ),
                  ),
                  FutureBuilder<AdhkarToday>(
                    future: const AdhkarService().today(),
                    builder: (context, snapshot) => _SummaryStat(
                      icon: CupertinoIcons.sun_max,
                      value: '${snapshot.data?.overallPercent ?? 0}%',
                      label: 'adhkar',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AdhkarPage()),
                      ),
                    ),
                  ),
                  _SummaryStat(
                    icon: CupertinoIcons.heart,
                    value: '${data.hadithBookmarks.length}',
                    label: 'saved hadith',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LibraryPage()),
                    ),
                  ),
                ]),
              ]),
            ),
          );
        },
      );
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              Icon(icon, size: 16, color: AppColors.forest),
              const SizedBox(height: 5),
              Text(value,
                  style: const TextStyle(
                      color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 1),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 8.5)),
            ]),
          ),
        ),
      );
}

class _HomeReadingPlanCard extends StatelessWidget {
  const _HomeReadingPlanCard();

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          final data = LocalData.instance;
          final goal = data.dailyVerseGoal;
          final today = data.todayVerses;
          final progress = (today / goal).clamp(0.0, 1.0).toDouble();
          return Material(
            color: AppColors.deepForest,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReadingPlanPage()),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(CupertinoIcons.book, color: AppColors.gold, size: 16),
                    const SizedBox(width: 7),
                    const Expanded(
                      child: Text('Qur\'an reading plan',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800)),
                    ),
                    Text('$today / $goal verses',
                        style: const TextStyle(color: AppColors.mint, fontSize: 10.5)),
                    const SizedBox(width: 4),
                    const Icon(CupertinoIcons.chevron_right, color: Colors.white38, size: 14),
                  ]),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: AppColors.gold,
                      backgroundColor: Colors.white.withValues(alpha: .14),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    today >= goal
                        ? 'Target reached today. May Allah accept it.'
                        : '${goal - today} verses to today\'s target · ${data.readingStreak} day streak',
                    style: const TextStyle(color: Colors.white60, fontSize: 10),
                  ),
                ]),
              ),
            ),
          );
        },
      );
}

class _ContinueLearningCard extends StatelessWidget {
  const _ContinueLearningCard();

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          final recent = LocalData.instance.recentHadith;
          if (recent.isEmpty) {
            return Material(
              color: AppColors.mist,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HadithPage()),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(13),
                  child: Row(children: [
                    Icon(CupertinoIcons.book, color: AppColors.forest, size: 17),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text('Start with a narration from the Prophet ﷺ',
                          style: TextStyle(
                              color: AppColors.ink, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                    Icon(CupertinoIcons.chevron_right, color: AppColors.forest, size: 15),
                  ]),
                ),
              ),
            );
          }
          final hadith = hadithFromSnapshot(recent.first);
          return Material(
            color: AppColors.mist,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => HadithDetailPage(hadith: hadith)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Row(children: [
                  const Icon(CupertinoIcons.book, color: AppColors.forest, size: 17),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('CONTINUE LEARNING',
                          style: TextStyle(
                              color: AppColors.forest,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .9)),
                      const SizedBox(height: 2),
                      Text(hadith.reference,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  const Icon(CupertinoIcons.chevron_right, color: AppColors.forest, size: 15),
                ]),
              ),
            ),
          );
        },
      );
}

class _SavedScholarshipsSection extends StatelessWidget {
  const _SavedScholarshipsSection();

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          final saved = LocalData.instance.savedScholarships;
          if (saved.isEmpty) return const SizedBox.shrink();
          return Reveal(
            delay: const Duration(milliseconds: 280),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: 24),
              const _SectionHeader(title: 'Saved scholarships', action: 'My library'),
              const SizedBox(height: 12),
              ...saved.take(2).map((snapshot) {
                final item = scholarshipFromSnapshot(snapshot);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ScholarshipDetailPage(scholarship: item),
                      )),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Row(children: [
                          const Icon(CupertinoIcons.briefcase,
                              color: AppColors.forest, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: AppColors.ink,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text('${item.deadlineText} · ${item.hostCountry}',
                                      style: const TextStyle(
                                          color: AppColors.muted, fontSize: 10)),
                                ]),
                          ),
                          const Icon(CupertinoIcons.chevron_right,
                              color: AppColors.muted, size: 15),
                        ]),
                      ),
                    ),
                  ),
                );
              }),
            ]),
          );
        },
      );
}

class _NowPlayingSection extends StatelessWidget {
  const _NowPlayingSection();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: QuranAudioController.shared,
        builder: (context, _) {
          final audio = QuranAudioController.shared;
          final active = audio.hasCurrent ||
              audio.playing ||
              audio.loading ||
              audio.error != null;
          if (!active) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: _NowPlayingCard(audio: audio),
          );
        },
      );
}

class _NowPlayingCard extends StatelessWidget {
  const _NowPlayingCard({required this.audio});

  final QuranAudioController audio;

  @override
  Widget build(BuildContext context) {
    final canStep = audio.hasCurrent && !audio.loading;
    final hasError = audio.error != null;
    return GestureDetector(
      onTap: () => showQuranPlayer(context),
      child: Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF175B51), AppColors.deepForest, Color(0xFF0B312D)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepForest.withValues(alpha: .22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: .16),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gold.withValues(alpha: .35)),
            ),
            child: const Icon(CupertinoIcons.music_note_2, color: AppColors.gold, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('NOW PLAYING',
                  style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4)),
              const SizedBox(height: 4),
              Text('Surah ${audio.surahName}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                      letterSpacing: -.3)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(CupertinoIcons.mic_fill, color: AppColors.mint, size: 11),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(audio.reciter.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.mint, fontSize: 11.5)),
                ),
              ]),
            ]),
          ),
          if (audio.surahArabicName.isNotEmpty) ...[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 66),
              child: Text(
                audio.surahArabicName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  color: Colors.white,
                  fontSize: 17,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 16),
        _HomeAudioProgress(audio: audio),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _PlayerIconButton(
            tooltip: audio.isChapter ? 'Rewind 10 seconds' : 'Previous ayah',
            icon: CupertinoIcons.backward_end_fill,
            size: 40,
            enabled: canStep,
            onTap: audio.skipPrevious,
          ),
          const SizedBox(width: 18),
          SizedBox(
            width: 54,
            height: 54,
            child: Material(
              color: AppColors.gold,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: audio.toggle,
                child: Center(
                  child: audio.loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.2, color: AppColors.deepForest),
                        )
                      : Icon(
                          audio.playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                          color: AppColors.deepForest,
                          size: 25,
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          _PlayerIconButton(
            tooltip: audio.isChapter ? 'Forward 10 seconds' : 'Next ayah',
            icon: CupertinoIcons.forward_end_fill,
            size: 40,
            enabled: canStep,
            onTap: audio.skipNext,
          ),
        ]),
        const SizedBox(height: 11),
        Text(
          audio.sleepTimerActive
              ? '${audio.stateLabel} · sleeps in ${formatPlaybackTime(audio.sleepRemaining)}'
              : audio.stateLabel,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: hasError ? const Color(0xFFFFB4A8) : Colors.white70,
            fontSize: 10.5,
            height: 1.35,
            fontWeight: FontWeight.w600,
            letterSpacing: .1,
          ),
        ),
      ]),
    ));
  }
}

class _PlayerIconButton extends StatelessWidget {
  const _PlayerIconButton({
    required this.tooltip,
    required this.icon,
    required this.size,
    required this.enabled,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final double size;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: SizedBox(
          width: size,
          height: size,
          child: Material(
            color: Colors.white.withValues(alpha: .10),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: enabled ? onTap : null,
              child: Icon(
                icon,
                size: 19,
                color: enabled ? Colors.white : Colors.white30,
              ),
            ),
          ),
        ),
      );
}

class _HomeAudioProgress extends StatelessWidget {
  const _HomeAudioProgress({required this.audio});

  final QuranAudioController audio;

  static String _duration(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final track = Colors.white.withValues(alpha: .16);
    if (!audio.hasCurrent) {
      return Column(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Container(height: 5, color: track),
        ),
        const SizedBox(height: 7),
        const Row(children: [
          Text('0:00', style: TextStyle(color: Colors.white60, fontSize: 10)),
          Spacer(),
          Text('0:00', style: TextStyle(color: Colors.white60, fontSize: 10)),
        ]),
      ]);
    }
    return StreamBuilder<Duration?>(
      stream: audio.durationStream,
      builder: (context, durationSnapshot) {
        final duration = durationSnapshot.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: audio.positionStream,
          builder: (context, positionSnapshot) {
            final position = positionSnapshot.data ?? Duration.zero;
            final total = duration.inMilliseconds;
            final value =
                total > 0 ? (position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;
            return Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value.toDouble(),
                  minHeight: 5,
                  backgroundColor: track,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: 7),
              Row(children: [
                Text(_duration(position),
                    style: const TextStyle(color: Colors.white60, fontSize: 10)),
                const Spacer(),
                Text(_duration(duration),
                    style: const TextStyle(color: Colors.white60, fontSize: 10)),
              ]),
            ]);
          },
        );
      },
    );
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton({required this.unread, required this.onTap});

  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          _RoundIconButton(icon: CupertinoIcons.bell, onTap: onTap),
          if (unread > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 17),
                decoration: BoxDecoration(color: AppColors.coral, borderRadius: BorderRadius.circular(10)),
                child: Text('$unread',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800)),
              ),
            ),
        ],
      );
}

class _HomePrayerCard extends StatefulWidget {
  const _HomePrayerCard({super.key});

  @override
  State<_HomePrayerCard> createState() => _HomePrayerCardState();
}

class _HomePrayerCardState extends State<_HomePrayerCard> {
  late Future<PrayerTimes?> _future = _load();
  Timer? _ticker;
  int _seconds = 0;

  bool get _configured => SessionController.instance.settings.hasPrayerLocation;

  Future<PrayerTimes?> _load() {
    _seconds = 0;
    return _loadTimes();
  }

  Future<PrayerTimes?> _loadTimes() async {
    final times = await const PrayerService().todayOrFallback();
    if (times != null) {
      LocalData.instance.cachePrayerTimes(times.toJson());
      final prayer = SessionController.instance.settings.prayer;
      unawaited(RemindersService.instance.schedulePrayerAlerts(
        times,
        beforeMinutes: prayer?.alerts.beforeMinutes ?? 0,
      ));
      return times;
    }
    final cached = LocalData.instance.cachedPrayerTimes;
    return cached == null ? null : PrayerTimes.fromJson(cached);
  }

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (!_configured) return;
      setState(() {
        _seconds++;
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _reload() => setState(() {
        _future = _load();
      });

  Future<void> _openSettings() async {
    final changed = await showPrayerSettingsSheet(context);
    if (!mounted) return;
    if (changed == true) _reload();
  }

  Duration _remainingFor(NextPrayer next) {
    final target = DateTime.tryParse(next.at);
    if (target != null) {
      final diff = target.toLocal().difference(DateTime.now());
      return diff.isNegative ? Duration.zero : diff;
    }
    final left = next.inSeconds - _seconds;
    return Duration(seconds: left < 0 ? 0 : left);
  }

  @override
  Widget build(BuildContext context) {
    if (!_configured) return _SetupPrayerCard(onTap: _openSettings);

    return FutureBuilder<PrayerTimes?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _PrayerCardShell(
            child: SizedBox(
              height: 118,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.gold),
                  ),
                  SizedBox(height: 12),
                  Text('Calculating prayer times…',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          );
        }

        final times = snapshot.data;
        if (times == null) {
          return _PrayerErrorCard(onRetry: _reload, onSettings: _openSettings);
        }

        final next = times.next;
        final name = next == null ? 'Prayer' : Formats.titleCase(next.name);
        final remaining = next == null ? Duration.zero : _remainingFor(next);
        final nextName = next?.name.toLowerCase();

        return _PrayerCardShell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalahPage())),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: .16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(CupertinoIcons.sun_max_fill, color: AppColors.gold, size: 16),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'NEXT SALAH',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  const Icon(CupertinoIcons.chevron_right, color: Colors.white60, size: 17),
                ],
              ),
              const SizedBox(height: 13),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        name,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.6,
                          height: 1.05,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        next == null ? '—' : 'at ${Formats.clock(next.local)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      if (next != null) ...[
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.gold.withValues(alpha: .35)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(CupertinoIcons.time, color: AppColors.gold, size: 11),
                              const SizedBox(width: 4),
                              Text(
                                'in ${Formats.countdown(remaining)}',
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Container(height: 1, color: Colors.white.withValues(alpha: .12)),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final prayer in PrayerTimes.order)
                    Expanded(
                      child: _PrayerTimeSlot(
                        label: Formats.titleCase(prayer),
                        time: times.moment(prayer) == null ? '-' : Formats.clock(times.moment(prayer)!.local),
                        highlighted: nextName == prayer,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(CupertinoIcons.moon_stars, color: AppColors.mint, size: 11),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    hijriToday(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.mint, fontSize: 10),
                  ),
                ),
                Text(
                  Formats.dayLabel(DateTime.now()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white38, fontSize: 10),
                ),
              ]),
            ],
          ),
        );
      },
    );
  }
}

class _PrayerCardShell extends StatelessWidget {
  const _PrayerCardShell({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(26),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF175B51), AppColors.deepForest, Color(0xFF0B312D)],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.deepForest.withValues(alpha: .22),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -34,
                  top: -46,
                  child: IgnorePointer(
                    child: Container(
                      width: 132,
                      height: 132,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.gold.withValues(alpha: .17),
                            AppColors.gold.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(padding: const EdgeInsets.fromLTRB(18, 17, 18, 15), child: child),
              ],
            ),
          ),
        ),
      );
}

class _PrayerTimeSlot extends StatelessWidget {
  const _PrayerTimeSlot({required this.label, required this.time, required this.highlighted});

  final String label;
  final String time;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              maxLines: 1,
              style: TextStyle(
                color: highlighted ? AppColors.gold : Colors.white,
                fontSize: 11.5,
                fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              style: TextStyle(
                color: highlighted ? AppColors.gold : Colors.white60,
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                letterSpacing: .4,
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 6,
            child: highlighted
                ? Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                  )
                : null,
          ),
        ],
      );
}

class _SetupPrayerCard extends StatelessWidget {
  const _SetupPrayerCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFF3DF), Color(0xFFFFFEFA)],
              ),
              border: Border.all(color: const Color(0xFFF0D8B4)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(17),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.coral.withValues(alpha: .14), shape: BoxShape.circle),
                    child: const Icon(CupertinoIcons.location_solid, color: AppColors.coral, size: 20),
                  ),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Set up prayer times',
                            style: TextStyle(color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                        SizedBox(height: 4),
                        Text('Add your location to see the next salah and today\'s times.',
                            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.35)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.forest, shape: BoxShape.circle),
                    child: const Icon(CupertinoIcons.arrow_right, color: Colors.white, size: 16),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _PrayerErrorCard extends StatelessWidget {
  const _PrayerErrorCard({required this.onRetry, required this.onSettings});

  final VoidCallback onRetry;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => _PrayerCardShell(
        onTap: onRetry,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.coral.withValues(alpha: .18), shape: BoxShape.circle),
                  child: const Icon(CupertinoIcons.exclamationmark_circle, color: AppColors.gold, size: 18),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Prayer times unavailable',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                ),
                const Icon(CupertinoIcons.refresh, color: Colors.white60, size: 18),
              ],
            ),
            const SizedBox(height: 9),
            const Text(
              'We could not calculate today\'s times. Tap to retry or check your saved location.',
              style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onSettings,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.gold,
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  minimumSize: const Size(0, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Prayer settings', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              ),
            ),
          ],
        ),
      );
}

class _AdhkarMiniCard extends StatefulWidget {
  const _AdhkarMiniCard();

  @override
  State<_AdhkarMiniCard> createState() => _AdhkarMiniCardState();
}

class _AdhkarMiniCardState extends State<_AdhkarMiniCard> {
  late Future<AdhkarToday> _future = const AdhkarService().today();

  Future<void> _open() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdhkarPage()));
    if (!mounted) return;
    setState(() {
      _future = const AdhkarService().today();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AdhkarToday>(
        future: _future,
        builder: (context, snapshot) {
          final today = snapshot.data;
          final percent = today?.overallPercent ?? 0;
          return _MiniCard(
            icon: CupertinoIcons.sun_max,
            color: AppColors.gold,
            title: 'Adhkar',
            subtitle: today == null ? 'Checking…' : '$percent% today',
            progress: percent / 100,
            onTap: _open,
          );
        },
      );
}

class _KhatmMiniCard extends StatefulWidget {
  const _KhatmMiniCard();

  @override
  State<_KhatmMiniCard> createState() => _KhatmMiniCardState();
}

class _KhatmMiniCardState extends State<_KhatmMiniCard> {
  late Future<KhatmPlan?> _future = const QuranService().khatm();

  Future<void> _open() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const KhatmPage()));
    if (!mounted) return;
    setState(() {
      _future = const QuranService().khatm();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<KhatmPlan?>(
        future: _future,
        builder: (context, snapshot) {
          final plan = snapshot.data;
          return _MiniCard(
            icon: CupertinoIcons.book,
            color: AppColors.coral,
            title: 'Khatm',
            subtitle: plan == null ? 'Start a plan' : '${plan.percent.toStringAsFixed(0)}% complete',
            progress: plan == null ? 0 : plan.percent / 100,
            onTap: _open,
          );
        },
      );
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: color.withValues(alpha: .12), shape: BoxShape.circle),
                child: Icon(icon, size: 19, color: color),
              ),
              const SizedBox(height: 14),
              Text(title,
                  style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.clamp(0, 1).toDouble(),
                  minHeight: 5,
                  backgroundColor: color.withValues(alpha: .12),
                  color: color,
                ),
              ),
            ]),
          ),
        ),
      );
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard();

  Future<List<Object?>> _load() async {
    ReadingProgress? progress;
    List<Surah> surahs = const [];
    try {
      progress = await const QuranService().progress();
      surahs = await const QuranService().surahs();
    } catch (_) {}
    return [progress, surahs];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Object?>>(
        future: _load(),
        builder: (context, snapshot) {
          final results = snapshot.data;
          final progress = results != null ? results[0] as ReadingProgress? : null;
          final surahs = results != null ? results[1] as List<Surah> : const <Surah>[];
          Surah? surah;
          if (progress != null && progress.exists) {
            for (final item in surahs) {
              if (item.id == progress.surahId) surah = item;
            }
          }
          final target = surah ?? (surahs.isNotEmpty ? surahs.first : null);
          return _CardShell(
            onTap: target == null
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => QuranReaderPage(surah: target)),
                    ),
            child: Row(children: [
              Container(
                width: 48,
                height: 58,
                decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(12)),
                child: const Icon(CupertinoIcons.book, color: AppColors.forest, size: 27),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    surah == null ? 'Start reading' : 'Surah ${surah.name}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    surah == null
                        ? 'Open the Qur\'an'
                        : 'Pick up where you left off · ${surah.ayahCount} verses',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                ]),
              ),
              const Icon(CupertinoIcons.chevron_right, color: AppColors.forest, size: 20),
            ]),
          );
        },
      );
}

class _ScholarshipsPreview extends StatelessWidget {
  const _ScholarshipsPreview();

  @override
  Widget build(BuildContext context) => FutureBuilder<Paged<Scholarship>>(
        future: const ScholarshipService().list(limit: 2),
        builder: (context, snapshot) {
          final items = snapshot.data?.items ?? const <Scholarship>[];
          return Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const OpportunitiesPage()),
              ),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: .18), borderRadius: BorderRadius.circular(14)),
                      child: const Icon(CupertinoIcons.briefcase, color: AppColors.forest, size: 24),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('EXPLORE OPPORTUNITIES',
                            style: TextStyle(
                                color: AppColors.forest,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1)),
                        SizedBox(height: 6),
                        Text('Verified scholarships',
                            style:
                                TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
                      ]),
                    ),
                    const Icon(CupertinoIcons.arrow_up_right, color: AppColors.forest, size: 19),
                  ]),
                  if (items.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    ...items.map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(children: [
                            const Icon(CupertinoIcons.circle_fill, color: AppColors.coral, size: 6),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                            ),
                          ]),
                        )),
                  ],
                ]),
              ),
            ),
          );
        },
      );
}

class _DuaOfDayCard extends StatelessWidget {
  const _DuaOfDayCard();

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Dua>>(
        future: const DuaService().duasBySlug('guidance'),
        builder: (context, snapshot) {
          final duas = snapshot.data;
          if (duas == null || duas.isEmpty) {
            return const _CardShell(
              child: SizedBox(
                height: 60,
                child: Center(child: CircularProgressIndicator(color: AppColors.forest)),
              ),
            );
          }
          final dua = duas.first;
          return Container(
            padding: const EdgeInsets.fromLTRB(19, 17, 19, 18),
            decoration: BoxDecoration(color: const Color(0xFFFFF5E4), borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(dua.arabicText,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      color: AppColors.deepForest, fontSize: 22, height: 1.7, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(dua.translation,
                  style: const TextStyle(color: AppColors.ink, fontSize: 13, height: 1.45)),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DuaPage()),
                ),
                child: const Text('All du\'a ›',
                    style: TextStyle(color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800)),
              ),
            ]),
          );
        },
      );
}

class _HadithOfDayCard extends StatelessWidget {
  const _HadithOfDayCard();

  @override
  Widget build(BuildContext context) => FutureBuilder<Paged<Hadith>>(
        future: const HadithService().hadiths('bukhari', '1', page: 1, limit: 1),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _CardShell(
              child: SizedBox(
                height: 96,
                child: Center(child: CircularProgressIndicator(color: AppColors.forest)),
              ),
            );
          }
          final items = snapshot.data?.items ?? const <Hadith>[];
          if (items.isEmpty) {
            return _CardShell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HadithPage()),
              ),
              child: Row(children: [
                const Icon(CupertinoIcons.book, color: AppColors.forest),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Open the Hadith library',
                      style: TextStyle(color: AppColors.ink, fontSize: 14, fontWeight: FontWeight.w800)),
                ),
                const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
              ]),
            );
          }
          final hadith = items.first;
          final english = hadith.english.replaceAll(RegExp(r'\s+'), ' ').trim();
          final grade = hadith.grades.isEmpty ? null : hadith.grades.first;
          return Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => HadithDetailPage(hadith: hadith)),
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(CupertinoIcons.book_solid, color: AppColors.forest, size: 18),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(hadith.reference.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.forest,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1)),
                        if (hadith.chapterTitle.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(hadith.chapterTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                        ],
                      ]),
                    ),
                    const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
                  ]),
                  const SizedBox(height: 12),
                  Text(
                    hadith.arabic,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontFamily: 'Amiri',
                        color: AppColors.deepForest,
                        fontSize: 21,
                        height: 1.8,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(english,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.ink, fontSize: 13, height: 1.5)),
                  const SizedBox(height: 11),
                  Row(children: [
                    if (grade != null)
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF4EC),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(grade,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.forest, fontSize: 9.5, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    const Spacer(),
                    const Text('Read narration',
                        style: TextStyle(color: AppColors.forest, fontSize: 11, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 3),
                    const Icon(CupertinoIcons.arrow_right, color: AppColors.forest, size: 12),
                  ]),
                ]),
              ),
            ),
          );
        },
      );
}

class _QuickLinksGrid extends StatelessWidget {
  const _QuickLinksGrid();

  @override
  Widget build(BuildContext context) {
    final links = <_QuickLink>[
      _QuickLink(
        title: 'Prayer times',
        icon: CupertinoIcons.clock,
        color: AppColors.coral,
        open: (context) => const SalahPage(),
      ),
      _QuickLink(
        title: 'Hadith library',
        icon: CupertinoIcons.book,
        color: AppColors.forest,
        open: (context) => const HadithPage(),
      ),
      _QuickLink(
        title: 'Adhkar',
        icon: CupertinoIcons.sun_max,
        color: AppColors.gold,
        open: (context) => const AdhkarPage(),
      ),
      _QuickLink(
        title: 'Du\'a',
        icon: CupertinoIcons.hand_thumbsup,
        color: AppColors.forest,
        open: (context) => const DuaPage(),
      ),
      _QuickLink(
        title: 'Qur\'an index',
        icon: CupertinoIcons.square_grid_2x2,
        color: AppColors.forest,
        open: (context) => const QuranIndexPage(),
      ),
      _QuickLink(
        title: 'Playlists',
        icon: CupertinoIcons.music_albums,
        color: AppColors.coral,
        open: (context) => const QuranPlaylistsPage(),
      ),
      _QuickLink(
        title: 'My library',
        icon: CupertinoIcons.folder,
        color: AppColors.gold,
        open: (context) => const LibraryPage(),
      ),
      _QuickLink(
        title: 'Reading plan',
        icon: CupertinoIcons.book_circle,
        color: AppColors.forest,
        open: (context) => const ReadingPlanPage(),
      ),
      _QuickLink(
        title: 'Reminders',
        icon: CupertinoIcons.bell,
        color: AppColors.coral,
        open: (context) => const RemindersPage(),
      ),
      _QuickLink(
        title: 'Search',
        icon: CupertinoIcons.search,
        color: AppColors.forest,
        open: (context) => const GlobalSearchPage(),
      ),
      _QuickLink(
        title: 'Ramadan',
        icon: CupertinoIcons.moon_stars,
        color: AppColors.gold,
        open: (context) => const RamadanPage(),
      ),
      _QuickLink(
        title: 'Setup guide',
        icon: CupertinoIcons.sparkles,
        color: AppColors.coral,
        open: (context) => const OnboardingPage(),
      ),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: links.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 74,
      ),
      itemBuilder: (context, index) {
        final link = links[index];
        return Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => link.open(context)),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: link.color.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(link.icon, color: link.color, size: 18),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(link.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          height: 1.2)),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _QuickLink {
  const _QuickLink({required this.title, required this.icon, required this.color, required this.open});

  final String title;
  final IconData icon;
  final Color color;
  final WidgetBuilder open;
}

/* -------------------------------------------------------------------------- */
/*                                  Practice                                  */
/* -------------------------------------------------------------------------- */

class _PracticePage extends StatelessWidget {
  const _PracticePage();

  @override
  Widget build(BuildContext context) => _PageScaffold(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          children: [
            const _PageTitle(eyebrow: 'BUILD THE HABIT', title: 'Practice'),
            const SizedBox(height: 10),
            const Text('Small, consistent steps that stay with you.',
                style: TextStyle(color: AppColors.muted, fontSize: 15)),
            const SizedBox(height: 23),
            const AdhkarTodayCard(),
            const SizedBox(height: 15),
            _PracticeTile(
              icon: CupertinoIcons.sun_max,
              color: AppColors.gold,
              title: 'Daily adhkar',
              subtitle: 'Morning, evening and post-salah remembrance',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdhkarPage())),
            ),
            const SizedBox(height: 12),
            _PracticeTile(
              icon: CupertinoIcons.book,
              color: AppColors.coral,
              title: 'Qur\'an khatm',
              subtitle: 'Create a plan and track your pages',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const KhatmPage())),
            ),
            const SizedBox(height: 12),
            _PracticeTile(
              icon: CupertinoIcons.clock,
              color: AppColors.forest,
              title: 'Prayer times',
              subtitle: 'Today\'s salah and Ramadan timings',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalahPage())),
            ),
            const SizedBox(height: 22),
            const _SectionHeader(title: 'Your rhythm'),
            const SizedBox(height: 12),
            const _RhythmCard(),
          ],
        ),
      );
}

class _RhythmCard extends StatelessWidget {
  const _RhythmCard();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: FutureBuilder<AdhkarToday>(
          future: const AdhkarService().today(),
          builder: (context, snapshot) {
            final today = snapshot.data;
            final done = [
              today?.morningCompleted ?? false,
              today?.eveningCompleted ?? false,
              today?.postSalahCompleted ?? false,
            ].where((value) => value).length;
            return Row(children: [
              _Stat(value: '$done/3', label: 'adhkar sets'),
              const _VerticalDivider(),
              _Stat(value: '${today?.overallPercent ?? 0}%', label: 'today'),
              const _VerticalDivider(),
              const _Stat(value: '604', label: 'khatm pages'),
            ]);
          },
        ),
      );
}

class _PracticeTile extends StatelessWidget {
  const _PracticeTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration:
                    BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
              ),
              const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 16),
            ]),
          ),
        ),
      );
}

/* -------------------------------------------------------------------------- */
/*                               Shared pieces                                */
/* -------------------------------------------------------------------------- */

class _PageScaffold extends StatelessWidget {
  final Widget child;
  const _PageScaffold({required this.child});
  @override
  Widget build(BuildContext context) => SafeArea(child: child);
}

class _PageTitle extends StatelessWidget {
  final String eyebrow;
  final String title;
  const _PageTitle({required this.eyebrow, required this.title});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(eyebrow,
            style: const TextStyle(
                color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
        const SizedBox(height: 7),
        Text(title,
            style: const TextStyle(
                color: AppColors.ink, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.8)),
      ]);
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  const _SectionHeader({required this.title, this.action});
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(title,
            style: const TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
        if (action != null)
          Text(action!,
              style: const TextStyle(
                  color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800)),
      ]);
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.line),
            ),
            child: child,
          ),
        ),
      );
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: AppColors.ink, size: 20),
          ),
        ),
      );
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(value,
              style: const TextStyle(color: AppColors.forest, fontWeight: FontWeight.w800, fontSize: 20)),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        ]),
      );
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();
  @override
  Widget build(BuildContext context) => Container(width: 1, height: 30, color: AppColors.line);
}
