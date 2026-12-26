import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../core/local_data.dart';
import '../core/session.dart';
import '../models/models.dart';
import '../services/adhkar_service.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';
import 'adhkar_page.dart';
import 'dua_page.dart';
import 'edit_profile_page.dart';
import 'hadith_page.dart';
import 'khatm_page.dart';
import 'library_page.dart';
import 'notifications_page.dart';
import 'prayer_settings_page.dart';
import 'prayer_tools.dart';
import 'quran_playlists_page.dart';
import 'reading_plan_page.dart';
import 'reminders_page.dart';
import 'salah_page.dart';
import 'settings_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AnimatedBuilder(
          animation: Listenable.merge([SessionController.instance, LocalData.instance]),
          builder: (context, _) {
            final user = SessionController.instance.user;
            return ListView(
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
                _ProfileCard(user: user),
                if (user != null && !user.emailVerified) ...[
                  const SizedBox(height: 12),
                  const _VerifyBanner(),
                ],
                const SizedBox(height: 24),
                const ContentSectionHeader(title: 'Your progress'),
                const SizedBox(height: 12),
                const _ProgressCard(),
                const SizedBox(height: 12),
                const _StreakCard(),
                const SizedBox(height: 26),
                const ContentSectionHeader(title: 'Saved & settings'),
                const SizedBox(height: 10),
                ProfileTile(
                  icon: CupertinoIcons.folder,
                  title: 'My library',
                  subtitle: 'Saved hadith, du\'a, scholarships and notes',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LibraryPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.book_circle,
                  title: 'Reading plan',
                  subtitle:
                      '${LocalData.instance.dailyVerseGoal} verses a day · ${LocalData.instance.readingStreak} day streak',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ReadingPlanPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.music_albums,
                  title: 'Qur\'an playlists',
                  subtitle: 'Queue surahs for continuous recitation',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const QuranPlaylistsPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.sun_max,
                  title: 'Adhkar',
                  subtitle: 'Daily remembrance and completion',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AdhkarPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.clock,
                  title: 'Prayer times',
                  subtitle: 'Today\'s schedule and Qibla direction',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SalahPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.check_mark_circled,
                  title: 'Prayer log',
                  subtitle: 'Track the prayers you have prayed',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PrayerLogPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.location,
                  title: 'Saved locations',
                  subtitle: 'Switch between the cities you pray in',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SavedLocationsPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.moon_stars,
                  title: 'Ramadan calendar',
                  subtitle: 'Suhoor, iftar and fasting tracker',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RamadanPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.bell,
                  title: 'Reminders',
                  subtitle: 'Adhkar, hadith and prayer alerts',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RemindersPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.book,
                  title: 'Qur\'an khatm',
                  subtitle: 'Track a plan to complete the Qur\'an',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const KhatmPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.location,
                  title: 'Prayer location & alerts',
                  subtitle: 'City, calculation method and adhan alerts',
                  onTap: () => showPrayerSettingsSheet(context),
                ),
                ProfileTile(
                  icon: CupertinoIcons.book,
                  title: 'Hadith library',
                  subtitle: 'Collections, books and authentic narrations',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const HadithPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.hand_thumbsup,
                  title: 'Du\'a collection',
                  subtitle: 'Supplications for everyday moments',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DuaPage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.pencil,
                  title: 'Personal details',
                  subtitle: 'Update your name and email address',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const EditProfilePage()),
                  ),
                ),
                ProfileTile(
                  icon: CupertinoIcons.bell,
                  title: 'Notifications',
                  subtitle: 'Prayer, adhkar and account updates',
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
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () => _signOut(context),
                  icon: const Icon(CupertinoIcons.square_arrow_right, size: 18),
                  label: const Text('Sign out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.line),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ],
            );
          },
        ),
      );

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Your reading progress and settings stay saved to your account.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (confirmed == true) {
      await SessionController.instance.signOut();
    }
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user});
  final User? user;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: AppColors.deepForest, borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
            child: Text(
              user?.initial ?? '?',
              style: const TextStyle(color: AppColors.deepForest, fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user?.name ?? 'Guest',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
              const SizedBox(height: 4),
              Text(user?.email ?? '',
                  style: const TextStyle(color: AppColors.mint, fontSize: 12)),
            ]),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EditProfilePage()),
            ),
            tooltip: 'Edit profile',
            icon: const Icon(CupertinoIcons.pencil, color: Colors.white70, size: 19),
          ),
        ]),
      );
}

