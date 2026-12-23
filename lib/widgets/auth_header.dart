import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'brand_logo.dart';

class AuthHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool centered;
  const AuthHeader({super.key, required this.title, required this.subtitle, this.centered = false});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
        centered ? const Center(child: BrandLogo()) : const BrandLogo(), const SizedBox(height: 30),
        Text(title, textAlign: centered ? TextAlign.center : TextAlign.left, style: const TextStyle(fontSize: 31, height: 1.08, fontWeight: FontWeight.w800, color: AppColors.ink, letterSpacing: -.8)),
        const SizedBox(height: 10), Text(subtitle, textAlign: centered ? TextAlign.center : TextAlign.left, style: const TextStyle(fontSize: 16, color: AppColors.muted, height: 1.4)),
      ]);
}
