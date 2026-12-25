import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// The painted motif behind a topic illustration.
enum TopicMotif { dawn, night, arch, lattice }

/// Icon, accent colour and motif for one illustrated topic card.
class TopicVisual {
  const TopicVisual(this.icon, this.color, this.motif);

  final IconData icon;
  final Color color;
  final TopicMotif motif;
}

/// Accent colours rotate over a grid so neighbouring topics never look the
/// same, even when the API adds themes we have no specific art for.
const _accents = <Color>[
  Color(0xFFC08A2E), // gold
  Color(0xFF155C52), // forest
  Color(0xFFC2603F), // terracotta
  Color(0xFF3A6B8F), // indigo blue
  Color(0xFF7A5A2E), // bronze
  Color(0xFF5E6E45), // olive
  Color(0xFF6B4E86), // plum
  Color(0xFF2F6F6A), // teal
];

const _motifs = <TopicMotif>[
  TopicMotif.dawn,
  TopicMotif.arch,
  TopicMotif.lattice,
  TopicMotif.night,
];

const _fallbackIcons = <IconData>[
  CupertinoIcons.sun_max,
  CupertinoIcons.moon_stars,
  CupertinoIcons.sparkles,
  CupertinoIcons.book,
  CupertinoIcons.drop,
  CupertinoIcons.hand_raised,
];

/// Maps a Material icon name from the API (`icon` on adhkar groups/du'a
/// categories) to a Cupertino icon and motif.
TopicVisual? _visualForIcon(String icon) {
  final iconData = switch (icon) {
    'wb_sunny' || 'light_mode' || 'sunny' => CupertinoIcons.sun_max_fill,
    'bedtime' || 'nights_stay' || 'dark_mode' => CupertinoIcons.moon_zzz_fill,
    'mosque' || 'account_balance' => CupertinoIcons.hand_raised_fill,
    'water_drop' || 'opacity' => CupertinoIcons.drop_fill,
    'home' || 'house' => CupertinoIcons.house_fill,
    'campaign' || 'notifications' => CupertinoIcons.bell_fill,
    'checkroom' => CupertinoIcons.tag,
    'restaurant' || 'lunch_dining' => CupertinoIcons.bag_fill,
    'flight' || 'travel' => CupertinoIcons.airplane,
    'shield' || 'security' => CupertinoIcons.checkmark_shield_fill,
    'healing' => CupertinoIcons.bandage_fill,
    'volunteer_activism' || 'favorite' => CupertinoIcons.heart_fill,
    'family_restroom' || 'groups_2' => CupertinoIcons.person_2_fill,
    'local_hospital' || 'medical_services' => CupertinoIcons.bandage_fill,
    'cloud' || 'rainy' => CupertinoIcons.cloud_rain_fill,
    'groups' || 'people' => CupertinoIcons.person_3_fill,
    'kaaba' => CupertinoIcons.building_2_fill,
    'auto_awesome' || 'stars' => CupertinoIcons.sparkles,
    _ => null,
  };
  if (iconData == null) return null;
  final motif = switch (icon) {
    'bedtime' || 'nights_stay' || 'dark_mode' => TopicMotif.night,
    'mosque' || 'account_balance' || 'home' || 'house' || 'campaign' ||
    'notifications' || 'kaaba' || 'family_restroom' || 'groups_2' ||
    'local_hospital' || 'medical_services' =>
      TopicMotif.arch,
    'healing' => TopicMotif.night,
    'wb_sunny' || 'light_mode' || 'sunny' || 'water_drop' || 'opacity' ||
    'cloud' || 'rainy' || 'volunteer_activism' || 'favorite' =>
      TopicMotif.dawn,
    _ => TopicMotif.lattice,
  };
  return TopicVisual(iconData, _accents[0], motif);
}

