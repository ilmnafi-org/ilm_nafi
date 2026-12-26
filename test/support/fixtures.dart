import 'dart:convert';
import 'dart:math' as math;

import 'fake_api.dart';

const userJson = <String, dynamic>{
  'id': 'u-1',
  'email': 'amina@example.com',
  'name': 'Amina Yusuf',
  'email_verified': true,
  'status': 'active',
};

final prayerTimeJson = <String, dynamic>{
  'utc': DateTime.now().toUtc().toIso8601String(),
  'local': '05:30',
};

final settingsJson = <String, dynamic>{
  'prayer': {
    'latitude': 6.5244,
    'longitude': 3.3792,
    'method': 'MWL',
    'asr': 'standard',
    'highLatitude': 'middle_of_night',
    'elevation': 0,
    'imsakOffset': 0,
    'alerts': {'enabled': true, 'beforeMinutes': 30},
  },
  'timezone': 'Africa/Lagos',
  'explicit_content_filter': false,
};

Map<String, dynamic> prayerTodayJson() => {
      'date': '2026-12-25',
      'timezone': 'Africa/Lagos',
      'method': 'MWL',
      'asr': 'standard',
      'highLatitude': 'middle_of_night',
      'times': {
        'imsak': {'utc': prayerTimeJson['utc'], 'local': '05:10'},
        'fajr': {'utc': prayerTimeJson['utc'], 'local': '05:30'},
        'sunrise': {'utc': prayerTimeJson['utc'], 'local': '06:44'},
        'dhuhr': {'utc': prayerTimeJson['utc'], 'local': '12:40'},
        'asr': {'utc': prayerTimeJson['utc'], 'local': '16:05'},
        'maghrib': {'utc': prayerTimeJson['utc'], 'local': '18:34'},
        'isha': {'utc': prayerTimeJson['utc'], 'local': '19:48'},
      },
      'next': {
        'name': 'asr',
        'at': DateTime.now().add(const Duration(hours: 2)).toUtc().toIso8601String(),
        'local': '16:05',
        'inSeconds': 7200,
      },
    };

final surahJson = <String, dynamic>{
  'id': 112,
  'number': 112,
  'name': 'Al-Ikhlas',
  'arabic_name': 'الإخلاص',
  'english_name': 'Sincerity',
  'revelation_type': 'Meccan',
  'ayah_count': 4,
  'page_number': 604,
};

final surahsJson = <dynamic>[surahJson];

final ayahsJson = <dynamic>[
  {
    'id': 6221,
    'surah_id': 112,
    'ayah_number': 1,
    'text': 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
    'juz_number': 30,
    'page_number': 604,
    'sajdah': false,
  },
  {
    'id': 6222,
    'surah_id': 112,
    'ayah_number': 2,
    'text': 'ٱللَّهُ ٱلصَّمَدُ',
    'juz_number': 30,
    'page_number': 604,
    'sajdah': false,
  },
  {
    'id': 6223,
    'surah_id': 112,
    'ayah_number': 3,
    'text': 'لَمْ يَلِدْ وَلَمْ يُولَدْ',
    'juz_number': 30,
    'page_number': 604,
    'sajdah': false,
  },
  {
    'id': 6224,
    'surah_id': 112,
    'ayah_number': 4,
    'text': 'وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌ',
    'juz_number': 30,
    'page_number': 604,
    'sajdah': true,
  },
];

final translationSourceJson = <String, dynamic>{
  'key': 'english_saheeh',
  'kind': 'translation',
  'language': 'en',
  'title': 'Saheeh International',
  'version': '1.0',
  'attribution': 'Translation © QuranEnc.com. Shown verbatim.',
  'sourceUrl': 'https://quranenc.com/en/browse/english_saheeh',
};

final translationSourcesJson = <String, dynamic>{
  'sources': [translationSourceJson],
};

