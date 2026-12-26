import '../core/api_client.dart';
import '../models/models.dart';

/// Qur'an content: local Hafs text, QuranEnc translations/tafsir, bookmarks,
/// reading progress and khatm plans. Every method goes through the API client
/// so 401s refresh transparently.
class QuranService {
  const QuranService();

  ApiClient get _api => ApiClient.instance;

  Future<List<Surah>> surahs() async {
    final data = await _api.get('/quran/surahs', auth: false);
    return asList(data).map(Surah.fromJson).toList();
  }

  Future<Surah> surah(int id) async {
    final data = await _api.get('/quran/surahs/$id', auth: false);
    final map = asMap(data);
    // Some responses wrap the surah: {surah: {...}, ayahs: [...]}.
    return Surah.fromJson(map['surah'] ?? data);
  }

  Future<List<Ayah>> ayahs(int surahId) async {
    final data = await _api.get('/quran/surahs/$surahId/ayahs', auth: false);
    final map = asMap(data);
    final list = map.containsKey('ayahs') ? map['ayahs'] : data;
    return asList(list).map(Ayah.fromJson).toList();
  }

  Future<List<Ayah>> _passage(String path, {required bool auth}) async {
    final data = await _api.get(path, auth: auth);
    final map = asMap(data);
    final list = map.containsKey('ayahs') ? map['ayahs'] : data;
    return asList(list).map(Ayah.fromJson).toList();
  }

  Future<List<Ayah>> juz(int juz) => _passage('/quran/juz/$juz', auth: false);

  Future<List<Ayah>> hizb(int hizb) => _passage('/quran/hizb/$hizb', auth: true);

  Future<List<Ayah>> page(int page) => _passage('/quran/pages/$page', auth: true);

  Future<List<TranslationSource>> translationSources({
    String? language,
    String? kind,
  }) async {
    final data = await _api.get('/quran/translations', query: {
      'language': language,
      'kind': kind,
    }, auth: false);
    return asList(asMap(data)['sources']).map(TranslationSource.fromJson).toList();
  }

  Future<SurahTranslation> surahTranslation(String key, int surahId) async {
    final data = await _api.get(
      '/quran/translations/$key/surahs/$surahId',
      auth: false,
    );
    return SurahTranslation.fromJson(data);
  }

  Future<List<QuranBookmark>> bookmarks() async {
    final data = await _api.get('/quran/bookmarks');
    return asList(data).map(QuranBookmark.fromJson).toList();
  }

  Future<void> addBookmark(int ayahId) async {
    await _api.post('/quran/bookmarks', body: {'ayah_id': ayahId});
  }

  Future<void> removeBookmark(int ayahId) async {
    await _api.delete('/quran/bookmarks/$ayahId');
  }

  Future<ReadingProgress> progress() async {
    final data = await _api.get('/quran/progress');
    return ReadingProgress.fromJson(data);
  }

  Future<void> saveProgress({
    required int surahId,
    required int ayahId,
    int? pageNumber,
  }) async {
    await _api.put('/quran/progress', body: {
      'surah_id': surahId,
      'ayah_id': ayahId,
      'page_number': ?pageNumber,
    });
  }

  Future<List<int>> search(String query, {int limit = 20}) async {
    final data = await _api.get('/quran/search', query: {
      'q': query,
      'limit': limit,
    }, auth: false);
    return asList(data).map((item) => asInt(asMap(item)['id'])).toList();
  }

  /// Curated fallback reciters (everyayah.com). Every directory was verified
  /// live; names and styles are shown verbatim with the source credited.
  static const fallbackReciters = <QuranReciter>[
    QuranReciter(
      id: 'alafasy',
      name: 'Mishary Rashid Alafasy',
      arabicName: 'مشاري راشد العفاسي',
      style: 'Murattal · 128 kbps',
      directory: 'Alafasy_128kbps',
    ),
    QuranReciter(
      id: 'abdulbasit',
      name: 'Abdul Basit Abdul Samad',
      arabicName: 'عبد الباسط عبد الصمد',
      style: 'Murattal · 192 kbps',
      directory: 'Abdul_Basit_Murattal_192kbps',
    ),
    QuranReciter(
      id: 'sudais',
      name: 'Abdur-Rahman As-Sudais',
      arabicName: 'عبد الرحمن السديس',
      style: 'Murattal · 192 kbps',
      directory: 'Abdurrahmaan_As-Sudais_192kbps',
    ),
    QuranReciter(
      id: 'minshawi',
      name: 'Muhammad Siddiq Al-Minshawi',
      arabicName: 'محمد صديق المنشاوي',
      style: 'Murattal · 128 kbps',
      directory: 'Minshawy_Murattal_128kbps',
    ),
    QuranReciter(
      id: 'husary',
      name: 'Mahmoud Khalil Al-Husary',
      arabicName: 'محمود خليل الحصري',
      style: 'Murattal · 128 kbps',
      directory: 'Husary_128kbps',
    ),
    QuranReciter(
      id: 'muaiqly',
      name: 'Maher Al Muaiqly',
      arabicName: 'ماهر المعيقلي',
      style: 'Murattal · 128 kbps',
      directory: 'MaherAlMuaiqly128kbps',
    ),
    QuranReciter(
      id: 'dosari',
      name: 'Yasir Al-Dosari',
      arabicName: 'ياسر الدوسري',
      style: 'Murattal · 128 kbps',
      directory: 'Yasser_Ad-Dussary_128kbps',
    ),
  ];

