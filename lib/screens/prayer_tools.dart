import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../core/app_data.dart';
import '../core/formatters.dart';
import '../core/local_data.dart';
import '../core/session.dart';
import '../models/models.dart';
import '../services/prayer_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';

String hijriToday([DateTime? date]) {
  final hijri = HijriCalendar.fromDate(date ?? DateTime.now());
  return '${hijri.hDay} ${hijri.getLongMonthName()} ${hijri.hYear} AH';
}

String gregorianLong(DateTime date) =>
    '${Formats.dayLabel(date)}, ${date.year}';

String monthName(int month) => Formats.monthName(month);

/* -------------------------------------------------------------------------- */
/*                             Monthly timetable                              */
/* -------------------------------------------------------------------------- */

class MonthlyPrayerPage extends StatefulWidget {
  const MonthlyPrayerPage({super.key});

  @override
  State<MonthlyPrayerPage> createState() => _MonthlyPrayerPageState();
}

class _MonthlyPrayerPageState extends State<MonthlyPrayerPage> {
  final _prayer = const PrayerService();
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  Future<List<_MonthDay>> _load() async {
    final settings = SessionController.instance.settings;
    final prayer = settings.prayer;
    if (prayer == null || !prayer.hasLocation) {
      throw StateError('Set your prayer location first.');
    }
    final timezone = settings.timezone ?? AppData.guessTimezone();
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final futures = <Future<_MonthDay>>[];
    for (var day = 1; day <= days; day++) {
      final date = DateTime(_month.year, _month.month, day);
      futures.add(_prayer
          .times(
            latitude: prayer.latitude,
            longitude: prayer.longitude,
            timezone: timezone,
            date: _formatDate(date),
            method: prayer.method,
            asr: prayer.asr,
            highLat: prayer.highLatitude,
            elevation: prayer.elevation,
            imsakOffset: prayer.imsakOffset,
          )
          .then((times) => _MonthDay(date: date, times: times))
          .catchError((Object _) => _MonthDay(date: date, times: null)));
    }
    return Future.wait(futures);
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void _shift(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(children: [
                CircleIconButton(
                    icon: CupertinoIcons.chevron_left,
                    onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                const Expanded(
                  child: Text('Monthly timetable',
                      style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 23,
                          fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(children: [
                IconButton(
                    tooltip: 'Previous month',
                    onPressed: () => _shift(-1),
                    icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.forest)),
                Expanded(
                  child: Text('${monthName(_month.month)} ${_month.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                ),
                IconButton(
                    tooltip: 'Next month',
                    onPressed: () => _shift(1),
                    icon: const Icon(CupertinoIcons.chevron_right, color: AppColors.forest)),
              ]),
            ),
            Expanded(
              child: AsyncView<List<_MonthDay>>(
                key: ValueKey('${_month.year}-${_month.month}'),
                load: _load,
                loadingLabel: 'Calculating the month',
                builder: (context, days, refresh) => ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.mist,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(children: [
                        Expanded(
                          flex: 3,
                          child: Text('DATE',
                              style: TextStyle(
                                  color: AppColors.forest,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .8)),
                        ),
                        Expanded(
                          child: Text('FAJR',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: AppColors.forest,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800)),
                        ),
                        Expanded(
                          child: Text('MAGHRIB',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: AppColors.forest,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 6),
                    ...days.map((day) {
                      final fajr = day.times?.moment('fajr')?.local ?? '—';
                      final maghrib = day.times?.moment('maghrib')?.local ?? '—';
                      final isToday = DateUtils.isSameDay(day.date, DateTime.now());
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        decoration: BoxDecoration(
                          color: isToday ? AppColors.mist : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: isToday ? AppColors.forest : AppColors.line),
                        ),
                        child: Row(children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              '${Formats.dayLabel(day.date).substring(0, 3)} ${day.date.day}',
                              style: TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 12,
                                  fontWeight:
                                      isToday ? FontWeight.w800 : FontWeight.w600),
                            ),
                          ),
                          Expanded(
                            child: Text(fajr,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: AppColors.ink, fontSize: 12)),
                          ),
                          Expanded(
                            child: Text(maghrib,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: AppColors.ink, fontSize: 12)),
                          ),
                        ]),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ]),
        ),
      );
}

class _MonthDay {
  const _MonthDay({required this.date, required this.times});

  final DateTime date;
  final PrayerTimes? times;
}

/* -------------------------------------------------------------------------- */
/*                              Countdown screen                              */
/* -------------------------------------------------------------------------- */

class PrayerCountdownPage extends StatefulWidget {
  const PrayerCountdownPage({super.key});

  @override
  State<PrayerCountdownPage> createState() => _PrayerCountdownPageState();
}

class _PrayerCountdownPageState extends State<PrayerCountdownPage> {
  final _prayer = const PrayerService();
  Timer? _ticker;
  PrayerTimes? _times;
  String? _error;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final times = await _prayer.todayResolved();
      if (!mounted) return;
      setState(() {
        _times = times;
        _error = null;
      });
      _tick();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error'.replaceFirst('Exception: ', ''));
    }
  }

