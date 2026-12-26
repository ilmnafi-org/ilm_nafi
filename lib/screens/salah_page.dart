import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/local_data.dart';
import '../core/reminders.dart';
import '../core/session.dart';
import '../models/models.dart';
import '../services/prayer_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';
import 'adhkar_page.dart';
import 'prayer_settings_page.dart';
import 'prayer_tools.dart';
import 'reminders_page.dart';

class _SalahData {
  const _SalahData({required this.times, this.ramadan});

  final PrayerTimes times;
  final RamadanTimes? ramadan;
}

/// Today's prayer times, the next prayer countdown, Qibla direction, Ramadan
/// suhoor/iftar and the full daily schedule.
class SalahPage extends StatefulWidget {
  const SalahPage({super.key});

  @override
  State<SalahPage> createState() => _SalahPageState();
}

class _SalahPageState extends State<SalahPage> {
  final _prayer = const PrayerService();
  Timer? _ticker;
  int _remaining = 0;
  int _reloadToken = 0;

  bool get _configured => SessionController.instance.settings.hasPrayerLocation;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final next = _remaining;
      if (next <= 0) return;
      setState(() => _remaining = next - 1);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<_SalahData> _load() async {
    PrayerTimes times;
    try {
      times = await _prayer.todayResolved();
      LocalData.instance.cachePrayerTimes(times.toJson());
    } catch (_) {
      final cached = LocalData.instance.cachedPrayerTimes;
      if (cached == null) rethrow;
      times = PrayerTimes.fromJson(cached);
    }
    _remaining = times.next?.inSeconds ?? 0;
    final settings = SessionController.instance.settings;
    final prayer = settings.prayer;
    final timezone = settings.timezone;
    unawaited(RemindersService.instance.schedulePrayerAlerts(
      times,
      beforeMinutes: prayer?.alerts.beforeMinutes ?? 0,
    ));
    RamadanTimes? ramadan;
    if (prayer != null && prayer.hasLocation && timezone != null) {
      try {
        ramadan = await _prayer.ramadan(
          latitude: prayer.latitude,
          longitude: prayer.longitude,
          timezone: timezone,
        );
      } catch (_) {
        ramadan = null;
      }
    }
    return _SalahData(times: times, ramadan: ramadan);
  }

  Future<void> _openSettings() async {
    final changed = await showPrayerSettingsSheet(context);
    if (changed == true && mounted) {
      setState(() => _reloadToken++);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cream,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink),
          ),
          title: const Text('Prayer',
              style: TextStyle(color: AppColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
          centerTitle: true,
          actions: [
            IconButton(
              onPressed: _openSettings,
              tooltip: 'Prayer settings',
              icon: const Icon(CupertinoIcons.slider_horizontal_3, color: AppColors.ink),
            ),
          ],
        ),
        body: !_configured
            ? _SetupPrompt(onSetup: _openSettings)
            : AsyncView<_SalahData>(
                key: ValueKey(_reloadToken),
                load: _load,
                loadingLabel: "Calculating today's prayer times",
                builder: (context, data, refresh) {
                  final times = data.times;
                  final next = times.next;
                  final settings = SessionController.instance.settings;
                  final prayer = settings.prayer;
                  final nextIndex = next == null ? -1 : PrayerTimes.order.indexOf(next.name.toLowerCase());
                  return RefreshIndicator(
                    color: AppColors.forest,
                    onRefresh: refresh,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 7, 20, 32),
                      children: [
                        Text(
                          'TODAY · ${hijriToday().toUpperCase()}',
                          style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 4),
                        Text(Formats.dayLabel(DateTime.now()),
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 11.5)),
                        const SizedBox(height: 7),
                        const Text('Keep the prayer close.',
                            style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.7)),
                        const SizedBox(height: 20),
                        _NextPrayerCard(next: next, remaining: _remaining, timezone: times.timezone),
                        const SizedBox(height: 14),
                        if (prayer != null && prayer.hasLocation)
                          _QiblaCard(
                            latitude: prayer.latitude,
                            longitude: prayer.longitude,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const QiblaPage()),
                            ),
                          ),
                        if (data.ramadan != null) ...[
                          const SizedBox(height: 14),
                          _RamadanCard(data: data.ramadan!),
                        ],
                        const SizedBox(height: 22),
                        Row(children: [
                          const Expanded(
                            child: ContentSectionHeader(title: "Today's schedule"),
                          ),
                          Text('${PrayerTimes.order.length} prayers',
                              style: const TextStyle(
                                  color: AppColors.forest, fontSize: 11, fontWeight: FontWeight.w800)),
                        ]),
                        const SizedBox(height: 10),
                        _ScheduleTimeline(
                          times: times,
                          next: next,
                          nextIndex: nextIndex,
                        ),
                        const SizedBox(height: 20),
                        const ContentSectionHeader(title: 'Prayer tools'),
                        const SizedBox(height: 10),
                        _PrayerToolsGrid(),
                        const SizedBox(height: 20),
                        const ContentSectionHeader(title: 'Prayer setup'),
                        const SizedBox(height: 10),
                        _InfoCard(children: [
                          _InfoRow(label: 'Method', value: times.method),
                          _InfoRow(
                            label: 'Asr school',
                            value: times.asr == 'hanafi' ? 'Hanafi' : 'Standard',
                          ),
                          _InfoRow(
                            label: 'High latitude',
                            value: prayer == null ? '—' : Formats.titleCase(prayer.highLatitude),
                          ),
                          _InfoRow(label: 'Timezone', value: times.timezone),
                          _InfoRow(
                            label: 'Adhan alerts',
                            value: prayer == null
                                ? 'Not set'
                                : prayer.alerts.enabled
                                    ? 'On · ${prayer.alerts.beforeMinutes} min before'
                                    : 'Off',
                          ),
                        ]),
                        const SizedBox(height: 14),
                        _PostSalahCard(
                          onOpen: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const AdhkarPage()),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Times are calculated by the Ilm Nafi API for your saved location. '
                          'For alerts to reach you in the background, notification permissions must '
                          'also be enabled on this device.',
                          style: TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.5),
                        ),
                      ],
                    ),
                  );
                },
              ),
      );
}

