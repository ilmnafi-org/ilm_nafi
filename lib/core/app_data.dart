/// Static reference data for location: IANA timezones and common city presets.
///
/// The API requires an IANA timezone (`Africa/Lagos`) for prayer times and
/// alerts, so the app always sends a fully-qualified zone name.
library;

class CityPreset {
  const CityPreset(this.name, this.country, this.latitude, this.longitude, this.timezone);

  final String name;
  final String country;
  final double latitude;
  final double longitude;
  final String timezone;
}

abstract final class AppData {
  static const timezones = <String>[
    'Africa/Abidjan',
    'Africa/Accra',
    'Africa/Algiers',
    'Africa/Cairo',
    'Africa/Casablanca',
    'Africa/Dakar',
    'Africa/Dar_es_Salaam',
    'Africa/Johannesburg',
    'Africa/Khartoum',
    'Africa/Kinshasa',
    'Africa/Lagos',
    'Africa/Mogadishu',
    'Africa/Nairobi',
    'Africa/Tripoli',
    'Africa/Tunis',
    'America/Chicago',
    'America/Los_Angeles',
    'America/New_York',
    'America/Toronto',
    'Asia/Amman',
    'Asia/Baghdad',
    'Asia/Beirut',
    'Asia/Dhaka',
    'Asia/Dubai',
    'Asia/Istanbul',
    'Asia/Jakarta',
    'Asia/Karachi',
    'Asia/Kathmandu',
    'Asia/Kuala_Lumpur',
    'Asia/Kuwait',
    'Asia/Muscat',
    'Asia/Qatar',
    'Asia/Riyadh',
    'Asia/Singapore',
    'Asia/Tehran',
    'Australia/Perth',
    'Australia/Sydney',
    'Europe/Amsterdam',
    'Europe/Berlin',
    'Europe/London',
    'Europe/Paris',
    'Europe/Stockholm',
    'Europe/Zurich',
    'Pacific/Auckland',
    'UTC',
  ];

  static const cities = <CityPreset>[
    CityPreset('Lagos', 'Nigeria', 6.5244, 3.3792, 'Africa/Lagos'),
    CityPreset('Abuja', 'Nigeria', 9.0765, 7.3986, 'Africa/Lagos'),
    CityPreset('Kano', 'Nigeria', 12.0022, 8.5920, 'Africa/Lagos'),
    CityPreset('Ibadan', 'Nigeria', 7.3775, 3.9470, 'Africa/Lagos'),
    CityPreset('Makkah', 'Saudi Arabia', 21.3891, 39.8579, 'Asia/Riyadh'),
    CityPreset('Madinah', 'Saudi Arabia', 24.5247, 39.5692, 'Asia/Riyadh'),
    CityPreset('Cairo', 'Egypt', 30.0444, 31.2357, 'Africa/Cairo'),
    CityPreset('Khartoum', 'Sudan', 15.5007, 32.5599, 'Africa/Khartoum'),
    CityPreset('Nairobi', 'Kenya', -1.2921, 36.8219, 'Africa/Nairobi'),
    CityPreset('Mogadishu', 'Somalia', 2.0469, 45.3182, 'Africa/Mogadishu'),
    CityPreset('London', 'United Kingdom', 51.5072, -0.1276, 'Europe/London'),
    CityPreset('Istanbul', 'Türkiye', 41.0082, 28.9784, 'Asia/Istanbul'),
    CityPreset('Dubai', 'UAE', 25.2048, 55.2708, 'Asia/Dubai'),
    CityPreset('Kuala Lumpur', 'Malaysia', 3.1390, 101.6869, 'Asia/Kuala_Lumpur'),
    CityPreset('Jakarta', 'Indonesia', -6.2088, 106.8456, 'Asia/Jakarta'),
    CityPreset('Karachi', 'Pakistan', 24.8607, 67.0011, 'Asia/Karachi'),
    CityPreset('Dhaka', 'Bangladesh', 23.8103, 90.4125, 'Asia/Dhaka'),
    CityPreset('New York', 'United States', 40.7128, -74.0060, 'America/New_York'),
    CityPreset('Toronto', 'Canada', 43.6532, -79.3832, 'America/Toronto'),
    CityPreset('Paris', 'France', 48.8566, 2.3522, 'Europe/Paris'),
  ];

  static const prayerMethods = <String, String>{
    'MWL': 'Muslim World League',
    'ISNA': 'Islamic Society of North America',
    'EGYPT': 'Egyptian General Authority',
    'MAKKAH': 'Umm al-Qura, Makkah',
    'KARACHI': 'University of Islamic Sciences, Karachi',
  };

  static const asrSchools = <String, String>{
    'standard': 'Standard (Shafi’i, Maliki, Hanbali)',
    'hanafi': 'Hanafi',
  };

  static const highLatitudeRules = <String, String>{
    'none': 'No adjustment',
    'middle_of_night': 'Middle of the night',
    'angle_based': 'Angle based',
    'one_seventh': 'One seventh of the night',
  };

  /// Best-effort IANA guess from the device's current UTC offset.
  static String guessTimezone() {
    final offset = DateTime.now().timeZoneOffset;
    const byOffset = <int, String>{
      0: 'UTC',
      1: 'Africa/Lagos',
      2: 'Africa/Cairo',
      3: 'Africa/Nairobi',
      4: 'Asia/Dubai',
      5: 'Asia/Karachi',
      8: 'Asia/Singapore',
      -5: 'America/New_York',
      -8: 'America/Los_Angeles',
    };
    return byOffset[offset.inHours] ?? 'UTC';
  }
}
