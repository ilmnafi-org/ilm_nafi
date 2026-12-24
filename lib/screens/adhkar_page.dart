import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/adhkar_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';

class AdhkarPage extends StatelessWidget {
  const AdhkarPage({super.key});

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<List<AdhkarCategory>>(
          load: () => const AdhkarService().categories(),
          loadingLabel: 'Loading adhkar',
          isEmpty: (data) => data.isEmpty,
          builder: (context, categories, refresh) => RefreshIndicator(
            color: AppColors.forest,
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Row(children: [
                  CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Text('Adhkar',
                        style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5)),
                  ),
                ]),
                const SizedBox(height: 10),
                const Text('Daily remembrance, counted as you go.',
                    style: TextStyle(color: AppColors.muted, fontSize: 14, height: 1.4)),
                const SizedBox(height: 18),
                const AdhkarTodayCard(),
                const SizedBox(height: 22),
                const ContentSectionHeader(title: 'Categories'),
                const SizedBox(height: 8),
                ...categories.map((category) => ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AdhkarCategoryPage(category: category),
                        ),
                      ),
                      leading: Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: AppColors.mist, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(CupertinoIcons.sun_max, color: AppColors.forest, size: 18),
                      ),
                      title: Text(Formats.titleCase(category.name),
                          style: const TextStyle(
                              color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Text(category.arabicName,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      trailing: const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 16),
                    )),
              ],
            ),
          ),
        ),
      );
}

class AdhkarTodayCard extends StatelessWidget {
  const AdhkarTodayCard({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<AdhkarToday>(
        future: const AdhkarService().today(),
        builder: (context, snapshot) {
          final today = snapshot.data;
          if (snapshot.connectionState == ConnectionState.waiting && today == null) {
            return const SizedBox(
              height: 96,
              child: Center(child: CircularProgressIndicator(color: AppColors.forest)),
            );
          }
          if (today == null) {
            return const EmptyHint(
              message: 'Sign in to track your daily adhkar completion.',
              icon: CupertinoIcons.check_mark_circled,
            );
          }
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Text("TODAY'S ADHKAR",
                    style: TextStyle(
                        color: AppColors.forest,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1)),
                const Spacer(),
                Text('${today.overallPercent}%',
                    style: const TextStyle(
                        color: AppColors.forest, fontSize: 13, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (today.overallPercent / 100).clamp(0, 1).toDouble(),
                  minHeight: 7,
                  color: AppColors.forest,
                  backgroundColor: AppColors.mist,
                ),
              ),
              const SizedBox(height: 14),
              Row(children: [
                _Chase(label: 'Morning', done: today.morningCompleted),
                _Chase(label: 'Evening', done: today.eveningCompleted),
                _Chase(label: 'Post-salah', done: today.postSalahCompleted),
              ]),
            ]),
          );
        },
      );
}

class _Chase extends StatelessWidget {
  const _Chase({required this.label, required this.done});
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Row(children: [
          Icon(done ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.circle,
              color: done ? AppColors.forest : AppColors.line, size: 16),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label,
                style: TextStyle(
                    color: done ? AppColors.ink : AppColors.muted,
                    fontSize: 11.5,
                    fontWeight: done ? FontWeight.w700 : FontWeight.w500)),
          ),
        ]),
      );
}

class AdhkarCategoryPage extends StatefulWidget {
  const AdhkarCategoryPage({super.key, required this.category});

  final AdhkarCategory category;

  @override
  State<AdhkarCategoryPage> createState() => _AdhkarCategoryPageState();
}

class _AdhkarCategoryPageState extends State<AdhkarCategoryPage> {
  final _adhkar = const AdhkarService();
  final Map<int, int> _counts = {};
  final Set<int> _busy = {};

  Future<void> _mark(Dhikr dhikr) async {
    if (_busy.contains(dhikr.id)) return;
    setState(() => _busy.add(dhikr.id));
    try {
      final result = await _adhkar.complete(dhikr.id);
      if (!mounted) return;
      setState(() {
        _counts[dhikr.id] = asInt(result['completed_count'], (_counts[dhikr.id] ?? 0) + 1);
        _busy.remove(dhikr.id);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy.remove(dhikr.id));
      showErrorSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<List<Dhikr>>(
          load: () => _adhkar.adhkarForCategory(widget.category.id),
          loadingLabel: 'Loading adhkar',
          isEmpty: (data) => data.isEmpty,
          builder: (context, items, refresh) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
            children: [
              Row(children: [
                CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(Formats.titleCase(widget.category.name),
                      style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.4)),
                ),
              ]),
              if (widget.category.arabicName.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(widget.category.arabicName,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(color: AppColors.forest, fontSize: 13)),
              ],
              const SizedBox(height: 18),
              ...items.map((dhikr) {
                final count = _counts[dhikr.id] ?? 0;
                return _DhikrCard(
                  dhikr: dhikr,
                  count: count,
                  busy: _busy.contains(dhikr.id),
                  onMark: () => _mark(dhikr),
                );
              }),
            ],
          ),
        ),
      );
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({
    required this.dhikr,
    required this.count,
    required this.busy,
    required this.onMark,
  });

  final Dhikr dhikr;
  final int count;
  final bool busy;
  final VoidCallback onMark;

  @override
  Widget build(BuildContext context) {
    final complete = count >= dhikr.repeatCount;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: complete ? const Color(0xFFEFF4EC) : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: complete ? AppColors.mint : AppColors.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
          dhikr.arabicText,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
          style: const TextStyle(
              color: AppColors.deepForest, fontSize: 23, height: 1.9, fontWeight: FontWeight.w600),
        ),
        if (dhikr.transliteration != null && dhikr.transliteration!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(dhikr.transliteration!,
              style: const TextStyle(
                  color: AppColors.muted, fontSize: 12.5, fontStyle: FontStyle.italic, height: 1.45)),
        ],
        const SizedBox(height: 10),
        Text(dhikr.translation,
            style: const TextStyle(color: AppColors.ink, fontSize: 13.5, height: 1.5)),
        const SizedBox(height: 14),
        Row(children: [
          Text('$count / ${dhikr.repeatCount}',
              style: const TextStyle(
                  color: AppColors.forest, fontSize: 12.5, fontWeight: FontWeight.w800)),
          const Spacer(),
          FilledButton(
            onPressed: busy ? null : onMark,
            style: FilledButton.styleFrom(
              backgroundColor: complete ? AppColors.mist : AppColors.forest,
              foregroundColor: complete ? AppColors.forest : Colors.white,
              minimumSize: const Size(110, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: busy
                ? const SizedBox(
                    width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(complete ? 'Recited' : 'Mark recited',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
          ),
        ]),
      ]),
    );
  }
}
