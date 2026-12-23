import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final List<_Notice> _notices = [
    _Notice('Asr is in 01:42:18', 'Take a quiet moment to prepare for the next salah.', CupertinoIcons.sun_max, AppColors.coral, true),
    _Notice('Your Muraja\'ah is ready', '12 minutes of revision are waiting for you today.', CupertinoIcons.waveform, AppColors.gold, true),
    _Notice('Continue your reading', 'You left Surah Al-Kahf at ayah 12.', CupertinoIcons.book, AppColors.forest, true),
    _Notice('A new lesson is available', 'Explore the next Tajweed lesson when you are ready.', CupertinoIcons.lightbulb, AppColors.forest, false),
  ];

  int get _unreadCount => _notices.where((notice) => notice.unread).length;

  void _markAllRead() => setState(() {
        for (final notice in _notices) {
          notice.unread = false;
        }
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cream,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink)),
          title: const Text('Notifications', style: TextStyle(color: AppColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
          centerTitle: true,
          actions: [
            if (_unreadCount > 0)
              TextButton(onPressed: _markAllRead, child: const Text('Read all', style: TextStyle(color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800))),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            Text(_unreadCount == 0 ? 'You are all caught up.' : '$_unreadCount updates for you', style: const TextStyle(color: AppColors.muted, fontSize: 14)),
            const SizedBox(height: 22),
            const Text('TODAY', style: TextStyle(color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
            const SizedBox(height: 10),
            ..._notices.take(3).map((notice) => _NoticeTile(notice: notice, onTap: () => setState(() => notice.unread = false))),
            const SizedBox(height: 23),
            const Text('EARLIER', style: TextStyle(color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
            const SizedBox(height: 10),
            ..._notices.skip(3).map((notice) => _NoticeTile(notice: notice, onTap: () => setState(() => notice.unread = false))),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.line)),
              child: const Row(children: [
                Icon(CupertinoIcons.bell_slash, color: AppColors.muted, size: 20),
                SizedBox(width: 11),
                Expanded(child: Text('You can change reminder preferences in Settings.', style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.35))),
              ]),
            ),
          ],
        ),
      );
}

class _Notice {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  bool unread;

  _Notice(this.title, this.subtitle, this.icon, this.color, this.unread);
}

class _NoticeTile extends StatelessWidget {
  final _Notice notice;
  final VoidCallback onTap;

  const _NoticeTile({required this.notice, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Material(
          color: notice.unread ? AppColors.surface : const Color(0xFFF3F1EB),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(width: 43, height: 43, alignment: Alignment.center, decoration: BoxDecoration(color: notice.color.withOpacity(.13), borderRadius: BorderRadius.circular(14)), child: Icon(notice.icon, color: notice.color, size: 21)),
                const SizedBox(width: 13),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(notice.title, style: TextStyle(color: AppColors.ink, fontSize: 14, fontWeight: notice.unread ? FontWeight.w800 : FontWeight.w600)), const SizedBox(height: 4), Text(notice.subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.35))])),
                if (notice.unread) Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.coral, shape: BoxShape.circle)),
              ]),
            ),
          ),
        ),
      );
}