  void _tick() {
    final next = _times?.next;
    if (next == null) return;
    final at = DateTime.tryParse(next.at)?.toLocal() ??
        DateTime.tryParse(next.local);
    if (at == null) return;
    final remaining = at.difference(DateTime.now());
    if (mounted) {
      setState(() => _remaining = remaining.isNegative ? Duration.zero : remaining);
    }
    if (remaining.isNegative) _load();
  }

  String _clock(Duration value) {
    final hours = value.inHours.toString().padLeft(2, '0');
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final next = _times?.next;
    final name = next?.name ?? 'Next prayer';
    return Scaffold(
      backgroundColor: AppColors.deepForest,
      body: SafeArea(
        child: Stack(children: [
          Positioned(
            right: -70,
            top: -30,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gold.withValues(alpha: .08),
              ),
            ),
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
            children: [
              Row(children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(CupertinoIcons.chevron_left, color: Colors.white),
                ),
                const Spacer(),
                const Text('PRAYER COUNTDOWN',
                    style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6)),
                const Spacer(),
                const SizedBox(width: 44),
              ]),
              const SizedBox(height: 30),
              Center(
                child: Container(
                  width: 252,
                  height: 300,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(130)),
                    border: Border.all(color: AppColors.gold.withValues(alpha: .4), width: 1.4),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.gold.withValues(alpha: .16),
                        Colors.white.withValues(alpha: .02),
                      ],
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(22, 60, 22, 24),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('NEXT PRAYER',
                        style: TextStyle(
                            color: AppColors.mint,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4)),
                    const SizedBox(height: 8),
                    Text(Formats.titleCase(name),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.8)),
                    if (next != null)
                      Text(next.local,
                          style: const TextStyle(color: AppColors.gold, fontSize: 14)),
                    const SizedBox(height: 18),
                    Text(_clock(_remaining),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 2)),
                    const SizedBox(height: 6),
                    const Text('remaining',
                        style: TextStyle(color: Colors.white54, fontSize: 11)),
                  ]),
                ),
              ),
              const SizedBox(height: 24),
              if (_error != null)
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFFFB4A8), fontSize: 12.5))
              else if (_times != null)
                ...PrayerTimes.order.map((key) {
                  final moment = _times!.moment(key);
                  final isNext = key == name.toLowerCase();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    decoration: BoxDecoration(
                      color: isNext
                          ? AppColors.gold.withValues(alpha: .18)
                          : Colors.white.withValues(alpha: .06),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: isNext
                              ? AppColors.gold.withValues(alpha: .5)
                              : Colors.white.withValues(alpha: .06)),
                    ),
                    child: Row(children: [
                      Text(Formats.titleCase(key),
                          style: TextStyle(
                              color: isNext ? AppColors.gold : Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text(moment?.local ?? '—',
                          style: TextStyle(
                              color: isNext ? AppColors.gold : Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ]),
                  );
                }),
              const SizedBox(height: 16),
              Center(
                child: Column(children: [
                  Text(hijriToday(),
                      style: const TextStyle(
                          color: AppColors.mint, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(gregorianLong(DateTime.now()),
                      style: const TextStyle(color: Colors.white38, fontSize: 11)),
                ]),
              ),
            ],
          ),
        ]),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                            Saved prayer locations                          */
