import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../i18n/app_language.dart';
import '../theme/app_colors.dart';
import '../widgets/content_widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _notifications = true;
  bool _darkMode = false;
  bool _downloadAudio = false;

  Future<void> _changeLanguage(AppLanguageOption language) async {
    Navigator.pop(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AppColors.forest),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 850));
    AppLanguage.set(language.locale);
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.strings.languageUpdated + ' - ' + language.nativeName),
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
              Text(
                context.strings.language,
                style: const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose the language for the Ilm Nafi interface.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              ...AppLanguage.supported.map(
                (language) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    language.code == selected ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.globe,
                    color: language.code == selected ? AppColors.forest : AppColors.muted,
                  ),
                  title: Text(language.nativeName, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)),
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

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final selectedLanguage = AppLanguage.optionFor(AppLanguage.current.value);

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
          children: [
            Row(
              children: [
                CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                Text(strings.settings, style: const TextStyle(color: AppColors.ink, fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -.5)),
              ],
            ),
            const SizedBox(height: 27),
            SettingsGroupLabel(strings.account),
            SettingsTile(icon: CupertinoIcons.person, title: strings.personalDetails, subtitle: 'Amina Yusuf', onTap: () {}),
            SettingsTile(icon: CupertinoIcons.lock, title: strings.privacySecurity, subtitle: 'Password and account access', onTap: () {}),
            const SizedBox(height: 22),
            SettingsGroupLabel(strings.preferences),
            SettingsSwitch(icon: CupertinoIcons.bell, title: strings.notifications, subtitle: 'Keep your daily rhythm visible', value: _notifications, onChanged: (value) => setState(() => _notifications = value)),
            SettingsSwitch(icon: CupertinoIcons.moon, title: strings.darkMode, subtitle: 'Coming soon', value: _darkMode, onChanged: (value) => setState(() => _darkMode = value)),
            SettingsTile(icon: CupertinoIcons.globe, title: strings.language, subtitle: selectedLanguage.nativeName, onTap: _showLanguagePicker),
            const SizedBox(height: 22),
            SettingsGroupLabel(strings.quranAudio),
            SettingsSwitch(icon: CupertinoIcons.arrow_down_circle, title: strings.downloadAudio, subtitle: 'Save recitations for offline listening', value: _downloadAudio, onChanged: (value) => setState(() => _downloadAudio = value)),
            SettingsTile(icon: CupertinoIcons.waveform, title: strings.defaultReciter, subtitle: 'Abdul Basit', onTap: () {}),
            const SizedBox(height: 22),
            SettingsGroupLabel(strings.about),
            SettingsTile(icon: CupertinoIcons.info, title: strings.aboutIlmNafi, subtitle: 'Version 1.0.0', onTap: () {}),
            SettingsTile(icon: CupertinoIcons.doc_text, title: strings.termsPrivacy, subtitle: 'Read our policies', onTap: () {}),
          ],
        ),
      ),
    );
  }
}

class SettingsGroupLabel extends StatelessWidget {
  final String label;
  const SettingsGroupLabel(this.label, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(label, style: const TextStyle(color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
      );
}

class SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const SettingsTile({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});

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
  const SettingsSwitch({super.key, required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: AppColors.forest),
        title: Text(title, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        trailing: Switch.adaptive(value: value, onChanged: onChanged, activeColor: AppColors.forest),
      );
}
