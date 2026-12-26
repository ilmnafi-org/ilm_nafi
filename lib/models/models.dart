/// Plain data models mirroring the Ilm Nafi API contract.
///
/// Every model is null-tolerant: the backend may omit optional fields, and a
/// malformed response should never crash a screen.
library;

Map<String, dynamic> asMap(dynamic value) =>
    value is Map<String, dynamic> ? value : const <String, dynamic>{};

List<dynamic> asList(dynamic value) => value is List ? value : const [];

String? asString(dynamic value) => value is String ? value : null;

int asInt(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double asDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

bool asBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  return fallback;
}

DateTime? asDate(dynamic value) =>
    value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;

/* -------------------------------------------------------------------------- */
/*                                   Auth                                     */
/* -------------------------------------------------------------------------- */

class User {
  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.emailVerified,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String email;
  final String name;
  final bool emailVerified;
  final String status;
  final DateTime? createdAt;

  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'friend';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get initial =>
      name.trim().isEmpty ? '?' : name.trim().substring(0, 1).toUpperCase();

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'email_verified': emailVerified,
        'status': status,
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      };

  factory User.fromJson(dynamic value) {
    final json = asMap(value);
    return User(
      id: asString(json['id']) ?? '',
      email: asString(json['email']) ?? '',
      name: asString(json['name']) ?? '',
      emailVerified: asBool(json['email_verified']),
      status: asString(json['status']) ?? 'active',
      createdAt: asDate(json['created_at']),
    );
  }
}

class AuthResult {
  const AuthResult({required this.user, required this.accessToken, required this.refreshToken, required this.expiresIn});

  final User user;
  final String accessToken;
  final String refreshToken;
  final int expiresIn;

  factory AuthResult.fromJson(dynamic value) {
    final json = asMap(value);
    final tokens = asMap(json['tokens']);
    return AuthResult(
      user: User.fromJson(json['user']),
      accessToken: asString(tokens['access_token']) ?? '',
      refreshToken: asString(tokens['refresh_token']) ?? '',
      expiresIn: asInt(tokens['expires_in'], 900),
    );
  }
}

class AccountSession {
  const AccountSession({
    required this.id,
    required this.deviceName,
    required this.deviceType,
    required this.ipAddress,
    required this.current,
    this.createdAt,
    this.expiresAt,
  });

