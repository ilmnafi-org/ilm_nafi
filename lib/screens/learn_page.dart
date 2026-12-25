import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/content_widgets.dart';
import 'adhkar_page.dart';
import 'dua_page.dart';
import 'hadith_page.dart';
import 'khatm_page.dart';
import 'opportunities_page.dart';
import 'salah_page.dart';

/// The Learn tab. Every card opens a section backed by real content from the
/// Ilm Nafi API — nothing here is placeholder text.
class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    final topics = <LearningTopic>[
      LearningTopic(
        title: 'Hadith',
        arabic: 'الحديث',
        subtitle: 'Authentic narrations from Sunnah.com, shown verbatim.',
        icon: CupertinoIcons.book,
        color: AppColors.forest,
        open: (context) => const HadithPage(),
      ),
      LearningTopic(
        title: 'Adhkar',
        arabic: 'الأذكار',
        subtitle: 'Daily remembrance with a completion counter.',
        icon: CupertinoIcons.sun_max,
        color: AppColors.gold,
        open: (context) => const AdhkarPage(),
      ),
      LearningTopic(
        title: 'Du\'a',
        arabic: 'الدعاء',
        subtitle: 'Sourced supplications for everyday moments.',
        icon: CupertinoIcons.hand_thumbsup,
        color: AppColors.coral,
        open: (context) => const DuaPage(),
      ),
      LearningTopic(
        title: 'Prayer',
        arabic: 'الصلاة',
        subtitle: 'Today\'s salah times and Ramadan timings.',
        icon: CupertinoIcons.clock,
        color: AppColors.forest,
        open: (context) => const SalahPage(),
      ),
      LearningTopic(
        title: 'Khatm',
        arabic: 'الختمة',
        subtitle: 'A steady plan to complete the Qur\'an.',
        icon: CupertinoIcons.book_fill,
        color: AppColors.gold,
        open: (context) => const KhatmPage(),
      ),
      LearningTopic(
        title: 'Scholarships',
        arabic: 'المنح',
        subtitle: 'Verified study funding from official sources.',
        icon: CupertinoIcons.briefcase,
        color: AppColors.coral,
        open: (context) => const OpportunitiesPage(),
      ),
    ];

    return ContentScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
        children: [
          const ContentTitle(
            eyebrow: 'GROW IN BENEFICIAL KNOWLEDGE',
            title: 'Learn',
          ),
          const SizedBox(height: 10),
          const Text(
            'A focused library for the things you are ready to learn next.',
            style: TextStyle(color: AppColors.muted, fontSize: 15, height: 1.35),
          ),
          const SizedBox(height: 23),
          const ContentSectionHeader(title: 'Explore learning'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const columns = 2;
              const spacing = 12.0;
              final cardWidth = (constraints.maxWidth - spacing * (columns - 1)) / columns;
              // Fixed row height keeps the caption block intact on narrow
              // phones instead of relying on an aspect ratio.
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: topics.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                  mainAxisExtent: cardWidth < 170 ? 196 : cardWidth,
                ),
                itemBuilder: (context, index) {
                  final topic = topics[index];
                  return LearnTopicCard(
                    topic: topic,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => topic.open(context)),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class LearningTopic {
  final String title;
  final String arabic;
  final String subtitle;
  final IconData icon;
  final Color color;
  final WidgetBuilder open;

  const LearningTopic({
    required this.title,
    required this.arabic,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.open,
  });
}

class LearnTopicCard extends StatelessWidget {
  final LearningTopic topic;
  final VoidCallback? onTap;

  const LearnTopicCard({super.key, required this.topic, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        borderRadius: BorderRadius.circular(21),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: topic.color.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(topic.icon, color: topic.color),
                  ),
                  const Spacer(),
                  Icon(
                    CupertinoIcons.arrow_up_right,
                    color: onTap == null ? AppColors.line : AppColors.muted,
                    size: 18,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                topic.arabic,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  color: topic.color,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                topic.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                topic.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.5,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
