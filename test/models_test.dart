import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_nafi/models/models.dart';
import 'package:ilm_nafi/services/quran_service.dart';

void main() {
  group('QuranReciter', () {
    test('builds everyayah.com URLs with three-digit surah and ayah', () {
      const reciter = QuranReciter(
        id: 'alafasy',
        name: 'Mishary Rashid Alafasy',
        arabicName: 'مشاري راشد العفاسي',
        style: 'Murattal',
        directory: 'Alafasy_128kbps',
      );

      expect(reciter.ayahUrl(1, 1), 'https://everyayah.com/data/Alafasy_128kbps/001001.mp3');
      expect(reciter.ayahUrl(112, 4), 'https://everyayah.com/data/Alafasy_128kbps/112004.mp3');
      expect(reciter.ayahUrl(114, 6), 'https://everyayah.com/data/Alafasy_128kbps/114006.mp3');
    });

    test('honours an API supplied base URL', () {
      const reciter = QuranReciter(
        id: 'api-1',
        name: 'Custom',
        arabicName: '',
        style: 'Recitation',
        directory: 'ignored',
        baseUrl: 'https://cdn.example.com/audio',
      );

      expect(reciter.ayahUrl(2, 255), 'https://cdn.example.com/audio/002255.mp3');
    });

    test('curated fallbacks are unique and fully described', () {
      final reciters = QuranService.fallbackReciters;
      expect(reciters.length, greaterThanOrEqualTo(5));
      expect(reciters.map((item) => item.id).toSet().length, reciters.length);
      for (final reciter in reciters) {
        expect(reciter.name, isNotEmpty);
        expect(reciter.directory, isNotEmpty);
        expect(reciter.ayahUrl(1, 1), contains('everyayah.com/data/${reciter.directory}/'));
      }
    });
  });

  group('UserSettings', () {
    test('round-trips prayer settings through JSON', () {
      const original = UserSettings(
        timezone: 'Africa/Lagos',
        explicitContentFilter: false,
        prayer: PrayerSettings(
          latitude: 6.5244,
          longitude: 3.3792,
          method: 'MWL',
          asr: 'hanafi',
          highLatitude: 'angle_based',
          elevation: 12,
          imsakOffset: -3,
          alerts: PrayerAlerts(enabled: false, beforeMinutes: 45),
        ),
      );

      final restored = UserSettings.fromJson(original.toJson());
      expect(restored.timezone, 'Africa/Lagos');
      expect(restored.explicitContentFilter, isFalse);
      expect(restored.hasPrayerLocation, isTrue);
      expect(restored.prayer!.latitude, closeTo(6.5244, 1e-9));
      expect(restored.prayer!.asr, 'hanafi');
      expect(restored.prayer!.highLatitude, 'angle_based');
      expect(restored.prayer!.elevation, 12);
      expect(restored.prayer!.imsakOffset, -3);
      expect(restored.prayer!.alerts.enabled, isFalse);
      expect(restored.prayer!.alerts.beforeMinutes, 45);
    });

    test('treats missing or zero coordinates as unconfigured', () {
      const empty = PrayerSettings(latitude: 0, longitude: 0);
      expect(empty.hasLocation, isFalse);
      expect(const UserSettings().hasPrayerLocation, isFalse);
      expect(const UserSettings(prayer: empty).hasPrayerLocation, isFalse);
    });
  });

  group('PrayerTimes', () {
    test('parses times and the next prayer', () {
      final times = PrayerTimes.fromJson({
        'date': '2026-12-25',
        'timezone': 'Africa/Lagos',
        'method': 'MWL',
        'asr': 'standard',
        'times': {
          'fajr': {'utc': '2026-12-25T04:30:00Z', 'local': '05:30'},
          'asr': {'utc': '2026-12-25T15:05:00Z', 'local': '16:05'},
        },
        'next': {'name': 'asr', 'at': '2026-12-25T15:05:00Z', 'local': '16:05', 'inSeconds': 3600},
      });

      expect(times.timezone, 'Africa/Lagos');
      expect(times.moment('fajr')!.local, '05:30');
      expect(times.moment('isha'), isNull);
      expect(times.next!.name, 'asr');
      expect(times.next!.inSeconds, 3600);
    });

    test('tolerates a null next prayer after Isha', () {
      final times = PrayerTimes.fromJson({
        'date': '2026-12-25',
        'timezone': 'Africa/Lagos',
        'method': 'MWL',
        'asr': 'standard',
        'times': {'isha': {'utc': '', 'local': '19:48'}},
        'next': null,
      });
      expect(times.next, isNull);
    });
  });
}
