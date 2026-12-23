import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/content_widgets.dart';
import 'settings_page.dart';
import 'notifications_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ContentScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const ContentTitle(eyebrow: 'YOUR JOURNEY', title: 'Profile'),
              CircleIconButton(
                icon: CupertinoIcons.gear,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsPage()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 23),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.deepForest,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                  ),
                  child: const Text(
                    'A',
                    style: TextStyle(
                      color: AppColors.deepForest,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amina Yusuf',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Learning with consistency',
                        style: TextStyle(color: AppColors.mint, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(CupertinoIcons.pencil, color: Colors.white70, size: 19),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const ContentSectionHeader(title: 'Your progress'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                const ProgressStat(value: '7', label: 'day streak'),
                const ThinDivider(),
                const ProgressStat(value: '18%', label: "Qur'an"),
                const ThinDivider(),
                const ProgressStat(value: '12', label: 'sessions'),
              ],
            ),
          ),
          const SizedBox(height: 26),
          const ContentSectionHeader(title: 'Saved & settings'),
          const SizedBox(height: 10),
          ProfileTile(
            icon: CupertinoIcons.bookmark,
            title: 'Bookmarks',
            subtitle: 'Saved ayahs, hadith and lessons',
            onTap: () {},
          ),
          ProfileTile(
            icon: CupertinoIcons.headphones,
            title: 'Audio & reciters',
            subtitle: 'Choose your listening preferences',
            onTap: () {},
          ),
          ProfileTile(
            icon: CupertinoIcons.bell,
            title: 'Notifications',
            subtitle: 'Adhan, reminders and daily prompts',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsPage()),
            ),
          ),
          ProfileTile(
            icon: CupertinoIcons.gear,
            title: 'Settings',
            subtitle: 'Account, language and preferences',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const ProfileTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: Icon(icon, color: AppColors.forest),
      title: Text(
        title,
        style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      trailing: const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
    );
  }
}
