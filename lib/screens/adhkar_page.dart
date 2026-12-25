import 'dart:math' as math;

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
                const SizedBox(height: 24),
                const ContentSectionHeader(title: 'Topics'),
                const SizedBox(height: 4),
                const Text('Tap a topic to read and count its remembrance.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4)),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 560 ? 3 : 2;
                    const spacing = 12.0;
                    final cardWidth =
                        (constraints.maxWidth - spacing * (columns - 1)) / columns;
                    // The artwork keeps a fixed proportion of the card width and
                    // the caption block gets a guaranteed height, so nothing
                    // overflows on narrow phones.
                    final artworkHeight = (cardWidth * .62).clamp(78.0, 128.0);
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: categories.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: spacing,
                        mainAxisSpacing: spacing,
                        mainAxisExtent: artworkHeight + 86,
                      ),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return _AdhkarTopicCard(
                          category: category,
                          index: index,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AdhkarCategoryPage(category: category),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
}

/// The artwork style used by one adhkar topic card. Everything is drawn in
/// code so the cards stay sharp at any size and ship without image assets.
enum _TopicMotif { dawn, night, arch, lattice }

class _TopicVisual {
  const _TopicVisual(this.icon, this.color, this.motif);

  final IconData icon;
  final Color color;
  final _TopicMotif motif;
}

/// Accent colors rotate over the grid so neighbouring topics never look the
/// same, even when the API returns categories we have no specific art for.
const _topicAccents = <Color>[
  Color(0xFFC08A2E), // gold
  Color(0xFF155C52), // forest
  Color(0xFFC2603F), // terracotta
  Color(0xFF3A6B8F), // indigo blue
  Color(0xFF7A5A2E), // bronze
  Color(0xFF5E6E45), // olive
  Color(0xFF6B4E86), // plum
  Color(0xFF2F6F6A), // teal
];

const _topicMotifs = <_TopicMotif>[
  _TopicMotif.dawn,
  _TopicMotif.arch,
  _TopicMotif.lattice,
  _TopicMotif.night,
];

const _fallbackIcons = <IconData>[
  CupertinoIcons.sun_max,
  CupertinoIcons.moon_stars,
  CupertinoIcons.sparkles,
  CupertinoIcons.book,
  CupertinoIcons.drop,
  CupertinoIcons.hand_raised,
];

