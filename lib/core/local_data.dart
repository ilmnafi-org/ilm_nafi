import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// On-device storage for everything the API does not persist: favourites,
/// reading history, notes, reading plans, prayer/fasting logs, saved
/// locations, playlists, reminders and appearance preferences.
///
/// Stored as one JSON document in [SharedPreferences]. When the platform store
/// is unavailable (widget tests, first-run channel hiccups) the app keeps
/// working with an in-memory copy instead of blocking.
class LocalData extends ChangeNotifier {
  LocalData._();

  static final LocalData instance = LocalData._();

  static const _storageKey = 'ilm_nafi_local_v1';

  final Map<String, dynamic> _data = <String, dynamic>{};
  Future<void>? _loading;
  bool _loaded = false;
  bool _persisting = false;
  bool _dirty = false;

  bool get loaded => _loaded;

  Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    return _loading ??= _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) _data.addAll(decoded);
      }
    } catch (_) {
      // In-memory only.
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    if (_persisting) {
      _dirty = true;
      return;
    }
    _persisting = true;
    try {
      do {
        _dirty = false;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_storageKey, jsonEncode(_data));
      } while (_dirty);
    } catch (_) {
      // Keep the in-memory copy; a later write can succeed.
    } finally {
      _persisting = false;
    }
  }

  void _write(String key, dynamic value, {bool notify = true}) {
    _data[key] = value;
    unawaited(_persist());
    if (notify) notifyListeners();
  }

  dynamic _read(String key) => _data[key];

  /* ---------------------------------------------------------------------- */
  /*                              Appearance                                */
  /* ---------------------------------------------------------------------- */

  String get readerTheme => (_read('reader_theme') as String?) ?? 'paper';

  set readerTheme(String value) => _write('reader_theme', value);

  double get arabicScale {
    final raw = _read('arabic_scale');
    return raw is num ? raw.toDouble().clamp(.8, 1.6) : 1.0;
  }

  set arabicScale(double value) => _write('arabic_scale', value.clamp(.8, 1.6));

  double get translationScale {
    final raw = _read('translation_scale');
    return raw is num ? raw.toDouble().clamp(.8, 1.4) : 1.0;
  }

  set translationScale(double value) =>
      _write('translation_scale', value.clamp(.8, 1.4));

  String get themeMode => (_read('theme_mode') as String?) ?? 'light';

  set themeMode(String value) => _write('theme_mode', value);

  /* ---------------------------------------------------------------------- */
  /*                          Qur'an preferences                            */
  /* ---------------------------------------------------------------------- */

  String? get reciterId => _read('reciter_id') as String?;

  set reciterId(String? value) => _write('reciter_id', value);

  String? get lastReadSurah => _read('last_read_surah') as String?;

  set lastReadSurah(String? value) => _write('last_read_surah', value);

  String? get preferredTranslationLanguage =>
      (_read('translation_language') as String?) ?? 'en';

  set preferredTranslationLanguage(String value) =>
      _write('translation_language', value);

  String? get preferredSourceKey => _read('source_key') as String?;

  set preferredSourceKey(String? value) => _write('source_key', value);

  double get playbackSpeed {
    final raw = _read('playback_speed');
    return raw is num ? raw.toDouble().clamp(.5, 2.0) : 1.0;
  }

  set playbackSpeed(double value) => _write('playback_speed', value.clamp(.5, 2.0));

  /// `off`, `one`, `surah`, `range` or `all`.
  String get repeatMode => (_read('repeat_mode') as String?) ?? 'off';

  set repeatMode(String value) => _write('repeat_mode', value);

  /* ---------------------------------------------------------------------- */
  /*                             Reading plan                               */
  /* ---------------------------------------------------------------------- */

  int get dailyVerseGoal {
    final raw = _read('daily_verse_goal');
    return raw is num ? raw.toInt() : 10;
  }

  set dailyVerseGoal(int value) => _write('daily_verse_goal', value.clamp(1, 300));

  Map<String, dynamic> get readingDays =>
      (_read('reading_days') as Map<String, dynamic>?) ?? const {};

  int get todayVerses {
    final raw = readingDays[_dayKey(DateTime.now())];
    return raw is num ? raw.toInt() : 0;
  }

  void recordReading(int verses, {int? surahNumber, String? surahName}) {
    final today = _dayKey(DateTime.now());
    final days = Map<String, dynamic>.from(readingDays);
    final current = days[today];
    days[today] = (current is num ? current.toInt() : 0) + verses;
    _data['reading_days'] = days;
    if (surahNumber != null) {
      _data['resume_surah'] = {
        'number': surahNumber,
        'name': surahName ?? 'Surah $surahNumber',
        'at': DateTime.now().toIso8601String(),
      };
    }
    unawaited(_persist());
    notifyListeners();
  }

  Map<String, dynamic>? get resumeSurah {
    final raw = _read('resume_surah');
    return raw is Map<String, dynamic> ? raw : null;
  }

  /// Consecutive days with at least one recorded verse, ending today (or
  /// yesterday, so the streak survives until the day is over).
  int get readingStreak {
    final days = readingDays;
    var streak = 0;
    var date = DateTime.now();
    if (!_readOn(days, date)) date = date.subtract(const Duration(days: 1));
    while (_readOn(days, date)) {
      streak++;
      date = date.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int get totalDaysRead =>
      readingDays.values.where((value) => value is num && value > 0).length;

  int get totalVerses => readingDays.values
      .whereType<num>()
      .fold<int>(0, (total, value) => total + value.toInt());

  bool _readOn(Map<String, dynamic> days, DateTime date) {
    final value = days[_dayKey(date)];
    return value is num && value > 0;
  }

  /* ---------------------------------------------------------------------- */
  /*                              Favourites                                */
  /* ---------------------------------------------------------------------- */

  List<Map<String, dynamic>> get hadithBookmarks => _mapList('hadith_bookmarks');

  bool isHadithBookmarked(String id) =>
      hadithBookmarks.any((item) => item['id'] == id);

  void toggleHadithBookmark(Map<String, dynamic> snapshot) {
    final list = hadithBookmarks;
    final id = snapshot['id'];
    final exists = list.any((item) => item['id'] == id);
    if (exists) {
      list.removeWhere((item) => item['id'] == id);
    } else {
      list.insert(0, snapshot);
    }
    _write('hadith_bookmarks', list);
  }

  List<Map<String, dynamic>> get recentHadith => _mapList('recent_hadith');

  void addRecentHadith(Map<String, dynamic> snapshot) {
    final list = recentHadith..removeWhere((item) => item['id'] == snapshot['id']);
    list.insert(0, {...snapshot, 'read_at': DateTime.now().toIso8601String()});
    _write('recent_hadith', list.take(30).toList());
  }

  List<Map<String, dynamic>> get duaFavourites => _mapList('dua_favourites');

  bool isDuaFavourite(int id) => duaFavourites.any((item) => item['id'] == id);

  void toggleDuaFavourite(Map<String, dynamic> snapshot) {
    final list = duaFavourites;
    final exists = list.any((item) => item['id'] == snapshot['id']);
    if (exists) {
      list.removeWhere((item) => item['id'] == snapshot['id']);
    } else {
      list.insert(0, snapshot);
    }
    _write('dua_favourites', list);
  }

  List<Map<String, dynamic>> get adhkarFavourites => _mapList('adhkar_favourites');

  bool isAdhkarFavourite(int id) =>
      adhkarFavourites.any((item) => item['id'] == id);

  void toggleAdhkarFavourite(Map<String, dynamic> snapshot) {
    final list = adhkarFavourites;
    final exists = list.any((item) => item['id'] == snapshot['id']);
    if (exists) {
      list.removeWhere((item) => item['id'] == snapshot['id']);
    } else {
      list.insert(0, snapshot);
    }
    _write('adhkar_favourites', list);
  }

  Map<String, List<Map<String, dynamic>>> get duaCollections {
    final raw = _read('dua_collections');
    final result = <String, List<Map<String, dynamic>>>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is List) {
          result['$key'] = value
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }
      });
    }
    return result;
  }

  void saveDuaCollection(String name, List<Map<String, dynamic>> items) {
    final next = duaCollections..[name] = items;
    _write('dua_collections', next);
  }

  void deleteDuaCollection(String name) {
    final next = duaCollections..remove(name);
    _write('dua_collections', next);
  }

  List<int> get quranBookmarkIds {
    final raw = _read('quran_bookmark_ids');
    if (raw is List) {
      return raw.whereType<num>().map((value) => value.toInt()).toList();
    }
    return const [];
  }

  void setQuranBookmarkIds(Iterable<int> ids) =>
      _write('quran_bookmark_ids', ids.toSet().toList(), notify: false);

  List<Map<String, dynamic>> get savedScholarships =>
      _mapList('saved_scholarships');
  bool isScholarshipSaved(int id) =>
      savedScholarships.any((item) => item['id'] == id);

  void toggleScholarship(Map<String, dynamic> snapshot) {
    final list = savedScholarships;
    final exists = list.any((item) => item['id'] == snapshot['id']);
    if (exists) {
      list.removeWhere((item) => item['id'] == snapshot['id']);
    } else {
      list.insert(0, snapshot);
    }
    _write('saved_scholarships', list);
  }

  /* ---------------------------------------------------------------------- */
  /*                                 Notes                                  */
  /* ---------------------------------------------------------------------- */

  Map<String, String> get notes {
    final raw = _read('notes');
    if (raw is Map) {
      return raw.map((key, value) => MapEntry('$key', '$value'));
    }
    return const {};
  }

  String noteFor(String key) => notes[key] ?? '';

  void setNote(String key, String value) {
    final next = Map<String, String>.from(notes);
    if (value.trim().isEmpty) {
      next.remove(key);
    } else {
      next[key] = value.trim();
    }
    _write('notes', next);
  }

  /* ---------------------------------------------------------------------- */
  /*                              Playlists                                 */
  /* ---------------------------------------------------------------------- */

  List<Map<String, dynamic>> get playlists => _mapList('playlists');

  void savePlaylist(String name, List<Map<String, dynamic>> items) {
    final list = playlists;
    final index = list.indexWhere((item) => item['name'] == name);
    final playlist = {'name': name, 'items': items};
    if (index >= 0) {
      list[index] = playlist;
    } else {
      list.add(playlist);
    }
    _write('playlists', list);
  }

  void deletePlaylist(String name) {
    final list = playlists..removeWhere((item) => item['name'] == name);
    _write('playlists', list);
  }

  /* ---------------------------------------------------------------------- */
  /*                             Prayer logs                                */
  /* ---------------------------------------------------------------------- */

  Map<String, dynamic> get prayerLog {
    final raw = _read('prayer_log');
    return raw is Map<String, dynamic> ? raw : const {};
  }

  Map<String, String> prayerStatusFor(DateTime date) {
    final raw = prayerLog[_dayKey(date)];
    if (raw is Map) {
      return raw.map((key, value) => MapEntry('$key', '$value'));
    }
    return const {};
  }

  void setPrayerStatus(DateTime date, String prayer, String status) {
    final next = Map<String, dynamic>.from(prayerLog);
    final day = Map<String, dynamic>.from(
      next[_dayKey(date)] is Map ? next[_dayKey(date)] as Map : const {},
    );
    if (status.isEmpty) {
      day.remove(prayer);
    } else {
      day[prayer] = status;
    }
    next[_dayKey(date)] = day;
    _write('prayer_log', next);
  }

  /// Consecutive days where all five prayers were marked prayed.
  int get prayerStreak {
    final log = prayerLog;
    var streak = 0;
    var date = DateTime.now();
    for (var i = 0; i < 400; i++) {
      final raw = log[_dayKey(date)];
      if (raw is! Map) {
        if (i == 0) {
          date = date.subtract(const Duration(days: 1));
          continue;
        }
        break;
      }
      final complete = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']
          .every((name) => raw[name] != null && '${raw[name]}'.isNotEmpty);
      if (!complete) {
        if (i == 0) {
          date = date.subtract(const Duration(days: 1));
          continue;
        }
        break;
      }
      streak++;
      date = date.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int prayersLoggedOn(DateTime date) => prayerStatusFor(date).length;

  Map<String, bool> get fastingLog {
    final raw = _read('fasting_log');
    if (raw is Map) {
      return raw.map((key, value) => MapEntry('$key', value == true));
    }
    return const {};
  }

  void setFasting(DateTime date, bool fasted) {
    final next = Map<String, bool>.from(fastingLog);
    next[_dayKey(date)] = fasted;
    _write('fasting_log', next);
  }

  int get fastingStreak {
    final log = fastingLog;
    var streak = 0;
    var date = DateTime.now();
    if (log[_dayKey(date)] != true) date = date.subtract(const Duration(days: 1));
    while (log[_dayKey(date)] == true) {
      streak++;
      date = date.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /* ---------------------------------------------------------------------- */
  /*                          Saved prayer locations                        */
  /* ---------------------------------------------------------------------- */

  List<Map<String, dynamic>> get savedLocations => _mapList('saved_locations');

  String? get activeLocation {
    final raw = _read('active_location');
    return raw is String ? raw : null;
  }

  set activeLocation(String? value) => _write('active_location', value);

  void saveLocation(Map<String, dynamic> location) {
    final list = savedLocations..removeWhere((item) => item['name'] == location['name']);
    list.insert(0, location);
    _write('saved_locations', list);
  }

  void deleteLocation(String name) {
    final list = savedLocations..removeWhere((item) => item['name'] == name);
    _write('saved_locations', list);
    if (activeLocation == name) activeLocation = null;
  }

  /* ---------------------------------------------------------------------- */
  /*                          Reminder settings                             */
  /* ---------------------------------------------------------------------- */

  Map<String, dynamic> get reminders {
    final raw = _read('reminders');
    return raw is Map<String, dynamic> ? raw : const {};
  }

  bool reminderEnabled(String key) => reminders[key] == true;

  String reminderTime(String key, String fallback) {
    final value = reminders['$key-time'];
    return value is String && value.isNotEmpty ? value : fallback;
  }

  void setReminder(String key, {bool? enabled, String? time}) {
    final next = Map<String, dynamic>.from(reminders);
    if (enabled != null) next[key] = enabled;
    if (time != null) next['$key-time'] = time;
    _write('reminders', next);
  }

  /* ---------------------------------------------------------------------- */
  /*                                App lock                                */
  /* ---------------------------------------------------------------------- */

  bool get appLockEnabled => _read('app_lock') == true;

  set appLockEnabled(bool value) => _write('app_lock', value);

  /* ---------------------------------------------------------------------- */
  /*                              Offline cache                             */
  /* ---------------------------------------------------------------------- */

  bool get offlineCacheEnabled => _read('offline_cache') != false;

  set offlineCacheEnabled(bool value) => _write('offline_cache', value);

  Map<String, dynamic>? cachedSurah(int surahNumber) {
    final raw = _read('cache_surah_$surahNumber');
    return raw is Map<String, dynamic> ? raw : null;
  }

  void cacheSurah(
    int surahNumber,
    List<Map<String, dynamic>> ayahs,
    Map<String, dynamic>? translation,
  ) {
    if (!offlineCacheEnabled) return;
    _write(
      'cache_surah_$surahNumber',
      {
        'ayahs': ayahs,
        'translation': translation,
        'cached_at': DateTime.now().toIso8601String(),
      },
      notify: false,
    );
  }

  Map<String, dynamic>? get cachedPrayerTimes {
    final raw = _read('cache_prayer_times');
    return raw is Map<String, dynamic> ? raw : null;
  }

  void cachePrayerTimes(Map<String, dynamic> value) {
    if (!offlineCacheEnabled) return;
    _write('cache_prayer_times', {...value, 'cached_at': DateTime.now().toIso8601String()},
        notify: false);
  }

  void clearCache() {
    final keys = _data.keys.where((key) =>
        key.startsWith('cache_') || key == 'cached_times').toList();
    for (final key in keys) {
      _data.remove(key);
    }
    unawaited(_persist());
    notifyListeners();
  }

  /* ---------------------------------------------------------------------- */
  /*                               Onboarding                               */
  /* ---------------------------------------------------------------------- */

  bool get onboardingDone => _read('onboarding_done') == true;

  set onboardingDone(bool value) => _write('onboarding_done', value);

  /* ---------------------------------------------------------------------- */
  /*                                 Export                                 */
  /* ---------------------------------------------------------------------- */

  String exportJson() => const JsonEncoder.withIndent('  ').convert({
        'exported_at': DateTime.now().toIso8601String(),
        ..._data,
      });

  /* ---------------------------------------------------------------------- */
  /*                                Helpers                                 */
  /* ---------------------------------------------------------------------- */

  List<Map<String, dynamic>> _mapList(String key) {
    final raw = _read(key);
    if (raw is! List) return <Map<String, dynamic>>[];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static String _dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String dayKey(DateTime date) => _dayKey(date);
}
