import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_config.dart';
import '../core/api_exception.dart';
import '../core/app_data.dart';
import '../core/session.dart';
import '../i18n/app_language.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';
import 'edit_profile_page.dart';
import 'prayer_settings_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _busy = false;

  Future<void> _changeLanguage(AppLanguageOption language) async {
    Navigator.pop(context);
    AppLanguage.set(language.locale);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${context.strings.languageUpdated} - ${language.nativeName}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    setState(() {});
  }

  void _showLanguagePicker() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) {
        final selected = AppLanguage.optionFor(AppLanguage.current.value).code;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            children: [
              Text(context.strings.language,
                  style: const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Choose the language for the Ilm Nafi interface.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 12),
              ...AppLanguage.supported.map(
                (language) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    language.code == selected ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.globe,
                    color: language.code == selected ? AppColors.forest : AppColors.muted,
                  ),
                  title: Text(language.nativeName,
                      style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)),
                  subtitle: Text(language.name, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  onTap: () => _changeLanguage(language),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _changeTimezone() async {
    final current = SessionController.instance.settings.timezone ?? AppData.guessTimezone();
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: .7,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            children: [
              const Text('Timezone',
                  style: TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('Prayer and adhkar reminders are calculated in this timezone.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 10),
              ...AppData.timezones.map((zone) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(zone, style: const TextStyle(color: AppColors.ink, fontSize: 14)),
                    trailing: zone == current
                        ? const Icon(CupertinoIcons.check_mark_circled_solid, color: AppColors.forest)
                        : null,
                    onTap: () => Navigator.pop(context, zone),
                  )),
            ],
          ),
        ),
      ),
    );
    if (selected == null || selected == current) return;
    await _saveSettings({'timezone': selected}, 'Timezone updated.');
  }

  Future<void> _toggleExplicitFilter(bool value) async {
    await _saveSettings({'explicit_content_filter': value}, 'Preference saved.');
  }

  Future<void> _saveSettings(Map<String, dynamic> patch, String message) async {
    setState(() => _busy = true);
    try {
      await SessionController.instance.updateSettings(patch);
      if (!mounted) return;
      showSnack(context, message);
    } on ApiException catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = SessionController.instance.user?.email;
    if (email == null) return;
    setState(() => _busy = true);
    try {
      await SessionController.instance.requestPasswordReset(email);
      if (!mounted) return;
      showSnack(context, 'A password reset link has been sent to $email.');
    } on ApiException catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showSessions() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .6,
        builder: (context, controller) => AsyncView<List<AccountSession>>(
          load: SessionController.instance.sessions,
          loadingLabel: 'Loading sessions',
          builder: (context, sessions, refresh) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text('Active sessions',
                  style: TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('Each sign-in creates a session. Signing out ends this one.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 12),
              ...sessions.map((session) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(session.current ? CupertinoIcons.device_phone_portrait : CupertinoIcons.device_laptop,
                        color: AppColors.forest),
                    title: Text('${session.deviceName} · ${session.deviceType}',
                        style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text(
                      '${session.ipAddress.isEmpty ? 'Unknown IP' : session.ipAddress} · '
                      'expires ${session.expiresAt == null ? '—' : _shortDate(session.expiresAt!)}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
                    ),
                    trailing: session.current
                        ? const Text('This device',
                            style: TextStyle(color: AppColors.forest, fontSize: 10.5, fontWeight: FontWeight.w700))
                        : null,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  String _shortDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'This removes your profile, reading progress, bookmarks and settings. '
          'This action cannot be undone from the app.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete account', style: TextStyle(color: AppColors.coral)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await SessionController.instance.deleteAccount();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showErrorSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final selectedLanguage = AppLanguage.optionFor(AppLanguage.current.value);
    final session = SessionController.instance;

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        final settings = session.settings;
        return Scaffold(
          backgroundColor: AppColors.cream,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Row(children: [
                  CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 13),
                  Text(strings.settings,
                      style: const TextStyle(
                          color: AppColors.ink, fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -.5)),
                  const Spacer(),
                  if (_busy)
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                ]),
                const SizedBox(height: 24),
                SettingsGroupLabel(strings.account),
                SettingsTile(
                  icon: CupertinoIcons.person,
                  title: strings.personalDetails,
                  subtitle: session.user?.name ?? '—',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const EditProfilePage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.lock,
                  title: 'Password',
                  subtitle: 'Send a secure reset link by email',
                  onTap: _sendPasswordReset,
                ),
                SettingsTile(
                  icon: CupertinoIcons.device_phone_portrait,
                  title: 'Sessions & security',
                  subtitle: 'Devices signed in to your account',
                  onTap: _showSessions,
                ),
                const SizedBox(height: 22),
                SettingsGroupLabel(strings.preferences),
                SettingsTile(
                  icon: CupertinoIcons.globe,
                  title: strings.language,
                  subtitle: selectedLanguage.nativeName,
                  onTap: _showLanguagePicker,
                ),
                SettingsTile(
                  icon: CupertinoIcons.clock,
                  title: 'Timezone',
                  subtitle: settings.timezone ?? 'Not set',
                  onTap: _changeTimezone,
                ),
                SettingsSwitch(
                  icon: CupertinoIcons.eye_slash,
                  title: 'Explicit content filter',
                  subtitle: 'Block explicit text and AI responses',
                  value: settings.explicitContentFilter,
                  onChanged: _busy ? (_) {} : _toggleExplicitFilter,
                ),
                const SizedBox(height: 22),
                const SettingsGroupLabel('PRAYER'),
                SettingsTile(
                  icon: CupertinoIcons.location,
                  title: 'Location & calculation',
                  subtitle: settings.prayer == null
                      ? 'Set your city and calculation method'
                      : '${settings.prayer!.latitude.toStringAsFixed(2)}, '
                          '${settings.prayer!.longitude.toStringAsFixed(2)} · ${settings.prayer!.method}',
                  onTap: () async {
                    final changed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => const PrayerSettingsPage()),
                    );
                    if (changed == true) setState(() {});
                  },
                ),
                const SizedBox(height: 22),
                SettingsGroupLabel(strings.about),
                SettingsTile(
                  icon: CupertinoIcons.info,
                  title: strings.aboutIlmNafi,
                  subtitle: 'Version 1.0.0 · api.ilm-naafi.com',
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Ilm Nafi',
                    applicationVersion: '1.0.0',
                    applicationLegalese:
                        'Qur\'an text: QuranEnc.com. Hadith: Sunnah.com and HadeethEnc.com. '
                        'Content is shown verbatim with source credit.',
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.doc_text,
                  title: 'Terms & privacy',
                  subtitle: 'Open ilm-naafi.com',
                  onTap: () => launchUrl(Uri.parse(ApiConfig.webUrl)),
                ),
                const SizedBox(height: 26),
                OutlinedButton(
                  onPressed: () async {
                    await session.signOut();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.line),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Sign out'),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _busy ? null : _deleteAccount,
                  child: const Text('Delete account',
                      style: TextStyle(color: AppColors.coral, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class SettingsGroupLabel extends StatelessWidget {
  final String label;
  const SettingsGroupLabel(this.label, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(label,
            style: const TextStyle(
                color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
      );
}

class SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const SettingsTile({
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

class SettingsSwitch extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const SettingsSwitch({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: AppColors.forest),
        title: Text(title, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        trailing: Switch.adaptive(value: value, onChanged: onChanged, activeThumbColor: AppColors.forest),
      );
}