/* -------------------------------------------------------------------------- */

class SavedLocationsPage extends StatefulWidget {
  const SavedLocationsPage({super.key});

  @override
  State<SavedLocationsPage> createState() => _SavedLocationsPageState();
}

class _SavedLocationsPageState extends State<SavedLocationsPage> {
  bool _busy = false;

  Future<void> _addCity() async {
    final city = await showModalBottomSheet<CityPreset>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const Text('Add a city',
              style: TextStyle(color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...AppData.cities.map((city) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(city.name,
                    style: const TextStyle(color: AppColors.ink, fontSize: 14)),
                subtitle: Text('${city.country} · ${city.timezone}',
                    style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                onTap: () => Navigator.pop(context, city),
              )),
        ],
      ),
    );
    if (city == null) return;
    LocalData.instance.saveLocation({
      'name': city.name,
      'country': city.country,
      'latitude': city.latitude,
      'longitude': city.longitude,
      'timezone': city.timezone,
    });
    setState(() {});
  }

  Future<void> _useDevice() async {
    setState(() => _busy = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) showSnack(context, 'Location permission is off.');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      LocalData.instance.saveLocation({
        'name': 'Current location',
        'country': '',
        'latitude': position.latitude,
        'longitude': position.longitude,
        'timezone': AppData.guessTimezone(),
      });
    } catch (_) {
      if (mounted) showSnack(context, 'Could not read your location.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _apply(Map<String, dynamic> location) async {
    final settings = SessionController.instance.settings;
    final prayer = settings.prayer;
    setState(() => _busy = true);
    try {
      await SessionController.instance.savePrayerSettings(
        latitude: (location['latitude'] as num).toDouble(),
        longitude: (location['longitude'] as num).toDouble(),
        timezone: '${location['timezone']}',
        method: prayer?.method ?? 'MWL',
        asr: prayer?.asr ?? 'standard',
        highLatitude: prayer?.highLatitude ?? 'middle_of_night',
        elevation: prayer?.elevation ?? 0,
        imsakOffset: prayer?.imsakOffset ?? 0,
        alertsEnabled: prayer?.alerts.enabled ?? true,
        alertsBeforeMinutes: prayer?.alerts.beforeMinutes ?? 30,
      );
      LocalData.instance.activeLocation = '${location['name']}';
      if (mounted) showSnack(context, '${location['name']} is now your prayer location.');
    } catch (error) {
      if (mounted) showSnack(context, 'Could not apply that location.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locations = LocalData.instance.savedLocations;
    final settings = SessionController.instance.settings;
    final prayer = settings.prayer;
    return AnimatedBuilder(
      animation: SessionController.instance,
      builder: (context, _) => Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
            children: [
              Row(children: [
                CircleIconButton(
                    icon: CupertinoIcons.chevron_left,
                    onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                const Expanded(
                  child: Text('Prayer locations',
                      style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5)),
                ),
                if (_busy)
                  const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              ]),
              const SizedBox(height: 8),
              const Text('Keep the places you pray in and switch between them.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13.5)),
              const SizedBox(height: 16),
              if (prayer != null && prayer.hasLocation)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.deepForest,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('CURRENT LOCATION',
                        style: TextStyle(
                            color: AppColors.gold,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2)),
                    const SizedBox(height: 6),
                    Text('${prayer.latitude.toStringAsFixed(3)}, ${prayer.longitude.toStringAsFixed(3)}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text('${settings.timezone ?? 'Timezone not set'} · ${prayer.method}',
                        style: const TextStyle(color: AppColors.mint, fontSize: 11.5)),
                  ]),
                ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _useDevice,
                    icon: const Icon(CupertinoIcons.location, size: 17),
                    label: const Text('Current location'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _addCity,
                    icon: const Icon(CupertinoIcons.add, size: 17),
                    label: const Text('Add city'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.forest,
                      side: const BorderSide(color: AppColors.line),
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              const ContentSectionHeader(title: 'Saved locations'),
              const SizedBox(height: 10),
              if (locations.isEmpty)
                const EmptyHint(
                    message: 'Add a city to switch your prayer times quickly.',
                    icon: CupertinoIcons.location)
              else
                ...locations.map((location) {
                  final active = LocalData.instance.activeLocation == '${location['name']}';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: active ? AppColors.forest : AppColors.line),
                    ),
                    child: ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      leading: Icon(CupertinoIcons.location_solid,
                          color: active ? AppColors.forest : AppColors.muted),
                      title: Text('${location['name']}',
                          style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${location['country'] ?? ''} ${location['timezone'] ?? ''}'.trim(),
                        style: const TextStyle(color: AppColors.muted, fontSize: 11),
                      ),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (active)
                          const Padding(
                            padding: EdgeInsets.only(right: 4),
                            child: Icon(CupertinoIcons.check_mark_circled_solid,
                                color: AppColors.forest, size: 18),
                          )
                        else
                          IconButton(
                            tooltip: 'Use this location',
                            onPressed: _busy ? null : () => _apply(location),
                            icon: const Icon(CupertinoIcons.arrow_right_circle,
                                color: AppColors.forest, size: 20),
                          ),
                        IconButton(
                          tooltip: 'Delete',
                          onPressed: () {
                            LocalData.instance
                                .deleteLocation('${location['name']}');
                            setState(() {});
                          },
                          icon: const Icon(CupertinoIcons.trash,
                              color: AppColors.muted, size: 17),
                        ),
                      ]),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                   Qibla                                    */
/* -------------------------------------------------------------------------- */

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  StreamSubscription<MagnetometerEvent>? _subscription;
  double? _heading;
  double _qibla = 0;
  bool _sensorError = false;

  @override
  void initState() {
    super.initState();
    final prayer = SessionController.instance.settings.prayer;
    if (prayer != null && prayer.hasLocation) {
      _qibla = _bearingToKaaba(prayer.latitude, prayer.longitude);
    }
    _subscription = magnetometerEventStream().listen(
      (event) {
        final heading = math.atan2(event.y, event.x) * 180 / math.pi;
        if (mounted) {
          setState(() => _heading = (heading + 360) % 360);
        }
      },
      onError: (Object _) {
        if (mounted) setState(() => _sensorError = true);
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  double _bearingToKaaba(double lat, double lon) {
    const kaabaLat = 21.4225;
    const kaabaLon = 39.8262;
    final phi1 = lat * math.pi / 180;
    final phi2 = kaabaLat * math.pi / 180;
    final deltaLon = (kaabaLon - lon) * math.pi / 180;
    final y = math.sin(deltaLon) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLon);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  @override
  Widget build(BuildContext context) {
    final prayer = SessionController.instance.settings.prayer;
    final rotation = ((_qibla - (_heading ?? 0)) * math.pi / 180);
    return Scaffold(
      backgroundColor: AppColors.deepForest,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
          children: [
            Row(children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(CupertinoIcons.chevron_left, color: Colors.white),
              ),
              const Spacer(),
              const Text('QIBLA',
                  style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6)),
              const Spacer(),
              const SizedBox(width: 44),
            ]),
            const SizedBox(height: 22),
            Center(
              child: Container(
                width: 270,
                height: 270,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: .04),
                  border: Border.all(color: AppColors.gold.withValues(alpha: .3)),
                ),
                child: Stack(alignment: Alignment.center, children: [
                  for (var i = 0; i < 8; i++)
                    Transform.rotate(
                      angle: i * math.pi / 4,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            width: 2,
                            height: i % 2 == 0 ? 12 : 7,
                            color: AppColors.gold.withValues(alpha: .55),
                          ),
                        ),
                      ),
                    ),
                  Transform.rotate(
                    angle: rotation,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(CupertinoIcons.location_north,
                          color: AppColors.gold, size: 84),
                      const SizedBox(height: 2),
                      const Text('KAABA',
                          style: TextStyle(
                              color: AppColors.gold,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4)),
                    ]),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(children: [
                        Text(
                          _heading == null ? '—' : '${_heading!.round()}°',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w300),
                        ),
                        const Text('device heading',
                            style: TextStyle(color: Colors.white38, fontSize: 10)),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text('Qibla bearing ${_qibla.round()}°',
                  style: const TextStyle(
                      color: AppColors.gold, fontSize: 13, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                prayer != null && prayer.hasLocation
                    ? '${prayer.latitude.toStringAsFixed(3)}, ${prayer.longitude.toStringAsFixed(3)}'
                    : 'Set your prayer location for an accurate direction.',
                style: const TextStyle(color: Colors.white54, fontSize: 11.5),
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .06),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('CALIBRATION',
                    style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2)),
                const SizedBox(height: 8),
                Text(
                  _sensorError
                      ? 'The magnetometer is unavailable on this device. Use the bearing above with a physical compass.'
                      : 'Hold the phone flat and move it in a figure-eight a few times. Keep away from magnets, metal and electronics for the most accurate reading.',
                  style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.5),
                ),
                if (_heading == null && !_sensorError) ...[
                  const SizedBox(height: 10),
                  const Text('Waiting for the magnetometer…',
                      style: TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                Prayer log                                  */
/* -------------------------------------------------------------------------- */

class PrayerLogPage extends StatefulWidget {
  const PrayerLogPage({super.key});

  @override
  State<PrayerLogPage> createState() => _PrayerLogPageState();
}

class _PrayerLogPageState extends State<PrayerLogPage> {
  DateTime _date = DateTime.now();

  static const _statuses = {
    'ontime': 'On time',
    'late': 'Late',
    'missed': 'Missed',
  };

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          final data = LocalData.instance;
          final statuses = data.prayerStatusFor(_date);
          final logged = statuses.values.where((value) => value == 'ontime' || value == 'late').length;
          return Scaffold(
            backgroundColor: AppColors.cream,
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                children: [
                  Row(children: [
                    CircleIconButton(
                        icon: CupertinoIcons.chevron_left,
                        onTap: () => Navigator.pop(context)),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Text('Prayer log',
                          style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Text('${hijriToday(_date)} · ${gregorianLong(_date)}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(children: [
                      _MiniStat(value: '$logged/5', label: 'prayed'),
                      _MiniStat(value: '${data.prayerStreak}', label: 'day streak'),
                      _MiniStat(value: '${data.prayersLoggedOn(_date)}', label: 'logged'),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    IconButton(
                      tooltip: 'Previous day',
                      onPressed: () => setState(
                          () => _date = _date.subtract(const Duration(days: 1))),
                      icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.forest),
                    ),
                    Expanded(
                      child: Text(
                        DateUtils.isSameDay(_date, DateTime.now())
                            ? 'Today'
                            : gregorianLong(_date),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppColors.ink, fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next day',
                      onPressed: DateUtils.isSameDay(_date, DateTime.now())
                          ? null
                          : () => setState(
                              () => _date = _date.add(const Duration(days: 1))),
                      icon: const Icon(CupertinoIcons.chevron_right, color: AppColors.forest),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  ...PrayerTimes.order.map((prayer) {
                    final status = statuses[prayer] ?? '';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text(Formats.titleCase(prayer),
                              style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800)),
                          const Spacer(),
                          if (status.isNotEmpty)
                            Text(_statuses[status] ?? status,
                                style: TextStyle(
                                    color: status == 'missed'
                                        ? AppColors.coral
                                        : AppColors.forest,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700)),
                        ]),
                        const SizedBox(height: 8),
                        Wrap(spacing: 7, runSpacing: 7, children: [
                          for (final entry in _statuses.entries)
                            ChoiceChip(
                              label: Text(entry.value),
                              selected: status == entry.key,
                              selectedColor: entry.key == 'missed'
                                  ? AppColors.coral.withValues(alpha: .18)
                                  : AppColors.mist,
                              backgroundColor: AppColors.surface,
                              side: const BorderSide(color: AppColors.line),
                              labelStyle: TextStyle(
                                  color: status == entry.key
                                      ? (entry.key == 'missed'
                                          ? AppColors.coral
                                          : AppColors.forest)
                                      : AppColors.muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700),
                              onSelected: (_) => data.setPrayerStatus(
                                _date,
                                prayer,
                                status == entry.key ? '' : entry.key,
                              ),
                            ),
                        ]),
                      ]),
                    );
                  }),
                  const SizedBox(height: 8),
                  const EmptyHint(
                    message:
                        'Your log stays on this device. Mark each prayer to build a consistent record.',
                    icon: CupertinoIcons.check_mark_circled,
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(value,
              style: const TextStyle(
                  color: AppColors.forest, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
        ]),
      );
}

/* -------------------------------------------------------------------------- */
/*                             Ramadan calendar                               */
/* -------------------------------------------------------------------------- */

class RamadanPage extends StatefulWidget {
  const RamadanPage({super.key});

  @override
  State<RamadanPage> createState() => _RamadanPageState();
}

class _RamadanPageState extends State<RamadanPage> {
  final _prayer = const PrayerService();

  Future<List<_FastDay>> _load() async {
    final settings = SessionController.instance.settings;
    final prayer = settings.prayer;
    if (prayer == null || !prayer.hasLocation) {
      throw StateError('Set your prayer location first.');
    }
    final timezone = settings.timezone ?? AppData.guessTimezone();
    final now = DateTime.now();
    var hijri = HijriCalendar.fromDate(now);
    var year = hijri.hYear;
    var start = HijriCalendar().hijriToGregorian(year, 9, 1);
    if (now.isAfter(HijriCalendar().hijriToGregorian(year, 9, 30))) {
      year += 1;
      start = HijriCalendar().hijriToGregorian(year, 9, 1);
    }
    final days = <Future<_FastDay>>[];
    for (var i = 0; i < 30; i++) {
      final date = DateTime(start.year, start.month, start.day + i);
      days.add(_prayer
          .ramadan(
            latitude: prayer.latitude,
            longitude: prayer.longitude,
            timezone: timezone,
            date: _formatDate(date),
          )
          .then((times) => _FastDay(date: date, day: i + 1, times: times))
          .catchError((Object _) => _FastDay(date: date, day: i + 1, times: null)));
    }
    return Future.wait(days);
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(children: [
                CircleIconButton(
                    icon: CupertinoIcons.chevron_left,
                    onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                const Expanded(
                  child: Text('Ramadan',
                      style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Suhoor and iftar for each day, with a fasting log kept on this device.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
                ),
              ),
            ),
            Expanded(
              child: AsyncView<List<_FastDay>>(
                load: _load,
                loadingLabel: 'Loading Ramadan timings',
                builder: (context, days, refresh) => ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
                  children: [
                    ...days.map((day) {
                      final fasted = LocalData.instance.fastingLog[LocalData.dayKey(day.date)];
                      final isToday = DateUtils.isSameDay(day.date, DateTime.now());
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
                        decoration: BoxDecoration(
                          color: isToday ? AppColors.mist : AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: isToday ? AppColors.forest : AppColors.line),
                        ),
                        child: Row(children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                                color: AppColors.forest, shape: BoxShape.circle),
                            child: Text('${day.day}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${Formats.dayLabel(day.date)} ${day.date.day}',
                                  style: const TextStyle(
                                      color: AppColors.ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 3),
                              Text(
                                'Suhoor ${day.times?.suhoor.local ?? '—'} · Iftar ${day.times?.iftar.local ?? '—'}',
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 10.5),
                              ),
                            ]),
                          ),
                          IconButton(
                            tooltip: 'Mark fasted',
                            onPressed: () =>
                                LocalData.instance.setFasting(day.date, !(fasted ?? false)),
                            icon: Icon(
                              fasted == true
                                  ? CupertinoIcons.check_mark_circled_solid
                                  : CupertinoIcons.circle,
                              color: fasted == true ? AppColors.forest : AppColors.muted,
                              size: 20,
                            ),
                          ),
                        ]),
                      );
                    }),
                    const SizedBox(height: 8),
                    Center(
                      child: Text('Fasting streak: ${LocalData.instance.fastingStreak} days',
                          style: const TextStyle(
                              color: AppColors.forest,
                              fontSize: 12,
                              fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
          ]),
        ),
      );
}

class _FastDay {
  const _FastDay({required this.date, required this.day, required this.times});

  final DateTime date;
  final int day;
  final RamadanTimes? times;
}