class _SetupPrompt extends StatelessWidget {
  const _SetupPrompt({required this.onSetup});
  final VoidCallback onSetup;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(CupertinoIcons.location_solid, color: AppColors.forest, size: 42),
              const SizedBox(height: 16),
              const Text('Set your prayer location',
                  style: TextStyle(color: AppColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'Ilm Nafi needs your coordinates and timezone before it can calculate accurate prayer times and alerts.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onSetup,
                icon: const Icon(CupertinoIcons.location, size: 18),
                label: const Text('Set location'),
              ),
            ],
          ),
        ),
      );
}

class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({required this.next, required this.remaining, required this.timezone});

  final NextPrayer? next;
  final int remaining;
  final String timezone;

  @override
  Widget build(BuildContext context) {
    final name = next == null ? 'Prayer' : Formats.titleCase(next!.name);
    final local = next == null ? '—' : Formats.clock(next!.local);
    final total = next?.inSeconds ?? 0;
    final progress = total <= 0 ? 0.0 : (1 - (remaining / total)).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(19, 18, 19, 18),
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: .18),
              shape: BoxShape.circle,
            ),
            child: const Icon(CupertinoIcons.sun_max_fill, color: AppColors.gold, size: 17),
          ),
          const SizedBox(width: 9),
          const Expanded(
            child: Text('NEXT PRAYER',
                style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4)),
          ),
          Flexible(
            child: Text(timezone,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white60, fontSize: 10.5)),
          ),
        ]),
        const SizedBox(height: 13),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(name,
                  maxLines: 1,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.6,
                      height: 1.05)),
            ),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('at $local',
                style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.gold.withValues(alpha: .35)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(CupertinoIcons.time, color: AppColors.gold, size: 11),
                const SizedBox(width: 4),
                Text('in ${Formats.countdown(Duration(seconds: remaining))}',
                    style: const TextStyle(
                        color: AppColors.gold, fontSize: 11, fontWeight: FontWeight.w800)),
              ]),
            ),
          ]),
        ]),
        const SizedBox(height: 15),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: progress.toDouble(),
            minHeight: 5,
            backgroundColor: Colors.white.withValues(alpha: .14),
            color: AppColors.gold,
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(CupertinoIcons.speaker_2, color: Colors.white60, size: 13),
          const SizedBox(width: 6),
          Expanded(
            child: Text('Adhan at $local',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ]),
      ]),
    );
  }
}

class _QiblaCard extends StatelessWidget {
  const _QiblaCard({
    required this.latitude,
    required this.longitude,
    required this.onTap,
  });

  final double latitude;
  final double longitude;
  final VoidCallback onTap;