/// Picks an illustration and palette for a topic from its name, falling back to
/// a rotating set so new API categories still get distinct artwork.
_TopicVisual _visualFor(String name, int index) {
  final key = name.toLowerCase();
  final accent = _topicAccents[index % _topicAccents.length];
  _TopicVisual make(IconData icon, _TopicMotif motif) => _TopicVisual(icon, accent, motif);

  // Morning/evening first: their names often contain other keywords too.
  if (key.contains('morning') || key.contains('fajr') || key.contains('dawn')) {
    return make(CupertinoIcons.sunrise_fill, _TopicMotif.dawn);
  }
  if (key.contains('evening') || key.contains('night')) {
    return make(CupertinoIcons.moon_stars_fill, _TopicMotif.night);
  }
  if (key.contains('wake')) return make(CupertinoIcons.alarm_fill, _TopicMotif.dawn);
  if (key.contains('sleep') || key.contains('bed')) {
    return make(CupertinoIcons.moon_zzz_fill, _TopicMotif.night);
  }
  if (key.contains('undress')) {
    return make(CupertinoIcons.tag, _topicMotifs[index % _topicMotifs.length]);
  }
  if (key.contains('dress') || key.contains('cloth') || key.contains('garment') || key.contains('wear')) {
    return make(CupertinoIcons.tag, _topicMotifs[(index + 1) % _topicMotifs.length]);
  }
  if (key.contains('restroom') || key.contains('bathroom') || key.contains('toilet')) {
    return make(CupertinoIcons.drop_fill, _topicMotifs[(index + 2) % _topicMotifs.length]);
  }
  if (key.contains('wudu') || key.contains('ablution')) {
    return make(CupertinoIcons.drop_fill, _TopicMotif.dawn);
  }
  if (key.contains('adhan') || key.contains('call to prayer')) {
    return make(CupertinoIcons.bell_fill, _TopicMotif.arch);
  }
  if (key.contains('prayer') || key.contains('salah') || key.contains('pray') || key.contains('mosque')) {
    return make(CupertinoIcons.hand_raised_fill, _TopicMotif.arch);
  }
  if (key.contains('travel') || key.contains('journey') || key.contains('ride') || key.contains('vehicle')) {
    return make(CupertinoIcons.airplane, _TopicMotif.lattice);
  }
  if (key.contains('enter') || key.contains('leave') || key.contains('exit') || key.contains('home')) {
    return make(CupertinoIcons.house_fill, _topicMotifs[(index + 1) % _topicMotifs.length]);
  }
  if (key.contains('food') || key.contains('eat') || key.contains('drink') || key.contains('meal')) {
    return make(CupertinoIcons.drop_fill, _topicMotifs[(index + 3) % _topicMotifs.length]);
  }
  if (key.contains('rain') || key.contains('wind') || key.contains('thunder') || key.contains('cloud')) {
    return make(CupertinoIcons.cloud_rain_fill, _TopicMotif.dawn);
  }
  if (key.contains('sick') || key.contains('illness') || key.contains('pain') || key.contains('heal')) {
    return make(CupertinoIcons.bandage_fill, _TopicMotif.arch);
  }
  if (key.contains('fear') || key.contains('enemy') || key.contains('evil') || key.contains('protect') ||
      key.contains('refuge') || key.contains('harm') || key.contains('magic') || key.contains('shaytan')) {
    return make(CupertinoIcons.checkmark_shield_fill, _TopicMotif.lattice);
  }
  if (key.contains('anger') || key.contains('rage')) return make(CupertinoIcons.flame_fill, _TopicMotif.dawn);
  if (key.contains('sad') || key.contains('distress') || key.contains('anxiety') || key.contains('worry') ||
      key.contains('grief') || key.contains('hardship')) {
    return make(CupertinoIcons.heart_fill, _TopicMotif.night);
  }
  if (key.contains('debt') || key.contains('wealth') || key.contains('money') || key.contains('provision')) {
    return make(CupertinoIcons.money_dollar_circle_fill, _TopicMotif.lattice);
  }
  if (key.contains('marriage') || key.contains('spouse') || key.contains('wife') || key.contains('husband') ||
      key.contains('child') || key.contains('family') || key.contains('parent')) {
    return make(CupertinoIcons.person_2_fill, _TopicMotif.arch);
  }
  if (key.contains('qur') || key.contains('book') || key.contains('knowledge') || key.contains('study')) {
    return make(CupertinoIcons.book_fill, _topicMotifs[(index + 2) % _topicMotifs.length]);
  }
  if (key.contains('forgive') || key.contains('sin') || key.contains('repent') || key.contains('mercy')) {
    return make(CupertinoIcons.sparkles, _TopicMotif.lattice);
  }
  if (key.contains('sneeze') || key.contains('gratitude') || key.contains('praise') || key.contains('thank')) {
    return make(CupertinoIcons.hand_thumbsup_fill, _TopicMotif.dawn);
  }
  return make(
    _fallbackIcons[index % _fallbackIcons.length],
    _topicMotifs[index % _topicMotifs.length],
  );
}

/// An illustrated topic card: painted artwork, topic title and its Arabic name.
class _AdhkarTopicCard extends StatelessWidget {
  const _AdhkarTopicCard({
    required this.category,
    required this.index,
    required this.onTap,
  });

