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
