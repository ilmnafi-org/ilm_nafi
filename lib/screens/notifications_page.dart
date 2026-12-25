import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/content_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import 'adhkar_page.dart';
import 'salah_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _service = const NotificationService();
  late Future<NotificationFeed> _future = _service.inbox();
  final Set<int> _readLocally = {};

  Future<void> _refresh() async {
    final next = _service.inbox();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
      // Rendered by AsyncView; nothing to do here.
    }
  }

  Future<void> _markAll() async {
    try {
      await _service.markAllRead();
      if (!mounted) return;
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
    }
  }

  Future<void> _open(AppNotification notification) async {
    if (!notification.read) {
      setState(() {
        _readLocally.add(notification.id);
      });
      _service.markRead(notification.id).catchError((Object _) {});
    }
    switch (notification.type) {
      case 'prayer':
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalahPage()));
        break;
      case 'adhkar':
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdhkarPage()));
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cream,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink),
          ),
          title: const Text('Notifications',
              style: TextStyle(color: AppColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
          centerTitle: true,
          actions: [
            TextButton(
              onPressed: _markAll,
              child: const Text('Read all',
                  style: TextStyle(
                      color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        body: AsyncView<NotificationFeed>(
          key: ValueKey(_future),
          load: () => _future,
          loadingLabel: 'Loading notifications',
          isEmpty: (feed) => feed.items.isEmpty,
          emptyBuilder: (context) => const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(CupertinoIcons.bell_slash, color: AppColors.muted, size: 40),
                SizedBox(height: 14),
                Text('You are all caught up.',
                    style: TextStyle(color: AppColors.muted, fontSize: 14)),
                SizedBox(height: 8),
                Text('Prayer and adhkar reminders will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4)),
              ]),
            ),
          ),
          builder: (context, feed, refresh) {
            final unread = feed.items.where((item) => !item.read && !_readLocally.contains(item.id)).length;
            return RefreshIndicator(
              color: AppColors.forest,
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                children: [
                  Text(unread == 0 ? 'You are all caught up.' : '$unread updates for you',
                      style: const TextStyle(color: AppColors.muted, fontSize: 14)),
                  const SizedBox(height: 20),
                  ...feed.items.map((notification) => _NoticeTile(
                        notification: notification,
                        unread: !notification.read && !_readLocally.contains(notification.id),
                        onTap: () => _open(notification),
                      )),
                ],
              ),
            );
          },
        ),
      );
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({required this.notification, required this.unread, required this.onTap});

  final AppNotification notification;
  final bool unread;
  final VoidCallback onTap;

  IconData get _icon {
    switch (notification.type) {
      case 'prayer':
        return CupertinoIcons.sun_max;
      case 'adhkar':
        return CupertinoIcons.sun_max;
      case 'security':
        return CupertinoIcons.lock;
      case 'welcome':
        return CupertinoIcons.sparkles;
      default:
        return CupertinoIcons.bell;
    }
  }

  Color get _color {
    switch (notification.type) {
      case 'prayer':
        return AppColors.coral;
      case 'adhkar':
        return AppColors.gold;
      default:
        return AppColors.forest;
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Material(
          color: unread ? AppColors.surface : const Color(0xFFF3F1EB),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 43,
                  height: 43,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: _color.withValues(alpha: .13), borderRadius: BorderRadius.circular(14)),
                  child: Icon(_icon, color: _color, size: 21),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(notification.title,
                        style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 14,
                            fontWeight: unread ? FontWeight.w800 : FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(notification.body,
                        style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.35)),
                    const SizedBox(height: 5),
                    Text(Formats.relative(notification.createdAt),
                        style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
                  ]),
                ),
                if (unread)
                  Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(color: AppColors.coral, shape: BoxShape.circle)),
              ]),
            ),
          ),
        ),
      );
}
