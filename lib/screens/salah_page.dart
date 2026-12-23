import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The daily Salah accountability view opened from the Home prayer card.
class SalahPage extends StatelessWidget {
  const SalahPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cream,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink)),
          title: const Text('Salah', style: TextStyle(color: AppColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
          centerTitle: true,
          actions: [IconButton(onPressed: () {}, tooltip: 'Salah settings', icon: const Icon(CupertinoIcons.slider_horizontal_3, color: AppColors.ink))],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 7, 20, 30),
          children: [
            const Text('TODAY · SATURDAY, 19 SEPTEMBER', style: TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            const SizedBox(height: 7),
            const Text('Keep the prayer close.', style: TextStyle(color: AppColors.ink, fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -.7)),
            const SizedBox(height: 21),
            const _SalahSummary(),
            const SizedBox(height: 25),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Today\'s prayers', style: TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
              Text('3 of 5 complete', style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 11),
            const _PrayerRow(name: 'Fajr', time: '5:28 AM', status: 'Completed', completed: true),
            const _PrayerRow(name: 'Dhuhr', time: '1:18 PM', status: 'Completed', completed: true),
            const _PrayerRow(name: 'Asr', time: '4:32 PM', status: 'Next prayer', highlighted: true),
            const _PrayerRow(name: 'Maghrib', time: '6:41 PM', status: 'Upcoming'),
            const _PrayerRow(name: 'Isha', time: '7:52 PM', status: 'Upcoming'),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(color: const Color(0xFFFFF0DC), borderRadius: BorderRadius.circular(20)),
              child: const Row(children: [
                Icon(CupertinoIcons.sparkles, color: AppColors.coral, size: 21),
                SizedBox(width: 12),
                Expanded(child: Text('A gentle reminder is better than a perfect streak. Keep going.', style: TextStyle(color: AppColors.ink, fontSize: 13, height: 1.35, fontWeight: FontWeight.w600))),
              ]),
            ),
          ],
        ),
      );
}

class _SalahSummary extends StatelessWidget {
  const _SalahSummary();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
        child: Row(children: [
          SizedBox(
            width: 92,
            height: 92,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(width: 84, height: 84, child: CircularProgressIndicator(value: .6, strokeWidth: 8, backgroundColor: const Color(0xFFF1E9DF), color: AppColors.coral)),
              const Column(mainAxisSize: MainAxisSize.min, children: [Text('60%', style: TextStyle(color: AppColors.ink, fontSize: 21, fontWeight: FontWeight.w800)), Text('today', style: TextStyle(color: AppColors.muted, fontSize: 11))]),
            ]),
          ),
          const SizedBox(width: 18),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Your prayer rhythm', style: TextStyle(color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
            SizedBox(height: 7),
            Text('Three prayers marked today. The next one is Asr at 4:32 PM.', style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4)),
            SizedBox(height: 10),
            Text('7 day consistency', style: TextStyle(color: AppColors.coral, fontSize: 11, fontWeight: FontWeight.w800)),
          ])),
        ]),
      );
}

class _PrayerRow extends StatelessWidget {
  final String name;
  final String time;
  final String status;
  final bool completed;
  final bool highlighted;

  const _PrayerRow({required this.name, required this.time, required this.status, this.completed = false, this.highlighted = false});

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
          Icon(completed ? CupertinoIcons.check_mark_circled_solid : highlighted ? CupertinoIcons.clock : CupertinoIcons.circle, color: completed ? AppColors.forest : highlighted ? AppColors.coral : AppColors.muted, size: 22),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w800)), const SizedBox(height: 3), Text(status, style: TextStyle(color: highlighted ? AppColors.coral : AppColors.muted, fontSize: 11, fontWeight: FontWeight.w600))])),
          Text(time, style: const TextStyle(color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w700)),
        ]),
      );
}
