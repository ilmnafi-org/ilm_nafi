import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/local_data.dart';
import '../core/reminders.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';

/// Toggles and times for local notifications (adhan, adhkar, hadith…).
class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key});

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  bool _requested = false;

  static const _items = <_ReminderItem>[
    _ReminderItem('prayer_alerts', 'Prayer alerts', 'At each prayer time', '05:00', true),
    _ReminderItem('adhkar_morning', 'Morning adhkar', 'Start the day with remembrance', '06:30', true),
    _ReminderItem('adhkar_evening', 'Evening adhkar', 'Before the day closes', '18:30', true),
    _ReminderItem('hadith_daily', 'Daily hadith', 'One narration each morning', '08:00', true),
    _ReminderItem('sunnah_fast', 'Sunnah fasting', 'Monday and Thursday reminder', '20:00', true),
    _ReminderItem('scholarships', 'Scholarship watch', 'Saved deadlines and new funding', '09:00', true),
  ];

  Future<void> _toggle(String key, bool value) async {
    if (value && !_requested) {
      _requested = true;
      final granted = await RemindersService.instance.requestPermission();
      if (!granted && mounted) {
        showSnack(context, 'Notifications are off in system settings.');
      }
    }
    LocalData.instance.setReminder(key, enabled: value);
    await RemindersService.instance.syncFromPrefs();
    if (mounted) setState(() {});
  }

  Future<void> _pickTime(String key, String current) async {
    final parts = current.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts.first) ?? 6,
        minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
      ),
    );
    if (picked == null) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    LocalData.instance.setReminder(key, time: value);
    if (LocalData.instance.reminderEnabled(key)) {
      await RemindersService.instance.syncFromPrefs();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          final data = LocalData.instance;
          return Scaffold(
            backgroundColor: AppColors.cream,
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                children: [
                  Row(children: [
                    CircleIconButton(
                        icon: CupertinoIcons.chevron_left,
                        onTap: () => Navigator.pop(context)),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Text('Reminders',
                          style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  const Text(
                    'Reminders run on this device. Prayer alerts are scheduled from the times calculated by the Ilm Nafi API.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.45),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(children: [
                      for (var i = 0; i < _items.length; i++) ...[
                        if (i > 0) const Divider(height: 1, color: AppColors.line),
                        _ReminderTile(
                          item: _items[i],
                          enabled: data.reminderEnabled(_items[i].key),
                          time: data.reminderTime(_items[i].key, _items[i].defaultTime),
                          onToggle: (value) => _toggle(_items[i].key, value),
                          onTime: () => _pickTime(
                            _items[i].key,
                            data.reminderTime(_items[i].key, _items[i].defaultTime),
                          ),
                        ),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 16),
                  const EmptyHint(
                    message:
                        'Android may delay reminders slightly to save battery. Keep Ilm Nafi allowed to run in the background for reliable alerts.',
                    icon: CupertinoIcons.info_circle,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final granted = await RemindersService.instance.requestPermission();
                      if (!context.mounted) return;
                      showSnack(context,
                          granted ? 'Notifications are enabled.' : 'Notifications were not enabled.');
                    },
                    icon: const Icon(CupertinoIcons.bell, size: 18),
                    label: const Text('Allow notifications'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.forest,
                      side: const BorderSide(color: AppColors.line),
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _ReminderItem {
  const _ReminderItem(
      this.key, this.title, this.subtitle, this.defaultTime, this.usesTime);

  final String key;
  final String title;
  final String subtitle;
  final String defaultTime;
  final bool usesTime;
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.item,
    required this.enabled,
    required this.time,
    required this.onToggle,
    required this.onTime,
  });

  final _ReminderItem item;
  final bool enabled;
  final String time;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTime;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title,
                  style: const TextStyle(
                      color: AppColors.ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(item.subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              if (enabled)
                InkWell(
                  onTap: onTime,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 5, bottom: 2),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(CupertinoIcons.clock, size: 12, color: AppColors.forest),
                      const SizedBox(width: 4),
                      Text(time,
                          style: const TextStyle(
                              color: AppColors.forest,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ),
            ]),
          ),
          Switch.adaptive(
            value: enabled,
            onChanged: onToggle,
            activeThumbColor: AppColors.forest,
          ),
        ]),
      );
}