final surahTranslationJson = <String, dynamic>{
  'key': 'english_saheeh',
  'surah': 112,
  'source': translationSourceJson,
  'ayahs': [
    {'ayah': 1, 'text': 'Say, "He is Allah, [who is] One,"', 'footnotes': null},
    {'ayah': 2, 'text': 'Allah, the Eternal Refuge.', 'footnotes': 'A footnote.'},
    {'ayah': 3, 'text': 'He neither begets nor is born,', 'footnotes': null},
    {'ayah': 4, 'text': 'Nor is there to Him any equivalent."', 'footnotes': null},
  ],
};

Map<String, dynamic> khatmPlanJson({
  bool finished = false,
  bool voracious = false,
}) =>
    {
      'targetDays': 30,
      'startDate': '2026-12-01',
      'pagesPerDay': 20.14,
      'completedPages': finished ? 604 : 120,
      'totalPages': 604,
      'percent': finished ? 100.0 : 19.87,
      'dayIndex': finished ? 30 : 6,
      'todayPortion': finished
          ? null
          : {
              'fromPage': 121,
              'toPage': 140,
              'pages': 20,
            },
      'status': finished ? 'finished' : 'on_track',
      'remainingPages': finished ? 0 : 484,
    };

final scholarshipJson = <String, dynamic>{
  'id': 1,
  'slug': 'king-abdulaziz-full-scholarship',
  'title':
      'King Abdulaziz University Full Merit Scholarship for International Graduate Students in Islamic Studies and Computer Science',
  'provider': 'King Abdulaziz University — Deanship of Graduate Studies and International Admissions Office',
  'host_country': 'Saudi Arabia and United Arab Emirates Joint Programme',
  'study_levels': ['bachelor', 'master', 'phd', 'postdoc', 'diploma'],
  'funding_summary':
      'Full tuition, monthly stipend, housing allowance, medical insurance and annual return airfare for the entire duration of study.',
  'description': 'A long description.',
  'eligibility_summary': 'Open to international students.',
  'deadline_text': '15 January 2027',
  'status': 'open',
  'days_left': 5,
  'official_url':
      'https://admission.princeton.edu/how-to-apply/international-students/graduate-and-professional',
  'source_name': 'Official provider page',
  'source_url':
      'https://www.example-university.edu/admissions/international-graduate-scholarships/terms-and-conditions/full-tuition',
  'verified_at': '2026-12-20',
  'language': 'en',
  'is_featured': true,
};

Map<String, dynamic> scholarshipPageJson([int count = 1]) => {
      'items': List.generate(count, (index) => {...scholarshipJson, 'id': index + 1, 'slug': 'slug-$index'}),
      'total': count,
      'page': 1,
      'limit': 50,
    };

final notificationJson = <String, dynamic>{
  'notifications': [
    {
      'id': 1,
      'type': 'prayer',
      'title': 'Asr is coming up soon',
      'body': 'Asr begins at 16:05 in your timezone. Take a moment to prepare.',
      'read': false,
      'created_at': '2026-12-25T10:00:00Z',
    },
  ],
  'unread_count': 1,
};

const adhkarTodayJson = <String, dynamic>{
  'date': '2026-12-25',
  'morning_completed': true,
  'evening_completed': false,
  'post_salah_completed': false,
  'overall_percent': 33,
};

/// `GET /adhkar/groups` — the themed index the app now renders.
const adhkarGroupsJson = <Map<String, dynamic>>[
  {
    'id': 1,
    'slug': 'morning-evening',
    'name': 'Morning & Evening',
    'arabic_name': 'أذكار الصباح والمساء',
    'description': 'Morning and evening remembrances.',
    'icon': 'wb_sunny',
    'sort_order': 1,
    'category_count': 1,
    'adhkar_count': 24,
  },
  {
    'id': 2,
    'slug': 'sleep',
    'name': 'Sleep & Waking',
    'arabic_name': 'النوم والاستيقاظ',
    'description': 'Waking, sleeping and nighttime remembrances.',
    'icon': 'bedtime',
    'sort_order': 2,
    'category_count': 1,
    'adhkar_count': 2,
  },
  {
    'id': 3,
    'slug': 'prayer',
    'name': 'Prayer',
    'arabic_name': 'الصلاة',
    'description': 'Adhkar around the five daily prayers.',
    'icon': 'mosque',
    'sort_order': 3,
    'category_count': 1,
    'adhkar_count': 1,
  },
];