/// Picks an illustration for a topic, preferring the API `icon` name and
/// falling back to keywords in [name] and finally a rotating set.
TopicVisual topicVisualFor({
  required String name,
  String? icon,
  int index = 0,
}) {
  final accent = _accents[index % _accents.length];
  final fromApi = _visualForIcon((icon ?? '').trim());
  if (fromApi != null) return TopicVisual(fromApi.icon, accent, fromApi.motif);

  final key = name.toLowerCase();
  TopicVisual make(IconData icon, TopicMotif motif) => TopicVisual(icon, accent, motif);
  TopicMotif rotating(int offset) => _motifs[(index + offset) % _motifs.length];

  if (key.contains('morning') || key.contains('fajr') || key.contains('dawn')) {
    return make(CupertinoIcons.sunrise_fill, TopicMotif.dawn);
  }
  if (key.contains('evening') || key.contains('night')) {
    return make(CupertinoIcons.moon_stars_fill, TopicMotif.night);
  }
  if (key.contains('wake')) return make(CupertinoIcons.alarm_fill, TopicMotif.dawn);
  if (key.contains('sleep') || key.contains('bed')) {
    return make(CupertinoIcons.moon_zzz_fill, TopicMotif.night);
  }
  if (key.contains('undress')) return make(CupertinoIcons.tag, rotating(0));
  if (key.contains('dress') || key.contains('cloth') || key.contains('garment') || key.contains('wear')) {
    return make(CupertinoIcons.tag, rotating(1));
  }
  if (key.contains('restroom') || key.contains('bathroom') || key.contains('toilet')) {
    return make(CupertinoIcons.drop_fill, rotating(2));
  }
  if (key.contains('wudu') || key.contains('ablution')) {
    return make(CupertinoIcons.drop_fill, TopicMotif.dawn);
  }
  if (key.contains('adhan') || key.contains('call to prayer')) {
    return make(CupertinoIcons.bell_fill, TopicMotif.arch);
  }
  if (key.contains('prayer') || key.contains('salah') || key.contains('pray') || key.contains('mosque')) {
    return make(CupertinoIcons.hand_raised_fill, TopicMotif.arch);
  }
  if (key.contains('travel') || key.contains('journey') || key.contains('ride') || key.contains('vehicle')) {
    return make(CupertinoIcons.airplane, TopicMotif.lattice);
  }
  if (key.contains('enter') || key.contains('leave') || key.contains('exit') || key.contains('home')) {
    return make(CupertinoIcons.house_fill, rotating(1));
  }
  if (key.contains('food') || key.contains('eat') || key.contains('drink') || key.contains('meal')) {
    return make(CupertinoIcons.drop_fill, rotating(3));
  }
  if (key.contains('rain') || key.contains('wind') || key.contains('thunder') || key.contains('cloud')) {
    return make(CupertinoIcons.cloud_rain_fill, TopicMotif.dawn);
  }
  if (key.contains('sick') || key.contains('illness') || key.contains('pain') || key.contains('heal')) {
    return make(CupertinoIcons.bandage_fill, TopicMotif.arch);
  }
  if (key.contains('fear') || key.contains('enemy') || key.contains('evil') || key.contains('protect') ||
      key.contains('refuge') || key.contains('harm') || key.contains('magic') || key.contains('shaytan')) {
    return make(CupertinoIcons.checkmark_shield_fill, TopicMotif.lattice);
  }
  if (key.contains('anger') || key.contains('rage')) return make(CupertinoIcons.flame_fill, TopicMotif.dawn);
  if (key.contains('sad') || key.contains('distress') || key.contains('anxiety') || key.contains('worry') ||
      key.contains('grief') || key.contains('hardship')) {
    return make(CupertinoIcons.heart_fill, TopicMotif.night);
  }
  if (key.contains('debt') || key.contains('wealth') || key.contains('money') || key.contains('provision')) {
    return make(CupertinoIcons.money_dollar_circle_fill, TopicMotif.lattice);
  }
  if (key.contains('marriage') || key.contains('spouse') || key.contains('wife') || key.contains('husband') ||
      key.contains('child') || key.contains('family') || key.contains('parent')) {
    return make(CupertinoIcons.person_2_fill, TopicMotif.arch);
  }
  if (key.contains('qur') || key.contains('book') || key.contains('knowledge') || key.contains('study')) {
    return make(CupertinoIcons.book_fill, rotating(2));
  }
  if (key.contains('forgive') || key.contains('sin') || key.contains('repent') || key.contains('mercy')) {
    return make(CupertinoIcons.sparkles, TopicMotif.lattice);
  }
  if (key.contains('sneeze') || key.contains('gratitude') || key.contains('praise') || key.contains('thank')) {
    return make(CupertinoIcons.hand_thumbsup_fill, TopicMotif.dawn);
  }
  return make(_fallbackIcons[index % _fallbackIcons.length], rotating(0));
}

/// Gradient panel with a hand-drawn Islamic motif, a floating icon and an
/// optional badge (used for counts on adhkar group cards).
class TopicArtwork extends StatelessWidget {
  const TopicArtwork({
    super.key,
    required this.visual,
    required this.label,
    this.number,
    this.badge,
  });

  final TopicVisual visual;
  final String label;
  final int? number;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final color = visual.color;
    final deep = Color.lerp(color, const Color(0xFF0A2622), .52)!;
    final badgeText = badge;
    return Semantics(
      label: '$label illustration',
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
          CustomPaint(painter: TopicArtPainter(motif: visual.motif)),
          if (number != null)
            Positioned(
              right: 9,
              top: 7,
              child: Text(
                number!.toString().padLeft(2, '0'),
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
          if (badgeText != null)
            Positioned(
              right: 9,
              bottom: 11,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .20),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: .25)),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Paints a mihrab arch, crescent, sunrise or star lattice in soft white line
/// work over the gradient.
class TopicArtPainter extends CustomPainter {
  const TopicArtPainter({required this.motif});

  final TopicMotif motif;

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
      case TopicMotif.arch:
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
      case TopicMotif.night:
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
      case TopicMotif.dawn:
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
      case TopicMotif.lattice:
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
  bool shouldRepaint(covariant TopicArtPainter oldDelegate) => oldDelegate.motif != motif;
}