  static double _bearing(double lat, double lng) {
    const kaabaLat = 21.4225;
    const kaabaLng = 39.8262;
    final phi1 = lat * math.pi / 180;
    final phi2 = kaabaLat * math.pi / 180;
    final dLng = (kaabaLng - lng) * math.pi / 180;
    final y = math.sin(dLng);
    final x = math.cos(phi1) * math.tan(phi2) - math.sin(phi1) * math.cos(dLng);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  @override
  Widget build(BuildContext context) {
    final bearing = _bearing(latitude, longitude);
    return GestureDetector(
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(children: [
        _QiblaCompass(bearing: bearing),
        const SizedBox(width: 15),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('QIBLA DIRECTION',
                style: TextStyle(
                    color: AppColors.forest,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2)),
            const SizedBox(height: 5),
            Text('${bearing.round()}° from North',
                style: const TextStyle(color: AppColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            const Text('Tap for the full-screen compass with calibration.',
                style: TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.35)),
          ]),
        ),
        const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 16),
      ]),
    ));
  }
}

class _QiblaCompass extends StatelessWidget {
  const _QiblaCompass({required this.bearing});

  final double bearing;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 68,
        height: 68,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.mist,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.line),
            ),
          ),
          const Positioned(
            top: 4,
            child: Text('N',
                style: TextStyle(
                    color: AppColors.forest, fontSize: 9, fontWeight: FontWeight.w800)),
          ),
          Transform.rotate(
            angle: bearing * math.pi / 180,
            child: const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Icon(CupertinoIcons.arrow_up, color: AppColors.coral, size: 28),
            ),
          ),
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(color: AppColors.deepForest, shape: BoxShape.circle),
          ),
        ]),
      );
}

class _ScheduleTimeline extends StatelessWidget {
  const _ScheduleTimeline({required this.times, required this.next, required this.nextIndex});

  final PrayerTimes times;
  final NextPrayer? next;
  final int nextIndex;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    final sunrise = times.moment('sunrise');
    for (var index = 0; index < PrayerTimes.order.length; index++) {
      final key = PrayerTimes.order[index];
      final moment = times.moment(key);
      final isNext = nextIndex == index;
      final passed = nextIndex >= 0 && index < nextIndex;
      rows.add(_PrayerRow(
        name: Formats.titleCase(key),
        time: moment == null ? '—' : Formats.clock(moment.local),
        highlighted: isNext,
        passed: passed,
        icon: _prayerIcon(key),
      ));
      if (key == 'fajr' && sunrise != null) {
        rows.add(_PrayerRow(
          name: 'Sunrise',
          time: Formats.clock(sunrise.local),
          highlighted: false,
          passed: nextIndex > 0,
          icon: CupertinoIcons.sunrise,
          mutedRow: true,
        ));
      }
    }
    return Column(children: rows);
  }

  static IconData _prayerIcon(String name) {
    switch (name) {
      case 'fajr':
        return CupertinoIcons.sunrise;
      case 'dhuhr':
        return CupertinoIcons.sun_max;
      case 'asr':
        return CupertinoIcons.sun_max_fill;
      case 'maghrib':
        return CupertinoIcons.sunset;
      default:
        return CupertinoIcons.moon_stars;
    }
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.name,
    required this.time,
    required this.highlighted,
    required this.passed,
    required this.icon,
    this.mutedRow = false,
  });

  final String name;
  final String time;
  final bool highlighted;
  final bool passed;
  final IconData icon;
  final bool mutedRow;

  @override
  Widget build(BuildContext context) {
    final status = highlighted ? 'NEXT' : passed ? 'PASSED' : 'UPCOMING';
    final statusColor = highlighted
        ? AppColors.coral
        : passed
            ? AppColors.muted
            : AppColors.forest;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: highlighted
            ? const Color(0xFFFFF0DC)
            : mutedRow
                ? const Color(0xFFF7F2E8)
                : AppColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: highlighted ? const Color(0xFFF0D3A8) : AppColors.line,
        ),
      ),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: highlighted
                ? AppColors.coral.withValues(alpha: .14)
                : AppColors.mist,
            shape: BoxShape.circle,
          ),
          child: Icon(icon,
              color: highlighted
                  ? AppColors.coral
                  : mutedRow
                      ? AppColors.muted
                      : AppColors.forest,
              size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                style: TextStyle(
                    color: mutedRow ? AppColors.muted : AppColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(status,
                style: TextStyle(
                    color: statusColor,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1)),
          ]),
        ),
        Text(time,
            style: TextStyle(
                color: mutedRow ? AppColors.muted : AppColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(children: children),
      );
}

