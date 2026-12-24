import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/session.dart';
import '../i18n/app_language.dart';
import '../models/models.dart';
import '../services/adhkar_service.dart';
import '../services/content_service.dart';
import '../services/prayer_service.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/brand_logo.dart';
import 'adhkar_page.dart';
import 'dua_page.dart';
import 'khatm_page.dart';
import 'learn_page.dart';
import 'notifications_page.dart';
import 'opportunities_page.dart';
import 'prayer_settings_page.dart';
import 'profile_page.dart';
import 'quran_reader_page.dart';
import 'salah_page.dart';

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
      body: AnimatedSwitcher(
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

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage()));
    if (!mounted) return;
    setState(() => _feed = _notifications.inbox(limit: 5));
  }

  @override
  Widget build(BuildContext context) => _PageScaffold(
        child: AnimatedBuilder(
          animation: SessionController.instance,
          builder: (context, _) {
            final user = SessionController.instance.user;
            final settings = SessionController.instance.settings;
            final prayer = settings.prayer;
            final prayerKey = ValueKey(
              '${settings.timezone ?? ''}|${prayer?.latitude}|${prayer?.longitude}|'
              '${prayer?.method}|${prayer?.asr}|${prayer?.highLatitude}',
            );
            return RefreshIndicator(
              color: AppColors.forest,
              onRefresh: () async {
                await SessionController.instance.reloadSettings();
                if (!mounted) return;
                setState(() {
                  _feed = _notifications.inbox(limit: 5);
                });
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const BrandLogo(compact: true),
                    FutureBuilder<NotificationFeed>(
                      future: _feed,
                      builder: (context, snapshot) => _BellButton(
                        unread: snapshot.data?.unreadCount ?? 0,
                        onTap: _openNotifications,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 27),
                  Text('Assalamu alaikum, ${user?.firstName ?? 'friend'}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 14)),
                  const SizedBox(height: 5),
                  const Text('Make today meaningful.',
                      style: TextStyle(
                          color: AppColors.ink, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.7)),
                  const SizedBox(height: 20),
                  _HomePrayerCard(key: prayerKey),
                  const SizedBox(height: 22),
                  const _SectionHeader(title: "Today's practice", action: 'See all'),
                  const SizedBox(height: 12),
                  Row(children: [
                    const Expanded(child: _AdhkarMiniCard()),
                    const SizedBox(width: 12),
                    Expanded(child: _KhatmMiniCard()),
                  ]),
                  const SizedBox(height: 24),
                  const _SectionHeader(title: 'Continue reading', action: 'Open Qur\'an'),
                  const SizedBox(height: 12),
                  const _ContinueReadingCard(),
                  const SizedBox(height: 24),
                  const _ScholarshipsPreview(),
                  const SizedBox(height: 24),
                  const _SectionHeader(title: 'A moment of remembrance'),
                  const SizedBox(height: 12),
                  const _DuaOfDayCard(),
                ],
              ),
            );
          },
        ),
      );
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
  late Future<PrayerTimes?> _future = const PrayerService().todayOrFallback();

  bool get _configured => SessionController.instance.settings.hasPrayerLocation;

  Future<void> _openSettings() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PrayerSettingsPage()),
    );
    if (!mounted) return;
    if (changed == true) {
      setState(() => _future = const PrayerService().todayOrFallback());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_configured) {
      return _CardShell(
        onTap: _openSettings,
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: const Color(0xFFFFF0DC), borderRadius: BorderRadius.circular(13)),
            child: const Icon(CupertinoIcons.location, color: AppColors.coral, size: 20),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Set your prayer location',
                  style: TextStyle(color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text('Needed for accurate prayer times and alerts',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
          const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
        ]),
      );
    }

    return FutureBuilder<PrayerTimes?>(
      future: _future,
      builder: (context, snapshot) {
        final times = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _CardShell(
            child: const SizedBox(
              height: 92,
              child: Center(child: CircularProgressIndicator(color: AppColors.forest)),
            ),
          );
        }
        if (times == null) {
          return _CardShell(
            onTap: _openSettings,
            child: const Row(children: [
              Icon(CupertinoIcons.exclamationmark_circle, color: AppColors.coral, size: 20),
              SizedBox(width: 11),
              Expanded(
                child: Text('Prayer times are unavailable right now. Tap to check your settings.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
              ),
            ]),
          );
        }
        final next = times.next;
        final name = next == null ? 'Prayer' : Formats.titleCase(next.name);
        return _CardShell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalahPage())),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xFFFFF0DC), borderRadius: BorderRadius.circular(13)),
                  child: const Icon(CupertinoIcons.sun_max, color: AppColors.coral, size: 20),
                ),
                const SizedBox(width: 11),
                const Text('Next salah',
                    style: TextStyle(color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
              ]),
              const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
            ]),
            const SizedBox(height: 16),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(name, style: const TextStyle(color: AppColors.ink, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  next == null ? '' : 'at ${Formats.clock(next.local)}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              for (final prayer in PrayerTimes.order)
                if (times.moment(prayer) != null)
                  Expanded(
                    child: Column(children: [
                      Text(Formats.clock(times.moment(prayer)!.local),
                          style: const TextStyle(
                              color: AppColors.ink, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(Formats.titleCase(prayer).substring(0, 3).toUpperCase(),
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 8.5, fontWeight: FontWeight.w800)),
                    ]),
                  ),
              ],
            ),
          ]),
        );
      },
    );
  }
}

class _AdhkarMiniCard extends StatelessWidget {
  const _AdhkarMiniCard();

  @override
  Widget build(BuildContext context) => FutureBuilder<AdhkarToday>(
        future: const AdhkarService().today(),
        builder: (context, snapshot) {
          final today = snapshot.data;
          final percent = today?.overallPercent ?? 0;
          return _MiniCard(
            icon: CupertinoIcons.sun_max,
            color: AppColors.gold,
            title: 'Adhkar',
            subtitle: today == null ? 'Checking…' : '$percent% today',
            progress: percent / 100,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdhkarPage())),
          );
        },
      );
}

class _KhatmMiniCard extends StatelessWidget {
  const _KhatmMiniCard();

  @override
  Widget build(BuildContext context) => FutureBuilder<KhatmPlan?>(
        future: const QuranService().khatm(),
        builder: (context, snapshot) {
          final plan = snapshot.data;
          return _MiniCard(
            icon: CupertinoIcons.book,
            color: AppColors.coral,
            title: 'Khatm',
            subtitle: plan == null ? 'Start a plan' : '${plan.percent.toStringAsFixed(0)}% complete',
            progress: plan == null ? 0 : plan.percent / 100,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const KhatmPage())),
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
