import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

const _paperLight = Color(0xFFFBF4E2);
const _paper = Color(0xFFF5E9CF);
const _paperDeep = Color(0xFFEDDDBE);
const _goldInk = Color(0xFFB08A46);
const _goldDark = Color(0xFF8C6A2F);

/// Turns 123 into ١٢٣ for ayah rosettes.
String arabicNumber(int number) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return number.toString().split('').map((char) {
    final value = int.tryParse(char);
    return value == null ? char : digits[value];
  }).join();
}

/// A Mushaf-style page: textured cream paper, a triple gold frame with corner
/// medallions and a faint geometric rosette watermark. Painted procedurally so
/// it stays crisp at every phone size without shipping a bitmap.
class MushafPageFrame extends StatelessWidget {
  const MushafPageFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4A371A).withValues(alpha: .18),
              blurRadius: 20,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: CustomPaint(
            painter: const _MushafPagePainter(),
            child: child,
          ),
        ),
      );
}

/// Ornamental horizontal rule with a central diamond, used in surah headers.
class OrnamentRule extends StatelessWidget {
  const OrnamentRule({super.key, this.height = 12, this.color = _goldInk});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _OrnamentRulePainter(color)),
      );
}

class _OrnamentRulePainter extends CustomPainter {
  const _OrnamentRulePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width / 2, midY);
    final gap = 9.0;

    canvas.drawLine(Offset(0, midY), Offset(center.dx - gap, midY), paint);
    canvas.drawLine(Offset(center.dx + gap, midY), Offset(size.width, midY), paint);
    // Small diamonds at the ends of the central motif.
    final diamond = Path()
      ..moveTo(center.dx, midY - 4.5)
      ..lineTo(center.dx + 5, midY)
      ..lineTo(center.dx, midY + 4.5)
      ..lineTo(center.dx - 5, midY)
      ..close();
    canvas.drawPath(diamond, paint);
    final dot = Paint()..color = color;
    canvas.drawCircle(Offset(center.dx - gap - 3, midY), 1.5, dot);
    canvas.drawCircle(Offset(center.dx + gap + 3, midY), 1.5, dot);
  }

  @override
  bool shouldRepaint(covariant _OrnamentRulePainter oldDelegate) => oldDelegate.color != color;
}