  final AdhkarCategory category;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = _visualFor(category.name, index);
    final title = Formats.titleCase(category.name);
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _TopicArtwork(
                  visual: visual,
                  number: index + 1,
                  semanticLabel: title,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            category.arabicName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                              fontFamily: 'Amiri',
                              color: AppColors.muted,
                              fontSize: 13.5,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(CupertinoIcons.chevron_right,
                            color: visual.color, size: 13),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gradient panel with a hand-drawn Islamic motif, a floating icon and the
/// topic's position in the list.
class _TopicArtwork extends StatelessWidget {
  const _TopicArtwork({
    required this.visual,
    required this.number,
    required this.semanticLabel,
  });

  final _TopicVisual visual;
  final int number;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final color = visual.color;
    final deep = Color.lerp(color, const Color(0xFF0A2622), .52)!;
    return Semantics(
      label: '$semanticLabel illustration',
      image: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color, deep],
              ),
            ),
          ),
          CustomPaint(painter: _TopicArtPainter(motif: visual.motif)),
          Positioned(
            right: 9,
            top: 7,
            child: Text(
              number.toString().padLeft(2, '0'),
              style: TextStyle(
                color: Colors.white.withValues(alpha: .55),
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: .8,
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: .18),
                  border: Border.all(color: Colors.white.withValues(alpha: .28)),
                ),
                child: Icon(visual.icon, color: Colors.white, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints a mihrab arch, a crescent, a sunrise or a star lattice, depending on
/// the topic, in soft white line work over the gradient.
class _TopicArtPainter extends CustomPainter {
  const _TopicArtPainter({required this.motif});

  final _TopicMotif motif;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = Colors.white.withValues(alpha: .30);
    final wash = Paint()..color = Colors.white.withValues(alpha: .10);

    // A soft glow in the top-right corner lifts the artwork.
    final glow = Offset(w * .82, h * .16);
    canvas.drawCircle(
      glow,
      w * .55,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: .20), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: glow, radius: w * .55)),
    );

    switch (motif) {
      case _TopicMotif.arch:
        final rect = Rect.fromLTWH(w * .30, h * .26, w * .46, h * .78);
        final arch = Path()
          ..moveTo(rect.left, rect.bottom)
          ..lineTo(rect.left, rect.top + rect.width * .45)
          ..quadraticBezierTo(
            rect.center.dx,
            rect.top - rect.width * .22,
            rect.right,
            rect.top + rect.width * .45,
          )
          ..lineTo(rect.right, rect.bottom);
        canvas.drawPath(arch, wash);
        canvas.drawPath(arch, ink);
        final lampCenter = Offset(rect.center.dx, rect.top + rect.width * .78);
        canvas.drawLine(
          Offset(rect.center.dx, rect.top + rect.width * .45),
          lampCenter.translate(0, -rect.width * .10),
          ink,
        );
        final lampRadius = rect.width * .10;
        canvas.drawCircle(lampCenter, lampRadius, wash);
        canvas.drawCircle(lampCenter, lampRadius, ink);
        _star(canvas, Offset(rect.left - w * .10, h * .34), w * .055, ink);
        _star(canvas, Offset(rect.right + w * .08, h * .62), w * .04, ink);
      case _TopicMotif.night:
        final center = Offset(w * .64, h * .38);
        final radius = w * .15;
        final crescent = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
          Path()
            ..addOval(Rect.fromCircle(
              center: center.translate(radius * .55, -radius * .28),
              radius: radius * .92,
            )),
        );
        canvas.drawPath(crescent, wash);
        canvas.drawPath(crescent, ink);
        _star(canvas, Offset(w * .28, h * .28), w * .045, ink);
        _star(canvas, Offset(w * .44, h * .64), w * .03, ink);
        _star(canvas, Offset(w * .86, h * .66), w * .05, ink);
      case _TopicMotif.dawn:
        final base = Offset(w * .62, h * 1.02);
        final radius = w * .30;
        for (var i = 0; i < 5; i++) {
          final r = radius + i * w * .085;
          final rect = Rect.fromCircle(center: base, radius: r);
          canvas.drawArc(rect, math.pi, math.pi, false, ink);
        }
        canvas.drawCircle(base.translate(0, -radius * .32), w * .055, wash);
        _star(canvas, Offset(w * .22, h * .26), w * .04, ink);
        _star(canvas, Offset(w * .84, h * .22), w * .028, ink);
      case _TopicMotif.lattice:
        final step = w * .22;
        for (var y = h * .12; y < h; y += step) {
          final shift = ((y / step).round().isEven) ? step / 2 : 0.0;
          for (var x = w * .34; x < w * 1.06; x += step) {
            _star(canvas, Offset(x + shift, y), step * .22, ink);
          }
        }
    }
  }

  void _star(Canvas canvas, Offset center, double radius, Paint paint) {
    const points = 8;
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * .42;
      final angle = -math.pi / 2 + i * math.pi / points;
      final point = Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TopicArtPainter oldDelegate) => oldDelegate.motif != motif;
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
