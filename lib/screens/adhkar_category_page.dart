import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/adhkar_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';

/// The remembrances inside one adhkar category, with repeat counters that are
/// recorded through the API.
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

  bool _isDone(Dhikr dhikr) => (_counts[dhikr.id] ?? 0) >= dhikr.repeatCount;

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<List<Dhikr>>(
          load: () => _adhkar.adhkarForCategory(widget.category.id),
          loadingLabel: 'Loading adhkar',
          isEmpty: (data) => data.isEmpty,
          builder: (context, items, refresh) {
            final completed = items.where(_isDone).length;
            return RefreshIndicator(
              color: AppColors.forest,
              onRefresh: refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                children: [
                  Row(children: [
                    CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(Formats.titleCase(widget.category.name),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                              letterSpacing: -.4)),
                    ),
                  ]),
                  if (widget.category.arabicName.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(widget.category.arabicName,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                            fontFamily: 'Amiri', color: AppColors.forest, fontSize: 18, height: 1.5)),
                  ],
                  if (widget.category.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(widget.category.description,
                        style: const TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.45)),
                  ],
                  const SizedBox(height: 14),
                  _ProgressStrip(completed: completed, total: items.length),
                  const SizedBox(height: 14),
                  ...items.map((dhikr) => _DhikrCard(
                        dhikr: dhikr,
                        count: _counts[dhikr.id] ?? 0,
                        busy: _busy.contains(dhikr.id),
                        onMark: () => _mark(dhikr),
                      )),
                ],
              ),
            );
          },
        ),
      );
}

class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final value = total == 0 ? 0.0 : completed / total;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(CupertinoIcons.check_mark_circled, color: AppColors.forest, size: 15),
          const SizedBox(width: 7),
          Text('$completed of $total complete',
              style: const TextStyle(
                  color: AppColors.ink, fontSize: 12, fontWeight: FontWeight.w700)),
          const Spacer(),
          Text('${(value * 100).round()}%',
              style: const TextStyle(
                  color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: value.clamp(0, 1).toDouble(),
            minHeight: 5,
            color: AppColors.forest,
            backgroundColor: AppColors.mist,
          ),
        ),
      ]),
    );
  }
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
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 15),
      decoration: BoxDecoration(
        color: complete ? const Color(0xFFEFF4EC) : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: complete ? AppColors.mint : AppColors.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (dhikr.title != null && dhikr.title!.trim().isNotEmpty)
            Expanded(
              child: Text(dhikr.title!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.forest, fontSize: 11.5, fontWeight: FontWeight.w800)),
            )
          else
            const Spacer(),
          if (dhikr.repeatCount > 1)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.mist,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('Repeat ${dhikr.repeatCount}×',
                  style: const TextStyle(
                      color: AppColors.forest, fontSize: 9.5, fontWeight: FontWeight.w800)),
            ),
        ]),
        const SizedBox(height: 10),
        Text(
          dhikr.arabicText,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
          style: const TextStyle(
              color: AppColors.deepForest,
              fontFamily: 'Amiri',
              fontSize: 24,
              height: 1.85,
              fontWeight: FontWeight.w600),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: complete ? AppColors.forest : AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: complete ? AppColors.forest : AppColors.line),
            ),
            child: Text('$count / ${dhikr.repeatCount}',
                style: TextStyle(
                    color: complete ? Colors.white : AppColors.forest,
                    fontSize: 12,
                    fontWeight: FontWeight.w800)),
          ),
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