class _MushafPagePainter extends CustomPainter {
  const _MushafPagePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Paper base with a soft diagonal gradient.
    final paperPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_paperLight, _paper, _paperDeep],
        stops: [0, .55, 1],
      ).createShader(rect);
    canvas.drawRect(rect, paperPaint);

    // Subtle paper grain: deterministic flecks so it never flickers.
    final grain = Paint()..color = const Color(0xFF9A7B48).withValues(alpha: .032);
    final seed = math.Random(7);
    final flecks = ((size.width * size.height) / 1500).clamp(60, 220).toInt();
    for (var i = 0; i < flecks; i++) {
      final dx = seed.nextDouble() * size.width;
      final dy = seed.nextDouble() * size.height;
      final radius = .4 + seed.nextDouble() * 1.1;
      canvas.drawCircle(Offset(dx, dy), radius, grain);
    }

    _drawWatermark(canvas, size);
    _drawFrame(canvas, size);
  }

  void _drawWatermark(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .44);
    final radius = math.min(size.width, size.height) * .34;
    final paint = Paint()
      ..color = _goldInk.withValues(alpha: .055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    canvas.drawCircle(center, radius * .96, paint);
    canvas.drawCircle(center, radius * .78, paint..strokeWidth = .7);
    final inner = Paint()
      ..color = _goldInk.withValues(alpha: .045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9;
    for (final petals in const [16, 12]) {
      final path = Path();
      for (var i = 0; i <= 64; i++) {
        final theta = i * math.pi / 32;
        final r = radius * (.52 + .14 * math.cos(petals * theta));
        final point = Offset(center.dx + r * math.cos(theta), center.dy + r * math.sin(theta));
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(path, inner);
    }
  }

  void _drawFrame(Canvas canvas, Size size) {
    final scale = (size.width / 360).clamp(.82, 1.35);
    final inset = 7.0 * scale;
    final radius = 11.0 * scale;

    final outer = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, size.width - inset * 2, size.height - inset * 2),
      Radius.circular(radius),
    );
    final band = Paint()
      ..color = const Color(0xFFFBF3DF).withValues(alpha: .55)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(outer, band);

    final stroke = Paint()
      ..color = _goldInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * scale;
    canvas.drawRRect(outer, stroke);

    final inner = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset + 5.5 * scale,
        inset + 5.5 * scale,
        size.width - (inset + 5.5 * scale) * 2,
        size.height - (inset + 5.5 * scale) * 2,
      ),
      Radius.circular(radius - 3 * scale),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..color = _goldDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05 * scale,
    );

    final innerThin = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset + 9.5 * scale,
        inset + 9.5 * scale,
        size.width - (inset + 9.5 * scale) * 2,
        size.height - (inset + 9.5 * scale) * 2,
      ),
      Radius.circular(radius - 6 * scale),
    );
    canvas.drawRRect(
      innerThin,
      Paint()
        ..color = _goldInk.withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8 * scale,
    );

    // Corner medallions sitting on the inner band.
    final offset = inset + 6.5 * scale;
    final medallion = 8.6 * scale;
    for (final corner in [
      Offset(offset, offset),
      Offset(size.width - offset, offset),
      Offset(offset, size.height - offset),
      Offset(size.width - offset, size.height - offset),
    ]) {
      _drawMedallion(canvas, corner, medallion, scale);
    }

    // Side and top/bottom center accents.
    final tiny = 5.4 * scale;
    _drawDiamond(canvas, Offset(size.width / 2, inset + 3.4 * scale), tiny * .62);
    _drawDiamond(canvas, Offset(size.width / 2, size.height - inset - 3.4 * scale), tiny * .62);
    _drawDiamond(canvas, Offset(inset + 3.4 * scale, size.height / 2), tiny * .62);
    _drawDiamond(canvas, Offset(size.width - inset - 3.4 * scale, size.height / 2), tiny * .62);
  }

  void _drawMedallion(Canvas canvas, Offset center, double radius, double scale) {
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = const Color(0xFFF7EBCF),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = _goldInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );
    final petals = Paint()
      ..color = _goldInk.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8 * scale;
    final petalPath = Path();
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final tip = Offset(
        center.dx + radius * .8 * math.cos(angle),
        center.dy + radius * .8 * math.sin(angle),
      );
      final controlA = Offset(
        center.dx + radius * .42 * math.cos(angle - .48),
        center.dy + radius * .42 * math.sin(angle - .48),
      );
      final controlB = Offset(
        center.dx + radius * .42 * math.cos(angle + .48),
        center.dy + radius * .42 * math.sin(angle + .48),
      );
      if (i == 0) {
        petalPath.moveTo(center.dx, center.dy);
        petalPath.quadraticBezierTo(controlA.dx, controlA.dy, tip.dx, tip.dy);
        petalPath.quadraticBezierTo(controlB.dx, controlB.dy, center.dx, center.dy);
      } else {
        petalPath.moveTo(center.dx, center.dy);
        petalPath.quadraticBezierTo(controlA.dx, controlA.dy, tip.dx, tip.dy);
        petalPath.quadraticBezierTo(controlB.dx, controlB.dy, center.dx, center.dy);
      }
    }
    canvas.drawPath(petalPath, petals);
    _drawDiamond(canvas, center, radius * .34, fill: _goldInk);
  }

  void _drawDiamond(Canvas canvas, Offset center, double radius, {Color? fill}) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius * 1.35)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius * 1.35)
      ..lineTo(center.dx - radius, center.dy)
      ..close();
    if (fill != null) {
      canvas.drawPath(path, Paint()..color = fill);
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..color = _goldInk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MushafPagePainter oldDelegate) => false;
}

/// The small illuminated rosette that closes each ayah, traditionally holding
/// the ayah number. Rendered inline as a [WidgetSpan].
class AyahMarker extends StatelessWidget {
  const AyahMarker({super.key, required this.number, this.size = 30});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: const _RosettePainter(),
          child: Center(
            child: Text(
              arabicNumber(number),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.deepForest,
                fontSize: size * .31,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
        ),
      );
}

class _RosettePainter extends CustomPainter {
  const _RosettePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Petals.
    final petalPaint = Paint()
      ..color = const Color(0xFFE7B967).withValues(alpha: .5)
      ..style = PaintingStyle.fill;
    final petalStroke = Paint()
      ..color = _goldInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final radial = Offset(math.cos(angle), math.sin(angle));
      final tangent = Offset(-radial.dy, radial.dx);
      final base = center + radial * radius * .32;
      final tip = center + radial * radius * .94;
      final path = Path()
        ..moveTo(base.dx + tangent.dx * radius * .18, base.dy + tangent.dy * radius * .18)
        ..quadraticBezierTo(
          tip.dx + tangent.dx * radius * .22,
          tip.dy + tangent.dy * radius * .22,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          tip.dx - tangent.dx * radius * .22,
          tip.dy - tangent.dy * radius * .22,
          base.dx - tangent.dx * radius * .18,
          base.dy - tangent.dy * radius * .18,
        )
        ..close();
      canvas.drawPath(path, petalPaint);
      canvas.drawPath(path, petalStroke);
    }

    // Inner disc for the number.
    canvas.drawCircle(center, radius * .44, Paint()..color = const Color(0xFFFBF2DC));
    canvas.drawCircle(
      center,
      radius * .44,
      Paint()
        ..color = _goldInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05,
    );
  }

  @override
  bool shouldRepaint(covariant _RosettePainter oldDelegate) => false;
}