class _PrayerToolsGrid extends StatelessWidget {
  const _PrayerToolsGrid();

  @override
  Widget build(BuildContext context) {
    final tools = <_Tool>[
      _Tool(
        icon: CupertinoIcons.calendar,
        color: AppColors.coral,
        title: 'Monthly timetable',
        subtitle: 'Fajr to Isha for the month',
        open: (_) => const MonthlyPrayerPage(),
      ),
      _Tool(
        icon: CupertinoIcons.timer,
        color: AppColors.gold,
        title: 'Countdown',
        subtitle: 'Mosque-style next prayer',
        open: (_) => const PrayerCountdownPage(),
      ),
      _Tool(
        icon: CupertinoIcons.compass,
        color: AppColors.forest,
        title: 'Qibla compass',
        subtitle: 'With calibration guidance',
        open: (_) => const QiblaPage(),
      ),
      _Tool(
        icon: CupertinoIcons.check_mark_circled,
        color: AppColors.forest,
        title: 'Prayer log',
        subtitle: 'Mark and track each salah',
        open: (_) => const PrayerLogPage(),
      ),
      _Tool(
        icon: CupertinoIcons.moon_stars,
        color: AppColors.coral,
        title: 'Ramadan calendar',
        subtitle: 'Suhoor, iftar and fasting',
        open: (_) => const RamadanPage(),
      ),
      _Tool(
        icon: CupertinoIcons.location,
        color: AppColors.gold,
        title: 'Saved locations',
        subtitle: 'Switch between cities',
        open: (_) => const SavedLocationsPage(),
      ),
      _Tool(
        icon: CupertinoIcons.bell,
        color: AppColors.forest,
        title: 'Reminders',
        subtitle: 'Adhan, adhkar and hadith',
        open: (_) => const RemindersPage(),
      ),
      _Tool(
        icon: CupertinoIcons.slider_horizontal_3,
        color: AppColors.coral,
        title: 'Prayer settings',
        subtitle: 'Location and calculation',
        sheet: true,
        open: (_) => const SizedBox.shrink(),
      ),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 520 ? 3 : 2;
      const spacing = 10.0;
      final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: tools.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
          mainAxisExtent: width < 160 ? 92 : 96,
        ),
        itemBuilder: (context, index) {
          final tool = tools[index];
          return Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () async {
                if (tool.sheet) {
                  await showPrayerSettingsSheet(context);
                  return;
                }
                await Navigator.of(context)
                    .push(MaterialPageRoute(builder: tool.open));
              },
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: tool.color.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(tool.icon, color: tool.color, size: 17),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tool.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                height: 1.2)),
                        const SizedBox(height: 3),
                        Text(tool.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 9, height: 1.2)),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          );
        },
      );
    });
  }
}

class _Tool {
  const _Tool({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.open,
    this.sheet = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final WidgetBuilder open;
  final bool sheet;
}

class _PostSalahCard extends StatelessWidget {
  const _PostSalahCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFFEFF4EC),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.forest, shape: BoxShape.circle),
                child: const Icon(CupertinoIcons.sun_max, color: Colors.white, size: 19),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Post-salah adhkar',
                      style: TextStyle(color: AppColors.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
                  SizedBox(height: 3),
                  Text('Remembrance to read after each prayer',
                      style: TextStyle(color: AppColors.muted, fontSize: 11.5)),
                ]),
              ),
              const Icon(CupertinoIcons.chevron_right, color: AppColors.forest, size: 17),
            ]),
          ),
        ),
      );
}

class _RamadanCard extends StatelessWidget {
  const _RamadanCard({required this.data});
  final RamadanTimes data;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xFFEFF4EC), borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('RAMADAN TIMES',
              style: TextStyle(
                  color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _Tick(label: 'Suhoor ends', value: Formats.clock(data.suhoor.local))),
            Container(width: 1, height: 34, color: AppColors.line),
            Expanded(child: _Tick(label: 'Iftar', value: Formats.clock(data.iftar.local))),
            Container(width: 1, height: 34, color: AppColors.line),
            Expanded(
              child: _Tick(
                label: 'Fasting',
                value: '${(data.fastingMinutes / 60).floor()}h ${data.fastingMinutes % 60}m',
              ),
            ),
          ]),
        ]),
      );
}

class _Tick extends StatelessWidget {
  const _Tick({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value,
              maxLines: 1,
              style: const TextStyle(color: AppColors.deepForest, fontSize: 17, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
      ]);
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.ink, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ]),
      );
}
