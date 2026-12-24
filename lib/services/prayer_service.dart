import '../core/api_client.dart';
import '../models/models.dart';
import '../core/session.dart';

/// Prayer times, Ramadan timings and the saved prayer configuration.
class PrayerService {
  const PrayerService();

  ApiClient get _api => ApiClient.instance;

  Future<PrayerTimes> times({
    required double latitude,
    required double longitude,
    required String timezone,
    String? date,
    String method = 'MWL',
    String asr = 'standard',
    String highLat = 'middle_of_night',
    int elevation = 0,
    int imsakOffset = 0,
  }) async {
    final data = await _api.get('/prayer/times', query: {
      'lat': latitude,
      'lon': longitude,
      'tz': timezone,
      'date': date,
      'method': method,
      'asr': asr,
      'highLat': highLat,
      'elevation': elevation,
      'imsakOffset': imsakOffset,
    }, auth: false);
    return PrayerTimes.fromJson(data);
  }

  /// Uses the signed-in user's saved prayer settings and timezone.
  Future<PrayerTimes> today() async {
    final data = await _api.get('/prayer/today');
    return PrayerTimes.fromJson(data);
  }

  Future<RamadanTimes> ramadan({
    required double latitude,
    required double longitude,
    required String timezone,
    String? date,
  }) async {
    final data = await _api.get('/prayer/ramadan', query: {
      'lat': latitude,
      'lon': longitude,
      'tz': timezone,
      'date': date,
    }, auth: false);
    return RamadanTimes.fromJson(data);
  }

  /// Convenience for the home screen: resolved from saved settings when
  /// available, otherwise from the supplied fallback location.
  Future<PrayerTimes?> todayOrFallback() async {
    final settings = SessionController.instance.settings;
    final prayer = settings.prayer;
    try {
      if (prayer != null && prayer.hasLocation && settings.hasTimezone) {
        return await today();
      }
      if (prayer != null && prayer.hasLocation) {
        return await times(
          latitude: prayer.latitude,
          longitude: prayer.longitude,
          timezone: settings.timezone ?? 'UTC',
          method: prayer.method,
          asr: prayer.asr,
          highLat: prayer.highLatitude,
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
