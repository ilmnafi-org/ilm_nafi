import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../models/models.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';

/// Quran khatm (completion) plan: create, track and update.
class KhatmPage extends StatefulWidget {
  const KhatmPage({super.key});

  @override
  State<KhatmPage> createState() => _KhatmPageState();
}

/// Wrapper so the "no plan yet" (null) result is rendered by the builder
/// rather than falling into [AsyncView]'s empty state.
class _KhatmData {
  const _KhatmData(this.plan);

  final KhatmPlan? plan;
}

class _KhatmPageState extends State<KhatmPage> {
  final _quran = const QuranService();
  late Future<_KhatmData> _future = _load();
  int _targetDays = 30;
  bool _busy = false;

  Future<_KhatmData> _load() async => _KhatmData(await _quran.khatm());

  void _reload() => setState(() {
        _future = _load();
      });

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      await _quran.setKhatm(targetDays: _targetDays);
      if (!mounted) return;
      _reload();
      showSnack(context, 'Khatm plan created.');
    } on ApiException catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateProgress(KhatmPlan plan) async {
    final controller = TextEditingController(text: '${plan.completedPages}');
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pages read so far'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Completed pages'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, int.tryParse(controller.text.trim())),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value == null || value < 0) return;
    setState(() => _busy = true);
    try {
      await _quran.updateKhatmProgress(value.clamp(0, plan.totalPages));
      if (!mounted) return;
      _reload();
      showSnack(context, 'Progress updated.');
    } on ApiException catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete khatm plan?'),
        content: const Text('Your completion progress for this plan will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _quran.deleteKhatm();
      if (!mounted) return;
      _reload();
    } on ApiException catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<_KhatmData>(
          key: ValueKey(_future),
          load: () => _future,
          loadingLabel: 'Loading your khatm plan',
          builder: (context, data, refresh) {
            final plan = data.plan;
            return ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
            children: [
              Row(children: [
                CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                const Expanded(
                  child: Text('Qur\'an khatm',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5)),
                ),
              ]),
              const SizedBox(height: 8),
              const Text('A steady plan to complete all 604 pages.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13.5)),
              const SizedBox(height: 20),
              if (plan == null)
                _CreatePlan(
                  targetDays: _targetDays,
                  busy: _busy,
                  onChanged: (value) => setState(() => _targetDays = value),
                  onCreate: _create,
                )
              else ...[
                _PlanCard(plan: plan),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF4EC),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text("TODAY'S PORTION",
                        style: TextStyle(
                            color: AppColors.forest,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1)),
                    const SizedBox(height: 10),
                    Text(
                      plan.todayPortion == null || plan.todayPortion!.pages == 0
                          ? 'You are finished — may Allah accept it.'
                          : 'Pages ${plan.todayPortion!.fromPage} – ${plan.todayPortion!.toPage} '
                              '(${plan.todayPortion!.pages} pages)',
                      style: const TextStyle(
                          color: AppColors.deepForest, fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text('Day ${plan.dayIndex} of ${plan.targetDays} days · ${plan.pagesPerDay.toStringAsFixed(1)} pages/day',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ]),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : () => _updateProgress(plan),
                  child: const Text('Update pages read'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _busy ? null : _delete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.coral,
                    side: const BorderSide(color: AppColors.line),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Delete plan'),
                ),
              ],
            ],
          );
          },
        ),
      );
}

class _CreatePlan extends StatelessWidget {
  const _CreatePlan({
    required this.targetDays,
    required this.busy,
    required this.onChanged,
    required this.onCreate,
  });

  final int targetDays;
  final bool busy;
  final ValueChanged<int> onChanged;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Choose how long you need',
              style: TextStyle(color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text(
            'Ilm Nafi will split the 604 pages across your target and show today\'s portion.',
            style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            children: [30, 60, 90].map((days) {
              return ChoiceChip(
                label: Text('$days days'),
                selected: targetDays == days,
                onSelected: (_) => onChanged(days),
                selectedColor: AppColors.mist,
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.line),
                labelStyle: TextStyle(
                  color: targetDays == days ? AppColors.forest : AppColors.muted,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: busy ? null : onCreate,
            child: busy
                ? const SizedBox(
                    width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text('Start a $targetDays-day plan'),
          ),
        ]),
      );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});
  final KhatmPlan plan;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.deepForest,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('YOUR KHATM',
                style: TextStyle(
                    color: AppColors.gold, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
            const Spacer(),
            Text(plan.status.toUpperCase(),
                style: const TextStyle(
                    color: AppColors.mint, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
          ]),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('${plan.percent.toStringAsFixed(1)}%',
                    maxLines: 1,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${plan.completedPages} of ${plan.totalPages} pages',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (plan.percent / 100).clamp(0, 1).toDouble(),
              minHeight: 7,
              color: AppColors.gold,
              backgroundColor: Colors.white24,
            ),
          ),
          const SizedBox(height: 12),
          Text('${plan.remainingPages} pages remaining',
              style: const TextStyle(color: AppColors.mint, fontSize: 12)),
        ]),
      );
}