  /// Reciters available for ayah-by-ayah recitation. Prefers the API catalogue
  /// when it is populated, otherwise falls back to [fallbackReciters].
  Future<List<QuranReciter>> reciters() async {
    try {
      final data = await _api.get('/quran/reciters', auth: false);
      final items = <QuranReciter>[];
      for (final raw in asList(data)) {
        final json = asMap(raw);
        final name = asString(json['name']) ?? '';
        final identifier = (asString(json['identifier']) ?? '').trim();
        final apiId = asInt(json['reciter_id'], asInt(json['id']));
        if (name.isEmpty || apiId == 0) continue;
        items.add(QuranReciter(
          id: 'api-$apiId',
          name: name,
          arabicName: asString(json['arabic_name']) ?? '',
          style: asString(json['style']) ??
              asString(json['description']) ??
              'Recitation',
          directory: identifier,
          apiId: apiId,
        ));
      }
      if (items.isNotEmpty) return items;
    } catch (_) {
      // Catalogue unavailable: use the bundled curated list.
    }
    return fallbackReciters;
  }

  /// Full-surah reciter catalogue from `/quran/audio/chapter-reciters`: the
  /// Quran Foundation chapter reciters merged with the MP3Quran.net catalogue.
  Future<List<QuranReciter>> chapterReciters() async {
    final data = await _api.get('/quran/audio/chapter-reciters', auth: false);
    final items = <QuranReciter>[];
    final seen = <int>{};
    for (final raw in asList(data)) {
      final json = asMap(raw);
      final name = asString(json['name']) ?? '';
      // `/quran/audio/chapter/{surah}?reciter=` expects the catalogue `id`
      // (for Quran Foundation chapter reciters `reciter_id` is a different
      // mapping id and collides between recitations).
      final apiId = asInt(json['id'], asInt(json['reciter_id']));
      if (name.isEmpty || apiId == 0 || !seen.add(apiId)) continue;
      if (json.containsKey('is_active') && !asBool(json['is_active'], true)) {
        continue;
      }
      items.add(QuranReciter(
        id: 'chapter-$apiId',
        name: name,
        arabicName: asString(json['arabic_name']) ?? '',
        style: asString(json['description']) ??
            asString(json['style']) ??
            'Recitation',
        directory: asString(json['identifier']) ?? '',
        apiId: apiId,
        audioType: 'chapter',
        qirat: asString(json['qirat']) ?? '',
        source: asString(json['source']) ?? asString(json['provider']) ?? '',
      ));
    }
    return items;
  }

  /// Playable audio URL for a full surah from a chapter reciter.
  Future<String> chapterAudio(int surahId, int reciterId) async {
    final data = await _api.get(
      '/quran/audio/chapter/$surahId',
      query: {'reciter': reciterId},
      auth: false,
    );
    final url = (asString(asMap(data)['audio_url']) ?? '').trim();
    if (url.isEmpty) {
      throw StateError('No audio URL for surah $surahId');
    }
    return url;
  }

  /// Per-ayah audio URLs for one reciter and surah, as served by the API
  /// (Quran Foundation). Keyed by ayah number.
  Future<Map<int, String>> surahAudio(int surahId, int reciterId) async {
    final data = await _api.get(
      '/quran/audio/surah/$surahId',
      query: {'reciter': reciterId},
      auth: false,
    );
    final urls = <int, String>{};
    for (final raw in asList(data)) {
      final json = asMap(raw);
      final ayah = asInt(json['ayah_number']);
      final url = asString(json['audio_url']);
      if (ayah > 0 && url != null && url.trim().isNotEmpty) {
        urls[ayah] = url.trim();
      }
    }
    return urls;
  }

  Future<KhatmPlan?> khatm() async {
    final data = await _api.get('/quran/khatm');
    final plan = asMap(data)['plan'];
    return plan == null ? null : KhatmPlan.fromJson(plan);
  }

  Future<KhatmPlan> setKhatm({required int targetDays, String? startDate}) async {
    final data = await _api.put('/quran/khatm', body: {
      'targetDays': targetDays,
      'startDate': ?startDate,
    });
    return KhatmPlan.fromJson(asMap(data)['plan']);
  }

  /// Sets the absolute total of pages read so far.
  Future<KhatmPlan> updateKhatmProgress(int completedPages) async {
    final data = await _api.post('/quran/khatm/progress', body: {
      'completedPages': completedPages,
    });
    return KhatmPlan.fromJson(asMap(data)['plan']);
  }

  Future<void> deleteKhatm() async {
    await _api.delete('/quran/khatm');
  }
}
