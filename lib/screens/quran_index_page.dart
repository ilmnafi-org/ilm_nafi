import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';
import 'quran_reader_page.dart';

/// Well-known start of each juz in the Madani mushaf. Used only to label the
/// index; the verses themselves always come from the API.
const juzStarts = <int, String>{
  1: 'Al-Fatihah 1:1',
  2: 'Al-Baqarah 2:142',
  3: 'Al-Baqarah 2:253',
  4: 'Aal-Imran 3:93',
  5: 'An-Nisa 4:24',
  6: 'An-Nisa 4:148',
  7: 'Al-Ma\'idah 5:82',
  8: 'Al-An\'am 6:111',
  9: 'Al-A\'raf 7:88',
  10: 'Al-Anfal 8:41',
  11: 'At-Tawbah 9:93',
  12: 'Hud 11:6',
  13: 'Yusuf 12:53',
  14: 'Al-Hijr 15:1',
  15: 'Al-Isra 17:1',
  16: 'Al-Kahf 18:75',
  17: 'Al-Anbiya 21:1',
  18: 'Al-Mu\'minun 23:1',
  19: 'Al-Furqan 25:21',
  20: 'An-Naml 27:56',
  21: 'Al-Ankabut 29:46',
  22: 'Al-Ahzab 33:31',
  23: 'Ya-Sin 36:28',
  24: 'Az-Zumar 39:32',
  25: 'Fussilat 41:47',
  26: 'Al-Ahqaf 46:1',
  27: 'Adh-Dhariyat 51:31',
  28: 'Al-Mujadilah 58:1',
  29: 'Al-Mulk 67:1',
  30: 'An-Naba 78:1',
};

/// Browse the Qur'an by juz', hizb or mushaf page.
class QuranIndexPage extends StatefulWidget {
  const QuranIndexPage({super.key});

  @override
  State<QuranIndexPage> createState() => _QuranIndexPageState();
}