const adhkarMorningCategoriesJson = <Map<String, dynamic>>[
  {
    'id': 1,
    'name': 'Morning remembrance',
    'arabic_name': 'أذكار الصباح',
    'description': 'Recited after Fajr until sunrise.',
    'icon': 'wb_sunny',
    'sort_order': 1,
    'is_active': 1,
  },
  {
    'id': 2,
    'name': 'Words of remembrance for morning and evening',
    'arabic_name': 'أذكار الصباح والمساء',
    'description': null,
    'icon': null,
    'sort_order': 2,
    'is_active': 1,
  },
];

/// A handler that serves realistic data for every screen in the app.
FakeHandler defaultFakeHandler({
  bool signedIn = true,
  bool offline = false,
  bool khatmFinished = false,
  bool khatmEmpty = true,
}) =>
    (request) {
      if (offline) {
        throw FakeApiError(0, 'NETWORK_ERROR', 'Offline');
      }
      final path = request.path;
      if (path == '/auth/me') return userJson;
      if (path == '/user/settings') return settingsJson;
      if (path == '/prayer/today') return prayerTodayJson();
      if (path == '/prayer/times') return prayerTodayJson();
      if (path == '/prayer/ramadan') {
        throw FakeApiError(404, 'NOT_FOUND', 'No ramadan data');
      }
      if (path == '/notifications') return notificationJson;
      if (path.startsWith('/notifications/')) return {'ok': true};
      if (path == '/auth/logout') return {'ok': true};
      if (path == '/adhkar/progress/today') return adhkarTodayJson;
      if (path == '/adhkar/groups') return adhkarGroupsJson;
      if (path == '/adhkar/groups/1' || path == '/adhkar/groups/morning-evening') {
        return {
          ...adhkarGroupsJson.first,
          'categories': adhkarMorningCategoriesJson,
        };
      }
      if (path.startsWith('/adhkar/groups/')) {
        return {
          ...adhkarGroupsJson.first,
          'categories': adhkarMorningCategoriesJson,
        };
      }
      if (path == '/adhkar/categories') {
        return adhkarMorningCategoriesJson;
      }
      if (path == '/adhkar/categories/1/adhkar') {
        return [
          {
            'id': 1,
            'category_id': 1,
            'title': 'Morning remembrance',
            'arabic_text': 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
            'transliteration': 'Asbahna wa asbahal mulku lillah, walhamdu lillah, la ilaha illallahu wahdahu la sharika lah',
            'translation': 'We have entered a new morning and with it all dominion belongs to Allah. All praise is due to Allah.',
            'repeat_count': 1,
          },
          {
            'id': 2,
            'category_id': 1,
            'title': 'Glorification',
            'arabic_text': 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
            'transliteration': 'Subhanallahi wa bihamdih',
            'translation': 'Glory be to Allah and praise be to Him.',
            'repeat_count': 3,
          },
        ];
      }
      if (path == '/adhkar/1/complete' || path.endsWith('/complete')) {
        return {'completed_count': 1, 'completed': false};
      }
      if (path.startsWith('/adhkar/')) return [];
      if (path == '/dua/categories') {
        return [
          {
            'id': 1,
            'name': 'Guidance and steadfastness',
            'arabic_name': 'الهداية والثبات',
            'description': 'Supplications asking Allah to keep the heart firm upon guidance through every trial.',
            'icon': 'compass',
          },
          {
            'id': 2,
            'name': 'Protection',
            'arabic_name': 'الحفظ والوقاية',
            'description': 'Morning and evening du\'a for protection.',
            'icon': 'shield',
          },
        ];
      }
      if (path == '/dua/categories/1/duas') {
        return [
          {
            'id': 1,
            'category_id': 1,
            'title': 'Dua for guidance',
            'arabic_text': 'اللَّهُمَّ اهْدِنِي فِيمَنْ هَدَيْتَ',
            'transliteration': 'Allahumma ihdini fiman hadayt',
            'translation': 'O Allah, guide me among those You have guided.',
          },
          {
            'id': 2,
            'category_id': 1,
            'title': 'Steadfastness of the heart',
            'arabic_text': 'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ',
            'transliteration': 'Ya Muqallibal qulub, thabbit qalbi ala dinik',
            'translation': 'O Turner of hearts, make my heart firm upon Your religion.',
          },
        ];
      }
      if (path.startsWith('/dua/categories/')) return [];
      if (path == '/dua/slug/guidance') {
        return [
          {
            'id': 1,
            'category_id': 1,
            'title': 'Dua for guidance',
            'arabic_text': 'اللَّهُمَّ اهْدِنِي فِيمَنْ هَدَيْتَ',
            'transliteration': 'Allahumma ihdini fiman hadayt',
            'translation': 'O Allah, guide me among those You have guided.',
          },
        ];
      }
      if (path == '/quran/surahs') return surahsJson;
      if (path == '/quran/surahs/112') return surahJson;
      if (path == '/quran/surahs/112/ayahs') return ayahsJson;
      if (path == '/quran/translations') return translationSourcesJson;
      if (path == '/quran/translations/english_saheeh/surahs/112') return surahTranslationJson;
      if (path == '/quran/bookmarks') return [];
      if (path == '/quran/progress') {
        return {'last_surah_id': 112, 'last_ayah_id': 6221, 'last_page_number': 604};
      }
      if (path == '/quran/reciters') return [];
      if (path == '/quran/audio/surah/112') return [];
      if (path == '/quran/audio/chapter-reciters') {
        return [
          {
            'id': 1,
            'reciter_id': 1,
            'name': 'Abdul Basit Abdul Samad',
            'style': 'Mujawwad',
            'qirat': 'Hafs',
            'description': 'Mujawwad · Hafs',
            'audio_type': 'chapter',
            'source': 'quran_foundation',
            'provider': 'quran_foundation',
            'is_active': 1,
          },
          {
            'id': 100001,
            'reciter_id': 100001,
            'name': 'Ibrahim Al-Akdar',
            'style': 'Murattal',
            'qirat': 'Hafs',
            'description': 'Murattal',
            'audio_type': 'chapter',
            'source': 'mp3quran',
            'provider': 'mp3quran',
            'is_active': 1,
          },
        ];
      }
      if (path == '/quran/audio/chapter/112') {
        return {
          'reciter_id': 1,
          'surah_id': 112,
          'audio_url': 'https://download.quranicaudio.com/qdc/abdul_basit_mujawwad/112.mp3',
        };
      }
      if (path == '/quran/khatm') {
        return {
          'plan': khatmEmpty ? null : khatmPlanJson(finished: khatmFinished),
          'today': {},
        };
      }
      if (path == '/quran/search') return [];
      if (path == '/scholarships/meta') {
        return {
          'countries': ['Saudi Arabia and United Arab Emirates Joint Programme', 'United Kingdom', 'Malaysia'],
          'levels': ['bachelor', 'master', 'phd', 'postdoc'],
          'statuses': ['open', 'closing_soon'],
        };
      }
      if (path == '/scholarships') return scholarshipPageJson(3);
      if (path.startsWith('/scholarships/')) return scholarshipJson;
      if (path == '/hadith/collections') {
        return [
          {
            'name': 'bukhari',
            'titleEn': 'Sahih al-Bukhari',
            'titleAr': 'صحيح البخاري',
            'intro': 'The most authentic collection.',
            'totalHadith': 7291,
            'bookCount': 97,
          },
          {
            'name': 'muslim',
            'titleEn': 'Sahih Muslim',
            'titleAr': 'صحيح مسلم',
            'intro': 'Second most authentic collection.',
            'totalHadith': 7470,
            'bookCount': 57,
          },
        ];
      }
      if (path.contains('/hadiths')) {
        // A book of 25 narrations so the pager has several pages.
        final page = int.tryParse(request.query['page'] ?? '1') ?? 1;
        final limit = int.tryParse(request.query['limit'] ?? '20') ?? 20;
        const total = 25;
        final start = (page - 1) * limit + 1;
        final end = math.min(start + limit - 1, total);
        return {
          'collection': 'bukhari',
          'bookNumber': '1',
          'chapter': null,
          'total': total,
          'page': page,
          'limit': limit,
          'data': [
            for (var number = start; number <= end; number++)
              {
                'id': 'bukhari:1:$number',
                'collection': 'bukhari',
                'bookNumber': '1',
                'hadithNumber': '$number',
                'reference': 'Sahih al-Bukhari $number',
                'chapterNumber': '${(number / 5).ceil()}',
                'chapterTitle': 'How the Divine Revelation started',
                'arabic': 'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى',
                'english':
                    'The reward of deeds depends upon the intentions and every person will get the reward according to what he has intended.',
                'grades': [
                  {'graded_by': null, 'grade': 'Sahih'},
                ],
              },
          ],
        };
      }
      if (path == '/hadith/search') {
        return {
          'data': [
            {
              'id': 'bukhari-1',
              'collection': 'bukhari',
              'bookNumber': '1',
              'hadithNumber': '1',
              'reference': 'Sahih al-Bukhari 1',
              'chapterTitle': 'How the Divine Revelation started',
              'arabic': 'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ',
              'english': 'The reward of deeds depends upon the intentions.',
            },
          ],
        };
      }
      if (path.contains('/books')) {
        final page = int.tryParse(request.query['page'] ?? '1') ?? 1;
        final limit = int.tryParse(request.query['limit'] ?? '50') ?? 50;
        final all = [
          {
            'bookNumber': '1',
            'nameEn': 'Revelation',
            'nameAr': 'كتاب بدء الوحي',
            'hadithStart': 1,
            'hadithEnd': 7,
            'hadithCount': 7,
          },
          {
            'bookNumber': '2',
            'nameEn': 'Belief',
            'nameAr': 'كتاب الإيمان',
            'hadithStart': 8,
            'hadithEnd': 58,
            'hadithCount': 51,
          },
        ];
        final start = math.min((page - 1) * limit, all.length);
        final end = math.min(start + limit, all.length);
        return {
          'collection': 'bukhari',
          'total': all.length,
          'page': page,
          'limit': limit,
          'data': all.sublist(start, end),
        };
      }
      if (path.startsWith('/hadith/')) {
        return {
          'id': 'bukhari-1',
          'collection': 'bukhari',
          'bookNumber': '1',
          'hadithNumber': '1',
          'reference': 'Sahih al-Bukhari 1',
          'chapterTitle': 'How the Divine Revelation started',
          'arabic': 'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ',
          'english': 'The reward of deeds depends upon the intentions.',
        };
      }
      if (path == '/auth/sessions') {
        return [
          {
            'id': 's-1',
            'device_name': 'Infinix 220333QAG',
            'device_type': 'android',
            'ip_address': '197.210.53.18',
            'current': true,
            'created_at': '2026-12-20T08:15:00Z',
            'expires_at': '2027-01-19T08:15:00Z',
          },
          {
            'id': 's-2',
            'device_name': 'Chrome on Windows 11 Desktop',
            'device_type': 'web',
            'ip_address': '102.89.34.201',
            'current': false,
            'created_at': '2026-12-10T14:40:00Z',
            'expires_at': '2027-01-09T14:40:00Z',
          },
        ];
      }
      return {'ok': true};
    };

/// Seeds a signed-in secure-storage session + cached profile, optionally using
/// the legacy key layout to exercise migration.
String sessionPayload() => jsonEncode({
      'access_token': 'access-token',
      'refresh_token': 'refresh-token',
      'expires_at': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 900,
    });

String profilePayload() => jsonEncode({
      'user': userJson,
      'settings': settingsJson,
    });