class _VerifyBanner extends StatefulWidget {
  const _VerifyBanner();

  @override
  State<_VerifyBanner> createState() => _VerifyBannerState();
}

class _VerifyBannerState extends State<_VerifyBanner> {
  bool _sending = false;

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      await SessionController.instance.resendVerification();
      if (!mounted) return;
      showSnack(context, 'If your email needs verification, a link is on its way.');
    } on ApiException catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF0DC),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          const Icon(CupertinoIcons.mail, color: AppColors.coral, size: 19),
          const SizedBox(width: 11),
          const Expanded(
            child: Text('Verify your email to secure your account.',
                style: TextStyle(color: AppColors.ink, fontSize: 12.5, height: 1.35)),
          ),
          TextButton(
            onPressed: _sending ? null : _resend,
            child: Text(_sending ? 'Sending…' : 'Resend',
                style: const TextStyle(
                    color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ]),
      );
}

class _StreakCard extends StatelessWidget {
  const _StreakCard();

  @override
  Widget build(BuildContext context) {
    final data = LocalData.instance;
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
      decoration: BoxDecoration(
        color: AppColors.deepForest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('YOUR RHYTHM',
            style: TextStyle(
                color: AppColors.gold,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2)),
        const SizedBox(height: 12),
        Row(children: [
          _StreakStat(value: '${data.readingStreak}', label: 'reading streak'),
          _StreakStat(value: '${data.todayVerses}', label: 'verses today'),
          _StreakStat(value: '${data.prayerStreak}', label: 'prayer streak'),
          _StreakStat(value: '${data.fastingStreak}', label: 'fasting streak'),
        ]),
        if (data.totalVerses > 0) ...[
          const SizedBox(height: 10),
          Text('${data.totalVerses} verses recorded over ${data.totalDaysRead} days.',
              style: const TextStyle(color: Colors.white54, fontSize: 10.5)),
        ],
      ]),
    );
  }
}

class _StreakStat extends StatelessWidget {
  const _StreakStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: const TextStyle(
                    color: AppColors.gold, fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60, fontSize: 8.5, height: 1.2)),
        ]),
      );
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard();

  Future<List<Object?>> _load() async {
    KhatmPlan? plan;
    AdhkarToday? adhkar;
    try {
      plan = await const QuranService().khatm();
    } catch (_) {}
    try {
      adhkar = await const AdhkarService().today();
    } catch (_) {}
    return [plan, adhkar];
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: FutureBuilder<List<Object?>>(
          future: _load(),
          builder: (context, snapshot) {
            final results = snapshot.data;
            final plan = results != null && results.isNotEmpty ? results[0] as KhatmPlan? : null;
            final adhkar = results != null && results.length > 1 ? results[1] as AdhkarToday? : null;
            return Row(children: [
              ProgressStat(
                value: plan == null ? '—' : '${plan.percent.toStringAsFixed(0)}%',
                label: 'khatm',
              ),
              const ThinDivider(),
              ProgressStat(value: '${adhkar?.overallPercent ?? 0}%', label: 'adhkar today'),
              const ThinDivider(),
              ProgressStat(value: '${plan?.completedPages ?? 0}', label: 'pages read'),
            ]);
          },
        ),
      );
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
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: onTap,
        leading: Icon(icon, color: AppColors.forest),
        title: Text(title, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        trailing: const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
      );
}
