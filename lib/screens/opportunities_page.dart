import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class OpportunitiesPage extends StatelessWidget {
  const OpportunitiesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Scholarships', 'Funding opportunities from around the world', CupertinoIcons.money_dollar_circle, AppColors.forest),
      ('Islamic universities', 'Admissions, programs and study pathways', CupertinoIcons.building_2_fill, AppColors.coral),
      ('Qur’an programs', 'Hifz, Qira’at and Tajweed opportunities', CupertinoIcons.book, AppColors.gold),
      ('Arabic programs', 'Intensives, exchanges and language study', CupertinoIcons.textformat, AppColors.forest),
      ('Competitions', 'Qur’an, Hadith and Arabic competitions', CupertinoIcons.rosette, AppColors.coral),
      ('Fellowships & events', 'Programs, conferences and exchanges', CupertinoIcons.globe, AppColors.gold),
    ];

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
          children: [
            Row(
              children: [
                _BackButton(onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                const Text('Opportunities', style: TextStyle(color: AppColors.ink, fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -.5)),
              ],
            ),
            const SizedBox(height: 10),
            const Text('Find the next place your learning can take you.', style: TextStyle(color: AppColors.muted, fontSize: 15, height: 1.35)),
            const SizedBox(height: 21),
            TextField(decoration: InputDecoration(hintText: 'Search opportunities', prefixIcon: const Icon(CupertinoIcons.search))),
            const SizedBox(height: 24),
            const Text('Explore', style: TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            ...items.map((item) => _OpportunityTile(title: item.$1, subtitle: item.$2, icon: item.$3, color: item.$4)),
          ],
        ),
      ),
    );
  }
}

class _OpportunityTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  const _OpportunityTile({required this.title, required this.subtitle, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
        child: Row(
          children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: color.withOpacity(.13), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: color)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800)), const SizedBox(height: 5), Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.3))])),
            const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
          ],
        ),
      );
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(10),
          child: Icon(CupertinoIcons.chevron_left, color: AppColors.ink, size: 19),
        ),
      ),
    );
  }
}