class _QuranIndexPageState extends State<QuranIndexPage> {
  final _page = TextEditingController();
  int _tab = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _openJuz(int juz) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuranPassagePage(
        title: 'Juz $juz',
        subtitle: juzStarts[juz] ?? 'Juz $juz',
        load: () => const QuranService().juz(juz),
      ),
    ));
  }

  void _openHizb(int hizb) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuranPassagePage(
        title: 'Hizb $hizb',
        subtitle: 'One half of a juz\'',
        load: () => const QuranService().hizb(hizb),
      ),
    ));
  }

  void _openPage(int page) {
    if (page < 1 || page > 604) {
      showSnack(context, 'Mushaf pages run from 1 to 604.');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuranPassagePage(
        title: 'Page $page',
        subtitle: 'Madani mushaf',
        load: () => const QuranService().page(page),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(children: [
                CircleIconButton(
                    icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                const Expanded(
                  child: Text('Qur\'an index',
                      style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(children: [
                for (final entry in const {0: 'Juz\'', 1: 'Hizb', 2: 'Page'}.entries)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _tab = entry.key),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _tab == entry.key ? AppColors.forest : AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _tab == entry.key ? AppColors.forest : AppColors.line),
                          ),
                          child: Text(entry.value,
                              style: TextStyle(
                                  color: _tab == entry.key ? Colors.white : AppColors.ink,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
            if (_tab == 2)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _page,
                      keyboardType: TextInputType.number,
                      onSubmitted: (value) => _openPage(int.tryParse(value.trim()) ?? 0),
                      decoration: const InputDecoration(
                        labelText: 'Jump to page (1–604)',
                        prefixIcon: Icon(CupertinoIcons.number),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () => _openPage(int.tryParse(_page.text.trim()) ?? 0),
                    style: FilledButton.styleFrom(minimumSize: const Size(74, 54)),
                    child: const Text('Open'),
                  ),
                ]),
              ),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 9,
                  mainAxisSpacing: 9,
                  mainAxisExtent: 78,
                ),
                itemCount: _tab == 0 ? 30 : (_tab == 1 ? 60 : 604),
                itemBuilder: (context, index) {
                  final number = index + 1;
                  final selected = _tab == 0 ? number : null;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      if (_tab == 0) {
                        _openJuz(number);
                      } else if (_tab == 1) {
                        _openHizb(number);
                      } else {
                        _openPage(number);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected == number ? AppColors.mist : AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_tab == 0 ? 'Juz $number' : (_tab == 1 ? 'Hizb $number' : 'Page $number'),
                              style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800)),
                          if (_tab == 0) ...[
                            const SizedBox(height: 3),
                            Text(juzStarts[number] ?? '',
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 8.5, height: 1.25)),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      );
}

/// A passage (juz, hizb or page) grouped by surah, with translation when it is
/// reachable and a direct link into the reader.
class QuranPassagePage extends StatefulWidget {
  const QuranPassagePage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.load,
  });

  final String title;
  final String subtitle;
  final Future<List<Ayah>> Function() load;

  @override
  State<QuranPassagePage> createState() => _QuranPassagePageState();
}

class _QuranPassagePageState extends State<QuranPassagePage> {
  final _quran = const QuranService();

  Future<_Passage> _load() async {
    final ayahs = await widget.load();
    final surahIds = <int>{for (final ayah in ayahs) ayah.surahId};
    final surahs = <int, Surah>{};
    final translations = <int, SurahTranslation>{};
    try {
      final sources = await _quran.translationSources();
      final source = sources.firstWhere(
        (item) => item.key == 'english_saheeh',
        orElse: () => sources.firstWhere((item) => item.language == 'en' && !item.isTafsir,
            orElse: () => sources.isEmpty
                ? const TranslationSource(
                    key: '',
                    kind: 'translation',
                    language: 'en',
                    title: '',
                    version: '',
                    attribution: '',
                    sourceUrl: '',
                  )
                : sources.first),
      );
      for (final id in surahIds) {
        try {
          surahs[id] = await _quran.surah(id);
        } catch (_) {}
        if (source.key.isNotEmpty) {
          try {
            translations[id] = await _quran.surahTranslation(source.key, id);
          } catch (_) {}
        }
      }
    } catch (_) {}
    return _Passage(ayahs: ayahs, surahs: surahs, translations: translations);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: AsyncView<_Passage>(
            load: _load,
            loadingLabel: 'Loading ${widget.title}',
            isEmpty: (data) => data.ayahs.isEmpty,
            builder: (context, data, refresh) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Row(children: [
                  CircleIconButton(
                      icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(widget.title,
                          style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 24,
                              fontWeight: FontWeight.w800)),
                      Text(widget.subtitle,
                          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ]),
                  ),
                  Text('${data.ayahs.length} ayahs',
                      style: const TextStyle(
                          color: AppColors.forest,
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 18),
                ..._grouped(data),
              ],
            ),
          ),
        ),
      );

  List<Widget> _grouped(_Passage data) {
    final groups = <int, List<Ayah>>{};
    for (final ayah in data.ayahs) {
      groups.putIfAbsent(ayah.surahId, () => []).add(ayah);
    }
    final widgets = <Widget>[];
    for (final entry in groups.entries) {
      final surah = data.surahs[entry.key];
      final translation = data.translations[entry.key];
      widgets.add(Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 10),
        child: Row(children: [
          Expanded(
            child: Text(
              surah == null ? 'Surah ${entry.key}' : 'Surah ${surah.name}',
              style: const TextStyle(
                  color: AppColors.forest, fontSize: 14, fontWeight: FontWeight.w800),
            ),
          ),
          Text(surah?.arabicName ?? '',
              style: const TextStyle(color: AppColors.forest, fontSize: 13)),
        ]),
      ));
      for (final ayah in entry.value) {
        final text = translation?.translationFor(ayah.ayahNumber) ?? '';
        widgets.add(Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(15, 13, 15, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(ayah.text,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontFamily: 'Amiri',
                    color: AppColors.deepForest,
                    fontSize: 23,
                    height: 1.85,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                    color: AppColors.forest, shape: BoxShape.circle),
                child: Text('${ayah.ayahNumber}',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
              const Spacer(),
              if (surah != null)
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => QuranReaderPage(
                      surah: surah,
                      initialAyah: ayah.ayahNumber,
                    ),
                  )),
                  child: const Text('Open in reader',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                ),
            ]),
            if (text.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(text,
                  style: const TextStyle(color: AppColors.ink, fontSize: 13, height: 1.5)),
            ],
          ]),
        ));
      }
    }
    return widgets;
  }
}

class _Passage {
  const _Passage({
    required this.ayahs,
    required this.surahs,
    required this.translations,
  });

  final List<Ayah> ayahs;
  final Map<int, Surah> surahs;
  final Map<int, SurahTranslation> translations;
}
