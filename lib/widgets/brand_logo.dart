import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class BrandMark extends StatelessWidget {
  final double size;
  final bool light;

  const BrandMark({super.key, this.size = 48, this.light = false});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: light
                ? [Colors.white, const Color(0xFFE5F0E9)]
                : [AppColors.forest, AppColors.deepForest],
          ),
          borderRadius: BorderRadius.circular(size * .31),
          boxShadow: light
              ? null
              : [BoxShadow(color: AppColors.forest.withValues(alpha: .18), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: CustomPaint(painter: _BrandMarkPainter(light ? AppColors.forest : Colors.white)),
      );
}

class _BrandMarkPainter extends CustomPainter {
  final Color color;
  _BrandMarkPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .075
      ..strokeCap = StrokeCap.round;
    final left = Path()
      ..moveTo(size.width * .22, size.height * .37)
      ..quadraticBezierTo(size.width * .35, size.height * .25, size.width * .49, size.height * .39)
      ..lineTo(size.width * .49, size.height * .73)
      ..quadraticBezierTo(size.width * .34, size.height * .59, size.width * .22, size.height * .67)
      ..close();
    final right = Path()
      ..moveTo(size.width * .78, size.height * .37)
      ..quadraticBezierTo(size.width * .65, size.height * .25, size.width * .51, size.height * .39)
      ..lineTo(size.width * .51, size.height * .73)
      ..quadraticBezierTo(size.width * .66, size.height * .59, size.width * .78, size.height * .67)
      ..close();
    canvas.drawPath(left, paint);
    canvas.drawPath(right, paint);
    final dot = Paint()..color = AppColors.gold;
    canvas.drawCircle(Offset(size.width * .74, size.height * .25), size.width * .065, dot);
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) => oldDelegate.color != color;
}

class BrandLogo extends StatelessWidget {
  final bool compact;
  const BrandLogo({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        BrandMark(size: compact ? 38 : 46),
        const SizedBox(width: 11),
        const Text('Ilm Nafi', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -.4, color: AppColors.ink)),
      ]);
}
