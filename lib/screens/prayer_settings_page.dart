import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../core/api_exception.dart';
import '../core/app_data.dart';
import '../core/session.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';

/// Location, calculation method and alert preferences.
///
/// The API refuses to compute prayer times without an IANA timezone, and it
/// refuses to fire alerts if the timezone would be wrong, so this form always
/// sends both coordinates and a zone.
/// Opens the prayer settings form as a draggable bottom panel.
Future<bool?> showPrayerSettingsSheet(BuildContext context) =>
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PrayerSettingsPage(asSheet: true),
    );

class PrayerSettingsPage extends StatefulWidget {
  const PrayerSettingsPage({super.key, this.asSheet = false});

  final bool asSheet;

  @override
  State<PrayerSettingsPage> createState() => _PrayerSettingsPageState();
}

class _PrayerSettingsPageState extends State<PrayerSettingsPage> {
  final _lat = TextEditingController();
  final _lon = TextEditingController();
  String _timezone = 'Africa/Lagos';
  String _method = 'MWL';
  String _asr = 'standard';
  String _highLat = 'middle_of_night';
  int _elevation = 0;
  int _imsakOffset = 0;
  bool _alertsEnabled = true;
  int _alertsBefore = 30;
  bool _saving = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    final settings = SessionController.instance.settings;
    final prayer = settings.prayer;
    if (prayer != null && prayer.hasLocation) {
      _lat.text = prayer.latitude.toStringAsFixed(4);
      _lon.text = prayer.longitude.toStringAsFixed(4);
      _method = prayer.method;
      _asr = prayer.asr;
      _highLat = prayer.highLatitude;
      _elevation = prayer.elevation;
      _imsakOffset = prayer.imsakOffset;
      _alertsEnabled = prayer.alerts.enabled;
      _alertsBefore = prayer.alerts.beforeMinutes;
    }
    _timezone = settings.timezone ?? AppData.guessTimezone();
    if (!AppData.timezones.contains(_timezone)) {
      _timezone = AppData.guessTimezone();
    }
  }

  @override
  void dispose() {
    _lat.dispose();
    _lon.dispose();
    super.dispose();
  }

  void _applyCity(CityPreset city) {
    setState(() {
      _lat.text = city.latitude.toStringAsFixed(4);
      _lon.text = city.longitude.toStringAsFixed(4);
      _timezone = city.timezone;
    });
  }

  Future<void> _useDeviceLocation() async {
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        showSnack(context, 'Location permission is off. Pick a city instead.');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      if (!mounted) return;
      setState(() {
        _lat.text = position.latitude.toStringAsFixed(4);
        _lon.text = position.longitude.toStringAsFixed(4);
        _timezone = AppData.guessTimezone();
      });
      showSnack(context, 'Location updated. Check the timezone before saving.');
    } catch (_) {
      if (!mounted) return;
      showSnack(context, 'Could not read your location. Pick a city instead.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    final latitude = double.tryParse(_lat.text.trim());
    final longitude = double.tryParse(_lon.text.trim());
    if (latitude == null || longitude == null) {
      showSnack(context, 'Enter valid coordinates or choose a city.');
      return;
    }
    if (latitude.abs() > 90 || longitude.abs() > 180) {
      showSnack(context, 'Those coordinates look out of range.');
      return;
    }
    setState(() => _saving = true);
    try {
      await SessionController.instance.savePrayerSettings(
        latitude: latitude,
        longitude: longitude,
        timezone: _timezone,
        method: _method,
        asr: _asr,
        highLatitude: _highLat,
        elevation: _elevation,
        imsakOffset: _imsakOffset,
        alertsEnabled: _alertsEnabled,
        alertsBeforeMinutes: _alertsBefore,
      );
      if (!mounted) return;
      showSnack(context, 'Prayer settings saved.');
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showErrorSnack(context, error);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, 'Could not save prayer settings.');
    }
  }

  Widget _form() => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            const _GroupLabel('LOCATION'),
            _Card(
              children: [
                OutlinedButton.icon(
                  onPressed: _locating ? null : _useDeviceLocation,
                  icon: _locating
                      ? const SizedBox(
                          width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(CupertinoIcons.location, size: 18),
                  label: Text(_locating ? 'Locating…' : 'Use my current location'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.forest,
                    side: const BorderSide(color: AppColors.line),
                  ),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _lat,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: const InputDecoration(labelText: 'Latitude'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _lon,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: const InputDecoration(labelText: 'Longitude'),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _timezone,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Timezone'),
                  items: AppData.timezones
                      .map((zone) => DropdownMenuItem(value: zone, child: Text(zone)))
                      .toList(),
                  onChanged: (value) => setState(() => _timezone = value ?? _timezone),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Alerts use this timezone. Confirm it matches the place you actually pray in.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _GroupLabel('QUICK CITY'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppData.cities
                  .take(10)
                  .map((city) => ActionChip(
                        label: Text(city.name),
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.line),
                        labelStyle: const TextStyle(color: AppColors.ink, fontSize: 12),
                        onPressed: () => _applyCity(city),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 22),
            const _GroupLabel('CALCULATION'),
            _Card(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _method,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Method'),
                  items: AppData.prayerMethods.entries
                      .map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value)))
                      .toList(),
                  onChanged: (value) => setState(() => _method = value ?? _method),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _asr,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Asr school'),
                  items: AppData.asrSchools.entries
                      .map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value)))
                      .toList(),
                  onChanged: (value) => setState(() => _asr = value ?? _asr),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _highLat,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'High latitude rule'),
                  items: AppData.highLatitudeRules.entries
                      .map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value)))
                      .toList(),
                  onChanged: (value) => setState(() => _highLat = value ?? _highLat),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const _GroupLabel('ADHAN ALERTS'),
            _Card(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _alertsEnabled,
                  activeThumbColor: AppColors.forest,
                  title: const Text('Prayer alerts',
                      style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Reminders land in your notification inbox before each prayer and at the adhan',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  onChanged: (value) => setState(() => _alertsEnabled = value),
                ),
                if (_alertsEnabled) ...[
                  const SizedBox(height: 6),
                  Text('Remind me $_alertsBefore minutes before',
                      style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)),
                  Slider(
                    value: _alertsBefore.toDouble(),
                    min: 5,
                    max: 120,
                    divisions: 23,
                    activeColor: AppColors.forest,
                    label: '$_alertsBefore min',
                    onChanged: (value) => setState(() => _alertsBefore = value.round()),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Save prayer settings'),
              ),
            ),
          ],
        );

  @override
  Widget build(BuildContext context) {
    if (!widget.asSheet) {
      return Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cream,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink),
          ),
          title: const Text('Prayer settings',
              style: TextStyle(color: AppColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
          centerTitle: true,
        ),
        body: _form(),
      );
    }
    final media = MediaQuery.of(context);
    final available = media.size.height - media.viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: available * .92,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD8CCB4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 10, 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Prayer settings',
                          style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 19,
                              fontWeight: FontWeight.w800)),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(CupertinoIcons.xmark, color: AppColors.ink),
                    ),
                  ],
                ),
              ),
              Expanded(child: _form()),
              const SafeArea(top: false, child: SizedBox(height: 4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text,
            style: const TextStyle(
                color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
      );
}
