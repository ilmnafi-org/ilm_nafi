import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/session.dart';
import '../models/models.dart';
import '../services/prayer_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';
import 'prayer_settings_page.dart';

class _SalahData {
  const _SalahData({required this.times, this.ramadan});

  final PrayerTimes times;
  final RamadanTimes? ramadan;
}

/// Today's prayer times, the next prayer countdown and Ramadan suhoor/iftar.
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
    final times = await _prayer.todayResolved();
    _remaining = times.next?.inSeconds ?? 0;

    RamadanTimes? ramadan;
    final settings = SessionController.instance.settings;
    final prayer = settings.prayer;
    final timezone = settings.timezone;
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
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PrayerSettingsPage()),
    );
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
                  return RefreshIndicator(
                    color: AppColors.forest,
                    onRefresh: refresh,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 7, 20, 30),
                      children: [
                        Text(
                          'TODAY · ${Formats.dayLabel(DateTime.now()).toUpperCase()}',
                          style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 7),
                        const Text('Keep the prayer close.',
                            style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.7)),
                        const SizedBox(height: 20),
                        _NextPrayerCard(next: next, remaining: _remaining, timezone: times.timezone),
                        if (data.ramadan != null) ...[
                          const SizedBox(height: 16),
                          _RamadanCard(data: data.ramadan!),
                        ],
                        const SizedBox(height: 20),
                        const ContentSectionHeader(title: "Today's prayers"),
                        const SizedBox(height: 10),
                        ...PrayerTimes.order.map((name) {
                          final moment = times.moment(name);
                          final isNext = next?.name.toLowerCase() == name;
                          return _PrayerRow(
                            name: Formats.titleCase(name),
                            time: moment == null ? '—' : Formats.clock(moment.local),
                            highlighted: isNext,
                          );
                        }),
                        const SizedBox(height: 16),
                        _InfoRow(label: 'Method', value: times.method),
                        _InfoRow(
                          label: 'Asr',
                          value: times.asr == 'hanafi' ? 'Hanafi' : 'Standard',
                        ),
                        _InfoRow(label: 'Timezone', value: times.timezone),
                        const SizedBox(height: 18),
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
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.line)),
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
            const Text('Next prayer',
                style: TextStyle(color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
          ]),
          Text(timezone, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        ]),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(name, style: const TextStyle(color: AppColors.ink, fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('in ${Formats.countdown(Duration(seconds: remaining))}',
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ),
        ]),
        const SizedBox(height: 15),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: progress.toDouble(),
            minHeight: 5,
            backgroundColor: const Color(0xFFF1E9DF),
            color: AppColors.coral,
          ),
        ),
        const SizedBox(height: 8),
        Text('Adhan at $local', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ]),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({required this.name, required this.time, required this.highlighted});

  final String name;
  final String time;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        decoration: BoxDecoration(
          color: highlighted ? const Color(0xFFFFF0DC) : AppColors.surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: highlighted ? const Color(0xFFF0D3A8) : AppColors.line),
        ),
        child: Row(children: [
          Icon(
            highlighted ? CupertinoIcons.clock : CupertinoIcons.circle,
            color: highlighted ? AppColors.coral : AppColors.muted,
            size: 20,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(name,
                style: const TextStyle(color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
          ),
          if (highlighted)
            const Padding(
              padding: EdgeInsets.only(right: 10),
              child: Text('NEXT',
                  style: TextStyle(
                      color: AppColors.coral,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1)),
            ),
          Text(time, style: const TextStyle(color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w700)),
        ]),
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
        Text(value, style: const TextStyle(color: AppColors.deepForest, fontSize: 17, fontWeight: FontWeight.w800)),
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
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          Text(value,
              style: const TextStyle(color: AppColors.ink, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}
