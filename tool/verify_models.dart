// Temporary smoke test: parses live API responses with the app's models.
// Run with: dart run tool/verify_models.dart
// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ilm_nafi/models/models.dart';

const base = 'https://api.ilm-naafi.com';
int failures = 0;

Future<void> get(String path, void Function(dynamic data) parse) async {
  try {
    final response = await http.get(Uri.parse('$base$path'));
    final body = jsonDecode(response.body);
    if (body is Map && body['success'] == false) {
      print('FAIL $path -> ${body['error']}');
      failures++;
      return;
    }
    final data = body is Map && body.containsKey('success') ? body['data'] : body;
    parse(data);
    print('ok   $path');
  } catch (error, stack) {
    failures++;
    print('FAIL $path -> $error');
    print(stack.toString().split('\n').take(3).join('\n'));
  }
}

Future<void> main() async {
  await get('/quran/surahs', (data) {
    final surahs = asList(data).map(Surah.fromJson).toList();
    assert(surahs.length == 114, 'expected 114 surahs, got ${surahs.length}');
    assert(surahs.first.ayahCount == 7, 'Fatihah ayah count');
  });

  await get('/quran/surahs/2/ayahs', (data) {
    final ayahs = asList(data).map(Ayah.fromJson).toList();
    assert(ayahs.length == 286, 'expected 286 ayahs, got ${ayahs.length}');
    assert(ayahs.first.id > 0, 'ayah db id');
  });

  await get('/quran/translations', (data) {
    final sources = asList(asMap(data)['sources']).map(TranslationSource.fromJson).toList();
    assert(sources.length >= 14, 'expected 14+ sources, got ${sources.length}');
    assert(sources.any((s) => s.key == 'english_saheeh'), 'english_saheeh present');
    assert(sources.every((s) => s.attribution.isNotEmpty), 'attribution present');
  });

  await get('/quran/translations/english_saheeh/surahs/1', (data) {
    final translation = SurahTranslation.fromJson(data);
    assert(translation.ayahs.length == 7, 'expected 7 translated ayahs');
    assert(translation.translationFor(1).isNotEmpty, 'translation for ayah 1');
    assert(translation.source.attribution.isNotEmpty, 'attribution');
  });

  await get('/hadith/collections', (data) {
    final collections = asList(data).map(HadithCollection.fromJson).toList();
    assert(collections.length == 11, 'expected 11 collections, got ${collections.length}');
  });

  await get('/hadith/collections/bukhari/books?limit=5', (data) {
    final paged = Paged<HadithBook>.fromJson(data, HadithBook.fromJson);
    assert(paged.items.isNotEmpty && paged.total > 0, 'books parsed');
  });

  await get('/hadith/collections/bukhari/books/1/hadiths?limit=2', (data) {
    final paged = Paged<Hadith>.fromJson(data, Hadith.fromJson);
    assert(paged.items.length == 2, 'two hadith');
    assert(paged.items.first.arabic.isNotEmpty, 'arabic text');
    assert(paged.items.first.reference.isNotEmpty, 'reference');
  });

  await get('/hadith/search?q=mercy&limit=3', (data) {
    final results = asList(asMap(data)['data']).map(Hadith.fromJson).toList();
    assert(results.isNotEmpty, 'search results');
  });

  await get('/adhkar/categories', (data) {
    final categories = asList(data).map(AdhkarCategory.fromJson).toList();
    assert(categories.length > 100, 'categories parsed: ${categories.length}');
  });

  await get('/adhkar/categories/1/adhkar', (data) {
    final items = asList(data).map(Dhikr.fromJson).toList();
    assert(items.isNotEmpty && items.first.repeatCount > 0, 'adhkar parsed');
  });

  await get('/dua/categories', (data) {
    final categories = asList(data).map(DuaCategory.fromJson).toList();
    assert(categories.length == 9, 'expected 9 dua categories, got ${categories.length}');
  });

  await get('/dua/slug/guidance', (data) {
    final duas = asList(data).map(Dua.fromJson).toList();
    assert(duas.isNotEmpty && duas.first.arabicText.isNotEmpty, 'duas parsed');
  });

  await get('/prayer/times?lat=6.5244&lon=3.3792&tz=Africa/Lagos', (data) {
    final times = PrayerTimes.fromJson(data);
    assert(times.moment('fajr') != null, 'fajr');
    assert(times.next != null, 'next prayer');
    assert(PrayerTimes.order.every((name) => times.moment(name) != null), 'all five prayers');
  });

  await get('/prayer/ramadan?lat=6.5244&lon=3.3792&tz=Africa/Lagos', (data) {
    final ramadan = RamadanTimes.fromJson(data);
    assert(ramadan.fastingMinutes > 0, 'fasting minutes');
  });

  await get('/scholarships?limit=5', (data) {
    final map = asMap(data);
    final items = asList(map['items']).map(Scholarship.fromJson).toList();
    assert(items.isNotEmpty, 'scholarships parsed');
    assert(items.first.officialUrl.isNotEmpty, 'official url');
  });

  await get('/scholarships/meta', (data) {
    final meta = ScholarshipMeta.fromJson(data);
    assert(meta.countries.isNotEmpty && meta.levels.length == 4, 'meta parsed');
  });

  print(failures == 0 ? '\nALL LIVE PARSING CHECKS PASSED' : '\n$failures CHECK(S) FAILED');
}
