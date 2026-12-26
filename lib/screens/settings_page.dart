import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_config.dart';
import '../core/api_exception.dart';
import '../core/app_data.dart';
import '../core/app_lock.dart';
import '../core/local_data.dart';
import '../core/share_utils.dart';
import '../core/session.dart';
import '../i18n/app_language.dart';
import '../models/models.dart';
import '../services/quran_audio.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';
import '../widgets/player_widgets.dart';
import '../widgets/reader_settings.dart';
import 'adhkar_page.dart';
import 'dua_page.dart';
import 'edit_profile_page.dart';
import 'hadith_page.dart';
import 'khatm_page.dart';
import 'library_page.dart';
import 'notifications_page.dart';
import 'onboarding_page.dart';
import 'prayer_settings_page.dart';
import 'prayer_tools.dart';
import 'quran_index_page.dart';
import 'quran_playlists_page.dart';
import 'reading_plan_page.dart';
import 'reminders_page.dart';
import 'salah_page.dart';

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

  Future<void> _openPrayerSettings() async {
    final changed = await showPrayerSettingsSheet(context);
    if (changed == true && mounted) setState(() {});
  }

  Future<void> _togglePrayerAlerts(bool value) async {
    final session = SessionController.instance;
    final prayer = session.settings.prayer;
    if (prayer == null || !prayer.hasLocation) {
      await _openPrayerSettings();
      return;
    }
    setState(() => _busy = true);
    try {
      await session.savePrayerSettings(
        latitude: prayer.latitude,
        longitude: prayer.longitude,
        timezone: session.settings.timezone ?? AppData.guessTimezone(),
        method: prayer.method,
        asr: prayer.asr,
        highLatitude: prayer.highLatitude,
        elevation: prayer.elevation,
        imsakOffset: prayer.imsakOffset,
        alertsEnabled: value,
        alertsBeforeMinutes: prayer.alerts.beforeMinutes,
      );
      if (!mounted) return;
      showSnack(context, value ? 'Prayer alerts are on.' : 'Prayer alerts are off.');
    } on ApiException catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseTranslationLanguage() async {
    final options = const {
      'en': 'English',
      'fr': 'French',
      'ha': 'Hausa',
      'yo': 'Yoruba',
      'ar': 'Arabic',
    };
    final current = LocalData.instance.preferredTranslationLanguage ?? 'en';
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Qur\'an translation'),
        children: options.entries
            .map((entry) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, entry.key),
                  child: Row(children: [
                    Expanded(child: Text(entry.value)),
                    if (entry.key == current)
                      const Icon(CupertinoIcons.check_mark, color: AppColors.forest, size: 18),
                  ]),
                ))
            .toList(),
      ),
    );
    if (selected == null) return;
    LocalData.instance.preferredTranslationLanguage = selected;
    LocalData.instance.preferredSourceKey = null;
    if (mounted) {
      setState(() {});
      showSnack(context, 'Translation language set to ${options[selected]}.');
    }
  }

  Future<String?> _askPin({bool confirm = false}) async {
    final first = TextEditingController();
    final second = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(confirm ? 'Set an app PIN' : 'Enter your PIN'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: first,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 8,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'PIN (4–8 digits)', counterText: ''),
          ),
          if (confirm) ...[
            const SizedBox(height: 8),
            TextField(
              controller: second,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: const InputDecoration(labelText: 'Confirm PIN', counterText: ''),
            ),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final value = first.text.trim();
              if (value.length < 4) return;
              if (confirm && value != second.text.trim()) return;
              Navigator.pop(context, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    first.dispose();
    second.dispose();
    return pin;
  }

  Future<void> _toggleAppLock(bool value) async {
    if (value) {
      final pin = await _askPin(confirm: true);
      if (pin == null) return;
      await AppLockService.savePin(pin);
      LocalData.instance.appLockEnabled = true;
      if (mounted) {
        setState(() {});
        showSnack(context, 'App lock enabled. You will need this PIN or biometrics next time.');
      }
      return;
    }
    final verified = await AppLockService.instance.authenticate(reason: 'Turn off app lock');
    if (verified) {
      LocalData.instance.appLockEnabled = false;
      await AppLockService.clearPin();
      if (mounted) setState(() {});
      return;
    }
    final pin = await _askPin();
    if (pin == null) return;
    final ok = await AppLockService.verifyPin(pin);
    if (!ok) {
      if (mounted) showSnack(context, 'That PIN did not match.');
      return;
    }
    LocalData.instance.appLockEnabled = false;
    await AppLockService.clearPin();
    if (mounted) setState(() {});
  }

  Future<void> _exportData() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export your data'),
        content: const Text(
          'A JSON copy of your on-device data — bookmarks, notes, reading plan, prayer log, '
          'playlists, reminders and preferences — will be shared through the system sheet.',
          style: TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await shareText(LocalData.instance.exportJson(),
                  subject: 'Ilm Nafi data export');
            },
            child: const Text('Export'),
          ),
        ],
      ),
    );
  }

  void _openAppearance() {
    showReaderSettings(context);
  }

  void _showSources() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Data sources & credits'),
        content: const SingleChildScrollView(
          child: Text(
            'Qur\'an text and translations: QuranEnc.com.\n\n'
            'Hadith text: Sunnah.com and HadeethEnc.com.\n\n'
            'Recitations: Quran Foundation and MP3Quran.net, streamed through '
            'the Ilm Nafi audio service.\n\n'
            'Published works are shown verbatim with their source credit. '
            'Ilm Nafi does not translate, summarise or paraphrase them.',
            style: TextStyle(color: AppColors.ink, fontSize: 13, height: 1.5),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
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
                SettingsTile(
                  icon: CupertinoIcons.textformat_size,
                  title: 'Reading appearance',
                  subtitle:
                      '${readerThemes[LocalData.instance.readerTheme] ?? 'Warm paper'} · text size',
                  onTap: _openAppearance,
                ),
                SettingsTile(
                  icon: CupertinoIcons.text_bubble,
                  title: 'Qur\'an translation',
                  subtitle: const {'en': 'English', 'fr': 'French', 'ha': 'Hausa', 'yo': 'Yoruba', 'ar': 'Arabic'}[
                          LocalData.instance.preferredTranslationLanguage ?? 'en'] ??
                      'English',
                  onTap: _chooseTranslationLanguage,
                ),
                SettingsTile(
                  icon: CupertinoIcons.mic,
                  title: 'Default reciter',
                  subtitle: QuranAudioController.shared.reciter.name,
                  onTap: () async {
                    await showReciterPicker(context);
                    if (mounted) setState(() {});
                  },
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
                  onTap: _openPrayerSettings,
                ),
                SettingsSwitch(
                  icon: CupertinoIcons.bell,
                  title: 'Prayer alerts',
                  subtitle: settings.prayer == null
                      ? 'Set your location first'
                      : settings.prayer!.alerts.enabled
                          ? 'On · ${settings.prayer!.alerts.beforeMinutes} min before each prayer'
                          : 'Off',
                  value: settings.prayer?.alerts.enabled ?? false,
                  onChanged: _busy ? (_) {} : _togglePrayerAlerts,
                ),
                SettingsTile(
                  icon: CupertinoIcons.sun_max,
                  title: "Today's prayer times",
                  subtitle: 'Next prayer, Qibla and Ramadan timings',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SalahPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.calendar,
                  title: 'Monthly timetable',
                  subtitle: 'Fajr to Isha for the whole month',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MonthlyPrayerPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.check_mark_circled,
                  title: 'Prayer log',
                  subtitle: 'Mark and track each salah',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PrayerLogPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.location,
                  title: 'Saved locations',
                  subtitle: 'Switch between the cities you pray in',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SavedLocationsPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.moon_stars,
                  title: 'Ramadan calendar',
                  subtitle: 'Suhoor, iftar and fasting tracker',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RamadanPage()),
                  ),
                ),
                const SizedBox(height: 22),
                const SettingsGroupLabel('CONTENT & PRACTICE'),
                SettingsTile(
                  icon: CupertinoIcons.book,
                  title: 'Qur\'an khatm plan',
                  subtitle: 'Set a target and track your pages',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const KhatmPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.sun_max,
                  title: 'Daily adhkar',
                  subtitle: 'Morning, evening and post-salah remembrance',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AdhkarPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.book_circle,
                  title: 'Hadith library',
                  subtitle: 'Browse collections and search narrations',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const HadithPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.hand_thumbsup,
                  title: 'Du\'a collection',
                  subtitle: 'Sourced supplications for everyday moments',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DuaPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.bell,
                  title: 'Notifications',
                  subtitle: 'Prayer, adhkar and account updates',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const NotificationsPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.folder,
                  title: 'My library',
                  subtitle: 'Saved hadith, du\'a, scholarships and notes',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LibraryPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.square_grid_2x2,
                  title: 'Qur\'an index',
                  subtitle: 'Browse by juz\', hizb or mushaf page',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const QuranIndexPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.music_albums,
                  title: 'Playlists',
                  subtitle: 'Queue surahs for continuous recitation',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const QuranPlaylistsPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.book_circle,
                  title: 'Reading plan',
                  subtitle:
                      '${LocalData.instance.dailyVerseGoal} verses a day · ${LocalData.instance.readingStreak} day streak',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ReadingPlanPage()),
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.bell,
                  title: 'Reminders',
                  subtitle: 'Adhkar, hadith, prayer and scholarship alerts',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RemindersPage()),
                  ),
                ),
                const SizedBox(height: 22),
                const SettingsGroupLabel('SECURITY & DATA'),
                SettingsSwitch(
                  icon: CupertinoIcons.lock,
                  title: 'App lock',
                  subtitle: 'Require biometrics or a PIN to open Ilm Nafi',
                  value: LocalData.instance.appLockEnabled,
                  onChanged: _busy ? (_) {} : _toggleAppLock,
                ),
                SettingsSwitch(
                  icon: CupertinoIcons.arrow_down_circle,
                  title: 'Offline cache',
                  subtitle: 'Keep the last surah and prayer times available offline',
                  value: LocalData.instance.offlineCacheEnabled,
                  onChanged: (value) {
                    LocalData.instance.offlineCacheEnabled = value;
                    setState(() {});
                  },
                ),
                SettingsTile(
                  icon: CupertinoIcons.trash,
                  title: 'Clear offline cache',
                  subtitle: 'Remove cached surah text and prayer times',
                  onTap: () {
                    LocalData.instance.clearCache();
                    showSnack(context, 'Offline cache cleared.');
                  },
                ),
                SettingsTile(
                  icon: CupertinoIcons.arrow_up_doc,
                  title: 'Export my data',
                  subtitle: 'Download your bookmarks, notes and logs as JSON',
                  onTap: _exportData,
                ),
                const SizedBox(height: 22),
                SettingsGroupLabel(strings.about),
                SettingsTile(
                  icon: CupertinoIcons.info,
                  title: strings.aboutIlmNafi,
                  subtitle: 'Version 1.1.0 · api.ilm-naafi.com',
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Ilm Nafi',
                    applicationVersion: '1.1.0',
                    applicationLegalese:
                        'Qur\'an text: QuranEnc.com. Hadith: Sunnah.com and HadeethEnc.com. '
                        'Content is shown verbatim with source credit.',
                  ),
                ),
                SettingsTile(
                  icon: CupertinoIcons.check_mark_circled,
                  title: 'Data sources & credits',
                  subtitle: 'Who provides the text and recitations',
                  onTap: _showSources,
                ),
                SettingsTile(
                  icon: CupertinoIcons.doc_text,
                  title: 'Terms & privacy',
                  subtitle: 'Open ilm-naafi.com',
                  onTap: () => launchUrl(Uri.parse(ApiConfig.webUrl)),
                ),
                SettingsTile(
                  icon: CupertinoIcons.sparkles,
                  title: 'Setup guide',
                  subtitle: 'Prayer, language, reminders and reciter',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OnboardingPage()),
                  ),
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
