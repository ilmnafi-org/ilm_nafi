import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/session.dart';
import '../models/models.dart';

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

  Future<PrayerTimes> _clientTimes(
    PrayerSettings prayer,
    String timezone, {
    String? date,
  }) =>
      times(
        latitude: prayer.latitude,
        longitude: prayer.longitude,
        timezone: timezone,
        date: date,
        method: prayer.method,
        asr: prayer.asr,
        highLat: prayer.highLatitude,
        elevation: prayer.elevation,
        imsakOffset: prayer.imsakOffset,
      );

  static String _dateFor(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  /// Today's prayer times using the saved settings. Falls back to computing
  /// them client-side if `/prayer/today` is unavailable, and resolves the next
  /// prayer to tomorrow's Fajr once today's Isha has passed.
  Future<PrayerTimes> todayResolved() async {
    final settings = SessionController.instance.settings;
    final prayer = settings.prayer;
    if (prayer == null || !prayer.hasLocation) {
      throw const ApiException(
        statusCode: 400,
        code: 'PRAYER_SETTINGS_REQUIRED',
        message: 'Set your location first to see prayer times.',
      );
    }
    final timezone = settings.hasTimezone ? settings.timezone! : 'UTC';

    PrayerTimes result;
    try {
      if (settings.hasTimezone) {
        result = await today();
      } else {
        result = await _clientTimes(prayer, timezone);
      }
    } on ApiException catch (error) {
      if (error.isAuthFailure) rethrow;
      result = await _clientTimes(prayer, timezone);
    }

    if (result.next != null) return result;

    // After Isha: tomorrow's Fajr is the next prayer.
    try {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final nextDay = await _clientTimes(prayer, timezone, date: _dateFor(tomorrow));
      final next = nextDay.next;
      if (next != null) {
        return PrayerTimes(
          date: result.date,
          timezone: result.timezone,
          method: result.method,
          asr: result.asr,
          times: result.times,
          next: next,
        );
      }
    } catch (_) {
      // Keep today's data if tomorrow cannot be fetched.
    }
    return result;
  }

  /// Convenience for the home screen: returns null when location is not set
  /// or the network/computation failed, so the card can show a retry state.
  Future<PrayerTimes?> todayOrFallback() async {
    try {
      return await todayResolved();
    } catch (_) {
      return null;
    }
  }
}
