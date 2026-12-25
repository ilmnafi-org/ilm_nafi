import 'package:flutter_test/flutter_test.dart';
import 'package:ilm_nafi/services/quran_service.dart';

import 'support/fake_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(FakeApi.install);

  setUp(() {
    FakeApi.reset((request) {
      if (request.path == '/quran/reciters') {
        return [
          {
            'id': 2,
            'name': 'AbdulBaset AbdulSamad',
            'arabic_name': null,
            'identifier': 'qf_recitation_2',
            'description': 'Murattal recitation',
            'audio_base_url': 'https://verses.quran.foundation/',
            'reciter_id': 2,
            'style': 'Murattal',
          },
          {
            'id': 1,
            'name': 'AbdulBaset AbdulSamad',
            'identifier': 'qf_recitation_1',
            'reciter_id': 1,
            'style': 'Mujawwad',
          },
        ];
      }
      if (request.path == '/quran/audio/surah/112') {
        expect(request.query['reciter'], '2');
        return [
          {
            'ayah_number': 1,
            'audio_url': 'https://verses.quran.foundation/AbdulBaset/Murattal/mp3/112001.mp3',
          },
          {
            'ayah_number': 2,
            'audio_url': 'https://verses.quran.foundation/AbdulBaset/Murattal/mp3/112002.mp3',
          },
        ];
      }
      return {'ok': true};
    });
  });

  test('prefers the API reciter catalogue and keeps the reciter ids', () async {
    final reciters = await const QuranService().reciters();
    expect(reciters.length, 2);
    expect(reciters.first.id, 'api-2');
    expect(reciters.first.apiId, 2);
    expect(reciters.first.style, 'Murattal');
    expect(reciters.last.apiId, 1);
  });

  test('maps per-ayah audio URLs by ayah number', () async {
    final audio = await const QuranService().surahAudio(112, 2);
    expect(audio[1], 'https://verses.quran.foundation/AbdulBaset/Murattal/mp3/112001.mp3');
    expect(audio[2], contains('112002.mp3'));
    expect(audio[3], isNull);
    expect(FakeApi.requests.any((request) => request.path == '/quran/audio/surah/112'), isTrue);
  });
}
