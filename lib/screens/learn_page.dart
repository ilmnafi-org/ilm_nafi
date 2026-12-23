import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/content_widgets.dart';
import 'hadith_page.dart';

class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    final topics = [
      const LearningTopic(
        title: 'Hadith',
        arabic: 'الحديث',
        subtitle: 'Read authentic narrations and explore trusted collections.',
        icon: CupertinoIcons.book,
        color: AppColors.forest,
      ),
      const LearningTopic(
        title: 'Arabic',
        arabic: 'العربية',
        subtitle: 'Understand the language of the Qur’an and Sunnah.',
        icon: CupertinoIcons.textformat,
        color: AppColors.coral,
      ),
      const LearningTopic(
        title: 'Tajweed',
        arabic: 'التجويد',
        subtitle: 'Learn the rules that make recitation beautiful.',
        icon: CupertinoIcons.waveform,
        color: AppColors.gold,
      ),
      const LearningTopic(
        title: 'Makhraj',
        arabic: 'مخارج الحروف',
        subtitle: 'Learn where and how Arabic letters are formed.',
        icon: CupertinoIcons.mic,
        color: AppColors.forest,
      ),
      const LearningTopic(
        title: 'Du’a & Adhkar',
        arabic: 'الأذكار والأدعية',
        subtitle: 'Daily remembrance for the moments that matter.',
        icon: CupertinoIcons.sun_max,
        color: AppColors.coral,
      ),
      const LearningTopic(
        title: 'Islamic Library',
        arabic: 'المكتبة',
        subtitle: 'Selected beneficial books and resources.',
        icon: CupertinoIcons.book_fill,
        color: AppColors.gold,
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
          const ContinueLearningCard(),
          const SizedBox(height: 26),
          const ContentSectionHeader(title: 'Explore learning'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const columns = 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: topics.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: constraints.maxWidth >= 500 ? 1.15 : .9,
                ),
                itemBuilder: (context, index) {
                  final topic = topics[index];
                  return LearnTopicCard(
                    topic: topic,
                    onTap: index == 0
                        ? () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const HadithPage(),
                              ),
                            )
                        : null,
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

  const LearningTopic({
    required this.title,
    required this.arabic,
    required this.subtitle,
    required this.icon,
    required this.color,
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
                      color: topic.color.withOpacity(.13),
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

class ContinueLearningCard extends StatelessWidget {
  const ContinueLearningCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4EC),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.forest.withOpacity(.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(CupertinoIcons.waveform, color: AppColors.forest, size: 25),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CONTINUE LEARNING',
                  style: TextStyle(
                    color: AppColors.forest,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Tajweed · Noon Sakinah',
                  style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 4),
                Text('4 of 8 lessons', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          const Icon(CupertinoIcons.chevron_right, color: AppColors.forest, size: 18),
        ],
      ),
    );
  }
}