  final String id;
  final String deviceName;
  final String deviceType;
  final String ipAddress;
  final bool current;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  factory AccountSession.fromJson(dynamic value) {
    final json = asMap(value);
    return AccountSession(
      id: asString(json['id']) ?? '',
      deviceName: asString(json['device_name']) ?? 'Unknown device',
      deviceType: asString(json['device_type']) ?? 'device',
      ipAddress: asString(json['ip_address']) ?? '',
      current: asBool(json['current']),
      createdAt: asDate(json['created_at']),
      expiresAt: asDate(json['expires_at']),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                              Prayer & settings                             */
/* -------------------------------------------------------------------------- */

class PrayerAlerts {
  const PrayerAlerts({this.enabled = true, this.beforeMinutes = 30});

  final bool enabled;
  final int beforeMinutes;

  factory PrayerAlerts.fromJson(dynamic value) {
    final json = asMap(value);
    return PrayerAlerts(
      enabled: asBool(json['enabled'], true),
      beforeMinutes: asInt(json['beforeMinutes'], 30),
    );
  }

  Map<String, dynamic> toJson() =>
      {'enabled': enabled, 'beforeMinutes': beforeMinutes};
}

class PrayerSettings {
  const PrayerSettings({
    required this.latitude,
    required this.longitude,
    this.method = 'MWL',
    this.asr = 'standard',
    this.highLatitude = 'middle_of_night',
    this.elevation = 0,
    this.imsakOffset = 0,
    this.alerts = const PrayerAlerts(),
  });

  final double latitude;
  final double longitude;
  final String method;
  final String asr;
  final String highLatitude;
  final int elevation;
  final int imsakOffset;
  final PrayerAlerts alerts;

  bool get hasLocation => latitude != 0 || longitude != 0;

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'method': method,
        'asr': asr,
        'highLatitude': highLatitude,
        'elevation': elevation,
        'imsakOffset': imsakOffset,
        'alerts': alerts.toJson(),
      };

  factory PrayerSettings.fromJson(dynamic value) {
    final json = asMap(value);
    return PrayerSettings(
      latitude: asDouble(json['latitude']),
      longitude: asDouble(json['longitude']),
      method: asString(json['method']) ?? 'MWL',
      asr: asString(json['asr']) ?? 'standard',
      highLatitude: asString(json['highLatitude']) ?? 'middle_of_night',
      elevation: asInt(json['elevation']),
      imsakOffset: asInt(json['imsakOffset']),
      alerts: PrayerAlerts.fromJson(json['alerts']),
    );
  }
}

class UserSettings {
  const UserSettings({
    this.timezone,
    this.explicitContentFilter = true,
    this.prayer,
  });

  final String? timezone;
  final bool explicitContentFilter;
  final PrayerSettings? prayer;

  bool get hasTimezone => timezone != null && timezone!.isNotEmpty;
  bool get hasPrayerLocation => prayer?.hasLocation ?? false;

  UserSettings copyWith({
    String? timezone,
    bool? explicitContentFilter,
    PrayerSettings? prayer,
  }) =>
      UserSettings(
        timezone: timezone ?? this.timezone,
        explicitContentFilter: explicitContentFilter ?? this.explicitContentFilter,
        prayer: prayer ?? this.prayer,
      );

  Map<String, dynamic> toJson() => {
        if (timezone != null) 'timezone': timezone,
        'explicit_content_filter': explicitContentFilter,
        if (prayer != null) 'prayer': prayer!.toJson(),
      };

  factory UserSettings.fromJson(dynamic value) {
    final json = asMap(value);
    final prayer = json['prayer'];
    return UserSettings(
      timezone: asString(json['timezone']),
      explicitContentFilter: asBool(json['explicit_content_filter'], true),
      prayer: prayer is Map<String, dynamic> ? PrayerSettings.fromJson(prayer) : null,
    );
  }
}

class PrayerMoment {
  const PrayerMoment({required this.utc, required this.local});

  final String utc;
  final String local;

  DateTime? get utcDate => DateTime.tryParse(utc)?.toLocal();

  factory PrayerMoment.fromJson(dynamic value) {
    final json = asMap(value);
    return PrayerMoment(
      utc: asString(json['utc']) ?? '',
      local: asString(json['local']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'utc': utc, 'local': local};
}

class NextPrayer {
  const NextPrayer({
    required this.name,
    required this.at,
    required this.local,
    required this.inSeconds,
  });

  final String name;
  final String at;
  final String local;
  final int inSeconds;

  factory NextPrayer.fromJson(dynamic value) {
    final json = asMap(value);
    return NextPrayer(
      name: asString(json['name']) ?? '',
      at: asString(json['at']) ?? '',
      local: asString(json['local']) ?? '',
      inSeconds: asInt(json['inSeconds']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'at': at,
        'local': local,
        'inSeconds': inSeconds,
      };
}

class PrayerTimes {
  const PrayerTimes({
    required this.date,
    required this.timezone,
    required this.method,
    required this.asr,
    required this.times,
    this.next,
  });

  final String date;
  final String timezone;
  final String method;
  final String asr;
  final Map<String, PrayerMoment> times;
  final NextPrayer? next;

  static const order = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

  PrayerMoment? moment(String name) => times[name];

  factory PrayerTimes.fromJson(dynamic value) {
    final json = asMap(value);
    final rawTimes = asMap(json['times']);
    final times = <String, PrayerMoment>{};
    rawTimes.forEach((key, value) {
      times[key] = PrayerMoment.fromJson(value);
    });
    final next = json['next'];
    return PrayerTimes(
      date: asString(json['date']) ?? '',
      timezone: asString(json['timezone']) ?? '',
      method: asString(json['method']) ?? '',
      asr: asString(json['asr']) ?? '',
      times: times,
      next: next is Map<String, dynamic> ? NextPrayer.fromJson(next) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'timezone': timezone,
        'method': method,
        'asr': asr,
        'times': times.map((key, value) => MapEntry(key, value.toJson())),
        if (next != null) 'next': next!.toJson(),
      };
}

class RamadanTimes {
  const RamadanTimes({
    required this.date,
    required this.timezone,
    required this.suhoor,
    required this.iftar,
    required this.fastingMinutes,
  });

  final String date;
  final String timezone;
  final PrayerMoment suhoor;
  final PrayerMoment iftar;
  final int fastingMinutes;

  factory RamadanTimes.fromJson(dynamic value) {
    final json = asMap(value);
    return RamadanTimes(
      date: asString(json['date']) ?? '',
      timezone: asString(json['timezone']) ?? '',
      suhoor: PrayerMoment.fromJson(json['suhoor']),
      iftar: PrayerMoment.fromJson(json['iftar']),
      fastingMinutes: asInt(json['fastingMinutes']),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                   Qur'an                                   */
/* -------------------------------------------------------------------------- */

class Surah {
  const Surah({
    required this.id,
    required this.number,
    required this.name,
    required this.arabicName,
    required this.englishName,
    required this.revelationType,
    required this.ayahCount,
    required this.pageNumber,
  });

  final int id;
  final int number;
  final String name;
  final String arabicName;
  final String englishName;
  final String revelationType;
  final int ayahCount;
  final int pageNumber;

  factory Surah.fromJson(dynamic value) {
    final json = asMap(value);
    return Surah(
      id: asInt(json['id']),
      number: asInt(json['number']),
      name: asString(json['name']) ?? '',
      arabicName: asString(json['arabic_name']) ?? '',
      englishName: asString(json['english_name']) ?? '',
      revelationType: asString(json['revelation_type']) ?? '',
      ayahCount: asInt(json['ayah_count']),
      pageNumber: asInt(json['page_number']),
    );
  }
}

class Ayah {
  const Ayah({
    required this.id,
    required this.surahId,
    required this.ayahNumber,
    required this.text,
    required this.juzNumber,
    this.pageNumber,
    required this.sajdah,
  });

  final int id;
  final int surahId;
  final int ayahNumber;
  final String text;
  final int juzNumber;
  final int? pageNumber;
  final bool sajdah;

  factory Ayah.fromJson(dynamic value) {
    final json = asMap(value);
    return Ayah(
      id: asInt(json['id']),
      surahId: asInt(json['surah_id']),
      ayahNumber: asInt(json['ayah_number']),
      text: asString(json['text']) ?? '',
      juzNumber: asInt(json['juz_number']),
      pageNumber: json['page_number'] == null ? null : asInt(json['page_number']),
      sajdah: asBool(json['sajdah']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'surah_id': surahId,
        'ayah_number': ayahNumber,
        'text': text,
        'juz_number': juzNumber,
        if (pageNumber != null) 'page_number': pageNumber,
        'sajdah': sajdah,
      };
}

class TranslationSource {
  const TranslationSource({
    required this.key,
    required this.kind,
    required this.language,
    required this.title,
    required this.version,
    required this.attribution,
    required this.sourceUrl,
  });

  final String key;
  final String kind;
  final String language;
  final String title;
  final String version;
  final String attribution;
  final String sourceUrl;

  bool get isTafsir => kind == 'tafsir';

  factory TranslationSource.fromJson(dynamic value) {
    final json = asMap(value);
    return TranslationSource(
      key: asString(json['key']) ?? '',
      kind: asString(json['kind']) ?? 'translation',
      language: asString(json['language']) ?? 'en',
      title: asString(json['title']) ?? '',
      version: asString(json['version']) ?? '',
      attribution: asString(json['attribution']) ?? '',
      sourceUrl: asString(json['sourceUrl']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'kind': kind,
        'language': language,
        'title': title,
        'version': version,
        'attribution': attribution,
        'sourceUrl': sourceUrl,
      };
}

class TranslatedAyah {
  const TranslatedAyah({
    required this.ayah,
    required this.text,
    this.footnotes,
  });

  final int ayah;
  final String text;
  final String? footnotes;

  factory TranslatedAyah.fromJson(dynamic value) {
    final json = asMap(value);
    return TranslatedAyah(
      ayah: asInt(json['ayah']),
      text: asString(json['text']) ?? '',
      footnotes: asString(json['footnotes']),
    );
  }

  Map<String, dynamic> toJson() => {
        'ayah': ayah,
        'text': text,
        if (footnotes != null) 'footnotes': footnotes,
      };
}

class SurahTranslation {
  const SurahTranslation({
    required this.key,
    required this.surah,
    required this.source,
    required this.ayahs,
  });

  final String key;
  final int surah;
  final TranslationSource source;
  final List<TranslatedAyah> ayahs;

  String translationFor(int ayah) {
    for (final item in ayahs) {
      if (item.ayah == ayah) return item.text;
    }
    return '';
  }

  String? footnotesFor(int ayah) {
    for (final item in ayahs) {
      if (item.ayah == ayah) return item.footnotes;
    }
    return null;
  }

  factory SurahTranslation.fromJson(dynamic value) {
    final json = asMap(value);
    return SurahTranslation(
      key: asString(json['key']) ?? '',
      surah: asInt(json['surah']),
      source: TranslationSource.fromJson(json['source']),
      ayahs: asList(json['ayahs']).map(TranslatedAyah.fromJson).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'surah': surah,
        'source': source.toJson(),
        'ayahs': ayahs.map((item) => item.toJson()).toList(),
      };
}

class ReadingProgress {
  const ReadingProgress({
    required this.surahId,
    required this.ayahId,
    required this.pageNumber,
  });

  final int surahId;
  final int ayahId;
  final int pageNumber;

  bool get exists => surahId > 0;

  factory ReadingProgress.fromJson(dynamic value) {
    final json = asMap(value);
    return ReadingProgress(
      surahId: asInt(json['last_surah_id']),
      ayahId: asInt(json['last_ayah_id']),
      pageNumber: asInt(json['last_page_number']),
    );
  }
}

class QuranBookmark {
  const QuranBookmark({required this.id, required this.ayahId});

  final int id;
  final int ayahId;

  factory QuranBookmark.fromJson(dynamic value) {
    final json = asMap(value);
    return QuranBookmark(
      id: asInt(json['id']),
      ayahId: asInt(json['ayah_id']),
    );
  }
}

/// A Qur'an reciter whose ayah recitations can be streamed.
///
/// The API's `/quran/reciters` catalogue is empty today, so the app ships a
/// curated list backed by the everyayah.com per-ayah CDN. Each reciter resolves
/// an ayah to `PPPAAA.mp3` (three-digit surah + three-digit ayah).
class QuranReciter {
  const QuranReciter({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.style,
    this.directory = '',
    this.baseUrl,
    this.apiId,
    this.audioType = 'ayah',
    this.qirat = '',
    this.source = '',
  });

  final String id;
  final String name;
  final String arabicName;
  final String style;
  final String directory;
  final String? baseUrl;

  /// The API's reciter id: `?reciter=` for `/quran/audio/chapter/{surah}`
  /// when [audioType] is `chapter`, or `/quran/audio/surah/{surah}` when it is
  /// `ayah`. Null for the curated everyayah.com fallbacks.
  final int? apiId;

  /// `chapter` plays one file per surah; `ayah` plays per-ayah audio.
  final String audioType;
  final String qirat;
  final String source;

  bool get isChapter => audioType == 'chapter';

  /// Direct everyayah.com ayah URL, used for the curated fallback reciters.
  String ayahUrl(int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    final base = baseUrl?.trim();
    if (base != null && base.isNotEmpty) {
      return '${base.endsWith('/') ? base : '$base/'}$s$a.mp3';
    }
    return 'https://everyayah.com/data/$directory/$s$a.mp3';
  }
}

class KhatmPortion {
  const KhatmPortion({required this.fromPage, required this.toPage, required this.pages});

  final int fromPage;
  final int toPage;
  final int pages;

  factory KhatmPortion.fromJson(dynamic value) {
    final json = asMap(value);
    return KhatmPortion(
      fromPage: asInt(json['fromPage']),
      toPage: asInt(json['toPage']),
      pages: asInt(json['pages']),
    );
  }
}

class KhatmPlan {
  const KhatmPlan({
    required this.targetDays,
    required this.startDate,
    required this.pagesPerDay,
    required this.completedPages,
    required this.totalPages,
    required this.percent,
    required this.dayIndex,
    required this.todayPortion,
    required this.status,
    required this.remainingPages,
  });

  final int targetDays;
  final String startDate;
  final double pagesPerDay;
  final int completedPages;
  final int totalPages;
  final double percent;
  final int dayIndex;
  final KhatmPortion? todayPortion;
  final String status;
  final int remainingPages;

  factory KhatmPlan.fromJson(dynamic value) {
    final json = asMap(value);
    return KhatmPlan(
      targetDays: asInt(json['targetDays']),
      startDate: asString(json['startDate']) ?? '',
      pagesPerDay: asDouble(json['pagesPerDay']),
      completedPages: asInt(json['completedPages']),
      totalPages: asInt(json['totalPages'], 604),
      percent: asDouble(json['percent']),
      dayIndex: asInt(json['dayIndex']),
      todayPortion: json['todayPortion'] == null ? null : KhatmPortion.fromJson(json['todayPortion']),
      status: asString(json['status']) ?? '',
      remainingPages: asInt(json['remainingPages']),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                   Hadith                                   */
/* -------------------------------------------------------------------------- */

class HadithCollection {
  const HadithCollection({
    required this.name,
    required this.titleEn,
    required this.titleAr,
    required this.intro,
    required this.totalHadith,
    this.bookCount = 0,
  });

  final String name;
  final String titleEn;
  final String titleAr;
  final String intro;
  final int totalHadith;
  final int bookCount;

  factory HadithCollection.fromJson(dynamic value) {
    final json = asMap(value);
    return HadithCollection(
      name: asString(json['name']) ?? '',
      titleEn: asString(json['titleEn']) ?? '',
      titleAr: asString(json['titleAr']) ?? '',
      intro: asString(json['intro']) ?? '',
      totalHadith: asInt(json['totalHadith']),
      bookCount: asInt(json['bookCount']),
    );
  }
}

class HadithBook {
  const HadithBook({
    required this.bookNumber,
    required this.nameEn,
    required this.nameAr,
    required this.hadithCount,
    this.hadithStart = 0,
    this.hadithEnd = 0,
  });

  final String bookNumber;
  final String nameEn;
  final String nameAr;
  final int hadithCount;
  final int hadithStart;
  final int hadithEnd;

  factory HadithBook.fromJson(dynamic value) {
    final json = asMap(value);
    return HadithBook(
      bookNumber: asString(json['bookNumber']) ?? '',
      nameEn: asString(json['nameEn']) ?? '',
      nameAr: asString(json['nameAr']) ?? '',
      hadithCount: asInt(json['hadithCount']),
      hadithStart: asInt(json['hadithStart']),
      hadithEnd: asInt(json['hadithEnd']),
    );
  }
}

class Hadith {
  const Hadith({
    required this.id,
    required this.collection,
    required this.bookNumber,
    required this.hadithNumber,
    required this.reference,
    required this.chapterTitle,
    required this.arabic,
    required this.english,
    this.chapterNumber = '',
    this.grades = const [],
  });

  final String id;
  final String collection;
  final String bookNumber;
  final String hadithNumber;
  final String reference;
  final String chapterTitle;
  final String arabic;
  final String english;
  final String chapterNumber;
  final List<String> grades;

  factory Hadith.fromJson(dynamic value) {
    final json = asMap(value);
    return Hadith(
      id: asString(json['id']) ?? '',
      collection: asString(json['collection']) ?? '',
      bookNumber: asString(json['bookNumber']) ?? '',
      hadithNumber: asString(json['hadithNumber']) ?? '',
      reference: asString(json['reference']) ?? '',
      chapterTitle: asString(json['chapterTitle']) ?? '',
      arabic: asString(json['arabic']) ?? '',
      english: asString(json['english']) ?? '',
      chapterNumber: asString(json['chapterNumber']) ?? '',
      grades: _parseGrades(json['grades']),
    );
  }

  /// The API returns grades as a list of objects for browse results but as a
  /// plain string in search results, so accept both shapes.
  static List<String> _parseGrades(dynamic value) {
    if (value is String) {
      return value.trim().isEmpty ? const [] : [value.trim()];
    }
    if (value is List) {
      final grades = <String>[];
      for (final item in value) {
        if (item is String && item.trim().isNotEmpty) {
          grades.add(item.trim());
        } else if (item is Map) {
          final grade = asString(item['grade']);
          if (grade != null && grade.trim().isNotEmpty) grades.add(grade.trim());
        }
      }
      return grades;
    }
    return const [];
  }
}

class Paged<T> {
  const Paged({required this.items, required this.total, required this.page, required this.limit});

  final List<T> items;
  final int total;
  final int page;
  final int limit;

  bool get hasMore => page * limit < total;

  factory Paged.fromJson(dynamic value, T Function(dynamic) parse) {
    final json = asMap(value);
    return Paged<T>(
      items: asList(json['data']).map(parse).toList(),
      total: asInt(json['total']),
      page: asInt(json['page'], 1),
      limit: asInt(json['limit'], 20),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                              Adhkar and Du'a                               */
/* -------------------------------------------------------------------------- */

class AdhkarCategory {
  const AdhkarCategory({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.sortOrder,
    this.description = '',
    this.icon = '',
  });

  final int id;
  final String name;
  final String arabicName;
  final int sortOrder;
  final String description;
  final String icon;

  factory AdhkarCategory.fromJson(dynamic value) {
    final json = asMap(value);
    return AdhkarCategory(
      id: asInt(json['id']),
      name: asString(json['name']) ?? '',
      arabicName: asString(json['arabic_name']) ?? '',
      sortOrder: asInt(json['sort_order']),
      description: asString(json['description']) ?? '',
      icon: asString(json['icon']) ?? '',
    );
  }
}

/// A themed collection of adhkar categories (`GET /adhkar/groups`). The API
/// groups all categories under a handful of everyday themes; the group detail
/// response includes its [categories].
class AdhkarGroup {
  const AdhkarGroup({
    required this.id,
    required this.slug,
    required this.name,
    required this.arabicName,
    required this.description,
    required this.icon,
    required this.sortOrder,
    required this.categoryCount,
    required this.adhkarCount,
    this.categories = const [],
  });

  final int id;
  final String slug;
  final String name;
  final String arabicName;
  final String description;
  final String icon;
  final int sortOrder;
  final int categoryCount;
  final int adhkarCount;
  final List<AdhkarCategory> categories;

  factory AdhkarGroup.fromJson(dynamic value) {
    final json = asMap(value);
    return AdhkarGroup(
      id: asInt(json['id']),
      slug: asString(json['slug']) ?? '',
      name: asString(json['name']) ?? '',
      arabicName: asString(json['arabic_name']) ?? '',
      description: asString(json['description']) ?? '',
      icon: asString(json['icon']) ?? '',
      sortOrder: asInt(json['sort_order']),
      categoryCount: asInt(json['category_count']),
      adhkarCount: asInt(json['adhkar_count']),
      categories: asList(json['categories']).map(AdhkarCategory.fromJson).toList(),
    );
  }
}

class Dhikr {
  const Dhikr({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.arabicText,
    required this.transliteration,
    required this.translation,
    required this.repeatCount,
    this.audioUrl,
  });

  final int id;
  final int categoryId;
  final String? title;
  final String arabicText;
  final String? transliteration;
  final String translation;
  final int repeatCount;
  final String? audioUrl;

  factory Dhikr.fromJson(dynamic value) {
    final json = asMap(value);
    return Dhikr(
      id: asInt(json['id']),
      categoryId: asInt(json['category_id']),
      title: asString(json['title']),
      arabicText: asString(json['arabic_text']) ?? '',
      transliteration: asString(json['transliteration']),
      translation: asString(json['translation']) ?? '',
      repeatCount: asInt(json['repeat_count'], 1),
      audioUrl: asString(json['audio_url']),
    );
  }
}

class AdhkarToday {
  const AdhkarToday({
    required this.date,
    required this.morningCompleted,
    required this.eveningCompleted,
    required this.postSalahCompleted,
    required this.overallPercent,
  });

  final String date;
  final bool morningCompleted;
  final bool eveningCompleted;
  final bool postSalahCompleted;
  final int overallPercent;

  factory AdhkarToday.fromJson(dynamic value) {
    final json = asMap(value);
    return AdhkarToday(
      date: asString(json['date']) ?? '',
      morningCompleted: asBool(json['morning_completed']),
      eveningCompleted: asBool(json['evening_completed']),
      postSalahCompleted: asBool(json['post_salah_completed']),
      overallPercent: asInt(json['overall_percent']),
    );
  }
}

class DuaCategory {
  const DuaCategory({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.description,
    required this.icon,
  });

  final int id;
  final String name;
  final String arabicName;
  final String description;
  final String icon;

  factory DuaCategory.fromJson(dynamic value) {
    final json = asMap(value);
    return DuaCategory(
      id: asInt(json['id']),
      name: asString(json['name']) ?? '',
      arabicName: asString(json['arabic_name']) ?? '',
      description: asString(json['description']) ?? '',
      icon: asString(json['icon']) ?? '',
    );
  }
}

class Dua {
  const Dua({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.arabicText,
    required this.transliteration,
    required this.translation,
    this.audioUrl,
  });

  final int id;
  final int categoryId;
  final String title;
  final String arabicText;
  final String? transliteration;
  final String translation;
  final String? audioUrl;

  factory Dua.fromJson(dynamic value) {
    final json = asMap(value);
    return Dua(
      id: asInt(json['id']),
      categoryId: asInt(json['category_id']),
      title: asString(json['title']) ?? '',
      arabicText: asString(json['arabic_text']) ?? '',
      transliteration: asString(json['transliteration']),
      translation: asString(json['translation']) ?? '',
      audioUrl: asString(json['audio_url']),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                Scholarships                                */
/* -------------------------------------------------------------------------- */

class Scholarship {
  const Scholarship({
    required this.id,
    required this.slug,
    required this.title,
    required this.provider,
    required this.hostCountry,
    required this.studyLevels,
    required this.fundingSummary,
    required this.description,
    required this.eligibilitySummary,
    required this.deadlineText,
    required this.status,
    required this.daysLeft,
    required this.officialUrl,
    required this.sourceName,
    required this.sourceUrl,
    required this.verifiedAt,
    required this.language,
    required this.isFeatured,
    this.deadlineDate,
  });

  final int id;
  final String slug;
  final String title;
  final String provider;
  final String hostCountry;
  final List<String> studyLevels;
  final String fundingSummary;
  final String description;
  final String eligibilitySummary;
  final String deadlineText;
  final String status;
  final int? daysLeft;
  final String officialUrl;
  final String sourceName;
  final String sourceUrl;
  final String verifiedAt;
  final String language;
  final bool isFeatured;
  final String? deadlineDate;

  factory Scholarship.fromJson(dynamic value) {
    final json = asMap(value);
    return Scholarship(
      id: asInt(json['id']),
      slug: asString(json['slug']) ?? '',
      title: asString(json['title']) ?? '',
      provider: asString(json['provider']) ?? '',
      hostCountry: asString(json['host_country']) ?? '',
      studyLevels: asList(json['study_levels']).map((e) => '$e').toList(),
      fundingSummary: asString(json['funding_summary']) ?? '',
      description: asString(json['description']) ?? '',
      eligibilitySummary: asString(json['eligibility_summary']) ?? '',
      deadlineText: asString(json['deadline_text']) ?? '',
      status: asString(json['status']) ?? '',
      daysLeft: json['days_left'] == null ? null : asInt(json['days_left']),
      officialUrl: asString(json['official_url']) ?? '',
      sourceName: asString(json['source_name']) ?? '',
      sourceUrl: asString(json['source_url']) ?? '',
      verifiedAt: asString(json['verified_at']) ?? '',
      language: asString(json['language']) ?? '',
      isFeatured: asBool(json['is_featured']),
      deadlineDate: asString(json['deadline_date']),
    );
  }
}

class ScholarshipMeta {
  const ScholarshipMeta({required this.countries, required this.levels, required this.statuses});

  final List<String> countries;
  final List<String> levels;
  final List<String> statuses;

  factory ScholarshipMeta.fromJson(dynamic value) {
    final json = asMap(value);
    return ScholarshipMeta(
      countries: asList(json['countries']).map((e) => '$e').toList(),
      levels: asList(json['levels']).map((e) => '$e').toList(),
      statuses: asList(json['statuses']).map((e) => '$e').toList(),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                               Notifications                                */
/* -------------------------------------------------------------------------- */

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.read,
    this.createdAt,
  });

  final int id;
  final String type;
  final String title;
  final String body;
  final bool read;
  final DateTime? createdAt;

  factory AppNotification.fromJson(dynamic value) {
    final json = asMap(value);
    return AppNotification(
      id: asInt(json['id']),
      type: asString(json['type']) ?? 'general',
      title: asString(json['title']) ?? '',
      body: asString(json['body']) ?? '',
      read: asBool(json['read']),
      createdAt: asDate(json['created_at']),
    );
  }
}

class NotificationFeed {
  const NotificationFeed({required this.items, required this.unreadCount});

  final List<AppNotification> items;
  final int unreadCount;

  factory NotificationFeed.fromJson(dynamic value) {
    final json = asMap(value);
    return NotificationFeed(
      items: asList(json['notifications']).map(AppNotification.fromJson).toList(),
      unreadCount: asInt(json['unread_count']),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                 Moderation                                 */
/* -------------------------------------------------------------------------- */

class ModerationResult {
  const ModerationResult({
    required this.allowed,
    required this.action,
    required this.message,
    required this.categories,
  });

  final bool allowed;
  final String action;
  final String message;
  final List<String> categories;

  factory ModerationResult.fromJson(dynamic value) {
    final json = asMap(value);
    return ModerationResult(
      allowed: asBool(json['allowed'], true),
      action: asString(json['action']) ?? 'allow',
      message: asString(json['message']) ?? '',
      categories: asList(json['categories']).map((e) => '$e').toList(),
    );
  }
}
