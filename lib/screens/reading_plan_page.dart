import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/local_data.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/content_widgets.dart';
import '../widgets/async_view.dart';
import 'quran_reader_page.dart';

/// Daily Qur'an target, streak and a 14-day activity strip.
class ReadingPlanPage extends StatefulWidget {
  const ReadingPlanPage({super.key});

  @override
  State<ReadingPlanPage> createState() => _ReadingPlanPageState();
}

class _ReadingPlanPageState extends State<ReadingPlanPage> {
  final _goal = TextEditingController();

  @override
  void initState() {
    super.initState();
    _goal.text = '${LocalData.instance.dailyVerseGoal}';
  }

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  void _saveGoal() {
    final value = int.tryParse(_goal.text.trim());
    if (value == null || value < 1) {
      showSnack(context, 'Enter a daily target of at least 1 verse.');
      return;
    }
    LocalData.instance.dailyVerseGoal = value;
    setState(() {});
    showSnack(context, 'Daily target set to $value verses.');
  }

  void _logManually() {
    LocalData.instance.recordReading(LocalData.instance.dailyVerseGoal);
    setState(() {});
    showSnack(context, 'Today\'s target recorded.');
  }

  Future<void> _openResume() async {
    final resume = LocalData.instance.resumeSurah;
    final number = int.tryParse('${resume?['number'] ?? ''}');
    if (number == null) return;
    try {
      final surah = await const QuranService().surah(number);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => QuranReaderPage(surah: surah)),
      );
    } catch (_) {
      if (mounted) showSnack(context, 'Could not open the surah right now.');
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          final data = LocalData.instance;
          final goal = data.dailyVerseGoal;
          final today = data.todayVerses;
          final progress = (today / goal).clamp(0.0, 1.0).toDouble();
          final days = <DateTime>[
            for (var i = 13; i >= 0; i--)
              DateTime.now().subtract(Duration(days: i)),
          ];
          final resume = data.resumeSurah;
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
                      child: Text('Reading plan',
                          style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  const Text('A small daily portion, kept consistently, finishes the Qur\'an.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4)),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF175B51), AppColors.deepForest],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const Expanded(
                          child: Text('TODAY',
                              style: TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.3)),
                        ),
                        Text('${(progress * 100).round()}%',
                            style: const TextStyle(
                                color: AppColors.gold,
                                fontSize: 12,
                                fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(height: 8),
                      Text('$today of $goal verses',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          color: AppColors.gold,
                          backgroundColor: Colors.white.withValues(alpha: .16),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        _Stat(value: '${data.readingStreak}', label: 'day streak'),
                        _Stat(value: '${data.totalDaysRead}', label: 'days read'),
                        _Stat(value: '${data.totalVerses}', label: 'verses'),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Daily target',
                          style: TextStyle(
                              color: AppColors.ink, fontSize: 14, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                          child: TextField(
                            controller: _goal,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Verses per day',
                              prefixIcon: Icon(CupertinoIcons.number),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: _saveGoal,
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(84, 54)),
                          child: const Text('Save'),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final preset in const [5, 10, 20, 50, 100])
                          ActionChip(
                            label: Text('$preset'),
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.line),
                            onPressed: () {
                              _goal.text = '$preset';
                              _saveGoal();
                            },
                          ),
                      ]),
                      const SizedBox(height: 12),
                      Text(
                        'At $goal verses a day, reading the 6,236 verses of the Qur\'an takes about '
                        '${(6236 / goal).ceil()} days.',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 11.5, height: 1.45),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  const ContentSectionHeader(title: 'Last 14 days'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final day in days) _DayDot(day: day, goal: goal),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (resume != null)
                    _ResumeCard(
                      surahName: '${resume['name'] ?? 'Surah'}',
                      onTap: _openResume,
                    ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _logManually,
                    icon: const Icon(CupertinoIcons.check_mark_circled, size: 18),
                    label: Text('Log $goal verses for today'),
                  ),
                  const SizedBox(height: 10),
                  const EmptyHint(
                    message:
                        'Verses are recorded automatically as you tap through the Qur\'an reader.',
                    icon: CupertinoIcons.info_circle,
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value,
              style: const TextStyle(
                  color: AppColors.gold, fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
        ]),
      );
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.day, required this.goal});

  final DateTime day;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final key = LocalData.dayKey(day);
    final raw = LocalData.instance.readingDays[key];
    final verses = raw is num ? raw.toInt() : 0;
    final full = verses >= goal;
    final partial = verses > 0 && !full;
    return Column(children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: full
              ? AppColors.forest
              : partial
                  ? AppColors.gold
                  : AppColors.mist,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        '${day.day}',
        style: const TextStyle(color: AppColors.muted, fontSize: 8.5),
      ),
    ]);
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.surahName, required this.onTap});

  final String surahName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const Icon(CupertinoIcons.book, color: AppColors.forest),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Resume $surahName',
                    style: const TextStyle(
                        color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w800)),
              ),
              const Icon(CupertinoIcons.chevron_right, color: AppColors.forest, size: 16),
            ]),
          ),
        ),
      );
}
