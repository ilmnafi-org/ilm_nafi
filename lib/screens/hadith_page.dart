import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/content_widgets.dart';

class HadithPage extends StatelessWidget {
  const HadithPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ContentScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
        children: [
          Row(
            children: [
              CircleIconButton(
                icon: CupertinoIcons.chevron_left,
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(width: 13),
              const Text(
                'Hadith',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 21),
          TextField(
            decoration: InputDecoration(
              hintText: 'Search hadith, topic or collection',
              prefixIcon: const Icon(CupertinoIcons.search),
              suffixIcon: IconButton(
                onPressed: () {},
                icon: const Icon(CupertinoIcons.slider_horizontal_3),
              ),
            ),
          ),
          const SizedBox(height: 22),
          const ContentSectionHeader(title: 'Hadith of the day'),
          const SizedBox(height: 12),
          HadithPreviewCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HadithDetailPage()),
            ),
          ),
          const SizedBox(height: 26),
          const ContentSectionHeader(title: 'Collections', action: 'See all'),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: CollectionCard(
                  title: 'Riyad as-Salihin',
                  count: '1,896 hadith',
                  color: AppColors.mist,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: CollectionCard(
                  title: '40 Hadith',
                  count: '40 hadith',
                  color: Color(0xFFFFF0D5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const ContentSectionHeader(title: 'Browse by topic'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              'Knowledge',
              'Salah',
              'Character',
              'Parents',
              'Dhikr',
              'Fasting',
            ]
                .map(
                  (topic) => Chip(
                    label: Text(topic),
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.line),
                    labelStyle: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 26),
          const ContentSectionHeader(title: 'Recently read'),
          const SizedBox(height: 12),
          RecentHadithTile(
            title: 'Actions are judged by intentions',
            source: 'Sahih al-Bukhari · Book 1',
            onTap: () {},
          ),
          RecentHadithTile(
            title: 'The strong believer',
            source: 'Sahih Muslim · Book 1',
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

class HadithDetailPage extends StatelessWidget {
  const HadithDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ContentScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
        children: [
          Row(
            children: [
              CircleIconButton(
                icon: CupertinoIcons.chevron_left,
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(width: 13),
              const Text(
                'The Hadith',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                ),
              ),
              const Spacer(),
              CircleIconButton(icon: CupertinoIcons.bookmark, onTap: () {}),
            ],
          ),
          const SizedBox(height: 27),
          Container(
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              color: AppColors.deepForest,
              borderRadius: BorderRadius.circular(25),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الحديث',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    height: 1.65,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 20),
                Text(
                  '“Actions are judged by intentions, and every person will have only what they intended.”',
                  style: TextStyle(color: AppColors.mint, fontSize: 15, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const ContentSectionHeader(title: 'Source'),
          const SizedBox(height: 10),
          const SourceCard(),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: DetailAction(
                  icon: CupertinoIcons.bookmark,
                  label: 'Save',
                  onTap: () {},
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DetailAction(
                  icon: CupertinoIcons.share,
                  label: 'Share',
                  onTap: () {},
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class HadithPreviewCard extends StatelessWidget {
  final VoidCallback onTap;
  const HadithPreviewCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.deepForest,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'A MOMENT TO REFLECT',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  Icon(CupertinoIcons.arrow_up_right, color: Colors.white70, size: 18),
                ],
              ),
              SizedBox(height: 18),
              Text(
                'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 10),
              Text(
                '“Actions are judged by intentions.”',
                style: TextStyle(color: AppColors.mint, fontSize: 14, fontStyle: FontStyle.italic),
              ),
              SizedBox(height: 12),
              Text(
                'Sahih al-Bukhari · Book 1',
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CollectionCard extends StatelessWidget {
  final String title;
  final String count;
  final Color color;
  const CollectionCard({super.key, required this.title, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(CupertinoIcons.book, color: AppColors.forest, size: 22),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 4),
          Text(count, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        ],
      ),
    );
  }
}

class RecentHadithTile extends StatelessWidget {
  final String title;
  final String source;
  final VoidCallback onTap;
  const RecentHadithTile({super.key, required this.title, required this.source, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: const Icon(CupertinoIcons.bookmark, color: AppColors.forest),
      title: Text(title, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 14)),
      subtitle: Text(source, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      trailing: const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
    );
  }
}

class SourceCard extends StatelessWidget {
  const SourceCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: const Row(
        children: [
          Icon(CupertinoIcons.check_mark_circled, color: AppColors.forest),
          SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sahih al-Bukhari', style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text('Book 1 · Hadith 1', style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

class DetailAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const DetailAction({super.key, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.forest,
        side: const BorderSide(color: AppColors.line),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
