import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../services/quran_audio.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/mushaf.dart';

/// Remembers the reader's chosen translation/tafsir and reciter between visits.
abstract final class QuranPrefs {
  static String? sourceKey;
  static String? reciterId;
  static bool showTranslation = true;
}

const _languageNames = <String, String>{
  'en': 'English',
  'ar': 'Arabic',
  'fr': 'French',
  'yo': 'Yoruba',
  'ha': 'Hausa',
};

class _BrowseData {
  const _BrowseData({required this.surahs, required this.progress, required this.bookmarks});

  final List<Surah> surahs;
  final ReadingProgress? progress;
  final List<QuranBookmark> bookmarks;

  Map<int, Surah> get byId => {for (final surah in surahs) surah.id: surah};
}

class QuranBrowsePage extends StatefulWidget {
  const QuranBrowsePage({super.key});

  @override
  State<QuranBrowsePage> createState() => _QuranBrowsePageState();
}

class _QuranBrowsePageState extends State<QuranBrowsePage> {
  final _quran = const QuranService();
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<_BrowseData> _load() async {
    final surahs = await _quran.surahs();
    ReadingProgress? progress;
    List<QuranBookmark> bookmarks = const [];
    try {
      progress = await _quran.progress();
      bookmarks = await _quran.bookmarks();
    } catch (_) {
      // Browsing works without a session; progress/bookmarks are optional.
    }
    return _BrowseData(surahs: surahs, progress: progress, bookmarks: bookmarks);
  }

  Future<void> _openReader(Surah surah, {int ayah = 1}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => QuranReaderPage(surah: surah, initialAyah: ayah)),
    );
    if (mounted) setState(() {});
  }

  List<Surah> _filter(List<Surah> surahs) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return surahs;
    return surahs.where((surah) {
      return surah.name.toLowerCase().contains(query) ||
          surah.englishName.toLowerCase().contains(query) ||
          surah.arabicName.contains(query) ||
          '${surah.number}' == query;
    }).toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: AsyncView<_BrowseData>(
            load: _load,
            loadingLabel: 'Loading the Qur\'an',
            builder: (context, data, refresh) {
              final results = _filter(data.surahs);
              final progress = data.progress;
              final continueSurah = progress != null && progress.exists
                  ? data.byId[progress.surahId]
                  : null;

              return RefreshIndicator(
                color: AppColors.forest,
                onRefresh: refresh,
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                  children: [
                    const _QuranPageTitle(),
                    const SizedBox(height: 21),
                    TextField(
                      controller: _search,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: 'Search a surah by name or number',
                        prefixIcon: const Icon(CupertinoIcons.search),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _search.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(CupertinoIcons.xmark_circle_fill),
                              ),
                      ),
                    ),
                    if (continueSurah != null) ...[
                      const SizedBox(height: 20),
                      _ContinueCard(
                        surah: continueSurah,
                        onTap: () => _openReader(continueSurah),
                      ),
                    ],
                    if (QuranPrefs.sourceKey != null) ...[
                      const SizedBox(height: 14),
                      _SourceBanner(keyName: QuranPrefs.sourceKey!),
                    ],
                    const SizedBox(height: 26),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Surahs',
                            style: TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
                        Text('${results.length} of ${data.surahs.length}',
                            style: const TextStyle(
                                color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (results.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: EmptyHint(
                            message: 'No surah matches that search. Try the English or Arabic name.'),
                      )
                    else
                      ...results.map((surah) => QuranSurahTile(
                            number: surah.number,
                            name: surah.name,
                            arabic: surah.arabicName,
                            verses: surah.ayahCount,
                            onTap: () => _openReader(surah),
                          )),
                  ],
                ),
              );
            },
          ),
        ),
      );
}

class _QuranPageTitle extends StatelessWidget {
  const _QuranPageTitle();

  @override
  Widget build(BuildContext context) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('YOUR RECITATION',
              style: TextStyle(
                  color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
          SizedBox(height: 7),
          Text("Qur'an",
              style: TextStyle(
                  color: AppColors.ink, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.8)),
        ],
      );
}

class _SourceBanner extends StatelessWidget {
  const _SourceBanner({required this.keyName});
  final String keyName;

  @override
  Widget build(BuildContext context) => Row(children: [
        const Icon(CupertinoIcons.text_bubble, color: AppColors.forest, size: 15),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Reading with $keyName',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ),
      ]);
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.surah, required this.onTap});

  final Surah surah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.deepForest,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(CupertinoIcons.book, color: AppColors.gold, size: 30),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('CONTINUE READING',
                        style: TextStyle(
                            color: AppColors.mint,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1)),
                    const SizedBox(height: 6),
                    Text('Surah ${surah.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Resume where you left off',
                        style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  ]),
                ),
                const Icon(CupertinoIcons.chevron_right, color: Colors.white70, size: 17),
              ],
            ),
          ),
        ),
      );
}

class QuranSurahTile extends StatelessWidget {
  final int number;
  final String name;
  final String arabic;
  final int verses;
  final VoidCallback onTap;

  const QuranSurahTile({
    super.key,
    required this.number,
    required this.name,
    required this.arabic,
    required this.verses,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(12)),
                  child: Text('$number',
                      style: const TextStyle(color: AppColors.forest, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 5),
                    Text('$verses verses',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ]),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: Text(arabic,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                            fontFamily: 'Amiri',
                            color: AppColors.forest,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 9),
                const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 16),
              ],
            ),
          ),
        ),
      );
}

/* -------------------------------------------------------------------------- */
/*                                   Reader                                   */
/* -------------------------------------------------------------------------- */

class _ReaderData {
  const _ReaderData({
    required this.ayahs,
    required this.sources,
    required this.translation,
    required this.bookmarks,
    required this.reciters,
  });

  final List<Ayah> ayahs;
  final List<TranslationSource> sources;
  final SurahTranslation? translation;
  final Set<int> bookmarks;
  final List<QuranReciter> reciters;
}

class QuranReaderPage extends StatefulWidget {
  const QuranReaderPage({super.key, required this.surah, this.initialAyah = 1});

  final Surah surah;
  final int initialAyah;

  @override
  State<QuranReaderPage> createState() => _QuranReaderPageState();
}

class _QuranReaderPageState extends State<QuranReaderPage> {
  final _quran = const QuranService();
  final _audio = QuranAudioController();
  late Future<_ReaderData> _future;
  bool _showTranslation = QuranPrefs.showTranslation;
  Set<int> _bookmarks = {};
  int? _selectedAyah;

  @override
  void initState() {
    super.initState();
    _selectedAyah = widget.initialAyah;
    _future = _load(saveProgressOnOpen: true);
  }

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }

  Future<_ReaderData> _load({bool saveProgressOnOpen = false}) async {
    final ayahs = await _quran.ayahs(widget.surah.id);

    List<TranslationSource> sources = const [];
    SurahTranslation? translation;
    try {
      sources = await _quran.translationSources();
      final key = _resolveSourceKey(sources);
      if (key != null) {
        QuranPrefs.sourceKey = key;
        translation = await _quran.surahTranslation(key, widget.surah.id);
      }
    } catch (_) {
      // The Arabic text still renders if translations are unavailable.
    }

    final bookmarks = <int>{};
    try {
      for (final bookmark in await _quran.bookmarks()) {
        bookmarks.add(bookmark.ayahId);
      }
    } catch (_) {}

    if (saveProgressOnOpen && ayahs.isNotEmpty) {
      final target = ayahs.firstWhere(
        (ayah) => ayah.ayahNumber == widget.initialAyah,
        orElse: () => ayahs.first,
      );
      _quran
          .saveProgress(surahId: widget.surah.id, ayahId: target.id, pageNumber: widget.surah.pageNumber)
          .catchError((Object _) {});
    }

    final reciters = await _quran.reciters();
    _audio.configure(
      surahNumber: widget.surah.number,
      ayahs: ayahs,
      reciters: reciters,
      preferredReciterId: QuranPrefs.reciterId,
    );

    _bookmarks = bookmarks;
    return _ReaderData(
      ayahs: ayahs,
      sources: sources,
      translation: translation,
      bookmarks: bookmarks,
      reciters: reciters,
    );
  }

  String? _resolveSourceKey(List<TranslationSource> sources) {
    if (sources.isEmpty) return null;
    final preferred = QuranPrefs.sourceKey;
    if (preferred != null && sources.any((source) => source.key == preferred)) {
      return preferred;
    }
    const preferredOrder = ['english_saheeh', 'english_rwwad', 'english_hilali_khan', 'english_yacob'];
    for (final key in preferredOrder) {
      if (sources.any((source) => source.key == key)) return key;
    }
    final english = sources.where((source) => source.language == 'en' && !source.isTafsir);
    if (english.isNotEmpty) return english.first.key;
    return sources.first.key;
  }

  Future<void> _toggleBookmark(Ayah ayah) async {
    final saved = _bookmarks.contains(ayah.id);
    setState(() {
      if (saved) {
        _bookmarks.remove(ayah.id);
      } else {
        _bookmarks.add(ayah.id);
      }
    });
    try {
      if (saved) {
        await _quran.removeBookmark(ayah.id);
      } else {
        await _quran.addBookmark(ayah.id);
      }
      if (!mounted) return;
      showSnack(context, saved ? 'Bookmark removed' : 'Ayah bookmarked');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (saved) {
          _bookmarks.add(ayah.id);
        } else {
          _bookmarks.remove(ayah.id);
        }
      });
      showErrorSnack(context, error);
    }
  }

  void _onAyahTap(Ayah ayah) {
    if (_selectedAyah != ayah.ayahNumber) {
      setState(() {
        _selectedAyah = ayah.ayahNumber;
      });
    }
    _quran
        .saveProgress(
          surahId: widget.surah.id,
          ayahId: ayah.id,
          pageNumber: widget.surah.pageNumber,
        )
        .catchError((Object _) {});
  }

  void _onPlayAyah(Ayah ayah, int index) {
    _onAyahTap(ayah);
    if (_audio.currentIndex == index) {
      _audio.toggle();
    } else {
      _audio.playAyah(index);
    }
  }

  Future<void> _pickSource(List<TranslationSource> sources) async {
    final selected = await showModalBottomSheet<TranslationSource>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (_) => _SourcePicker(sources: sources, selectedKey: QuranPrefs.sourceKey),
    );
    if (selected == null || !mounted) return;
    QuranPrefs.sourceKey = selected.key;
    setState(() {
      _future = _load();
    });
  }

  Future<void> _pickReciter(List<QuranReciter> reciters) async {
    final selected = await showModalBottomSheet<QuranReciter>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (_) => _ReciterPicker(
        reciters: reciters,
        selectedId: _audio.reciter.id,
      ),
    );
    if (selected == null || !mounted) return;
    QuranPrefs.reciterId = selected.id;
    await _audio.selectReciter(selected);
  }

  @override
  Widget build(BuildContext context) {
    final surah = widget.surah;
    return Scaffold(
      backgroundColor: const Color(0xFFEAE0CA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAE0CA),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(surah.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
            Text(surah.arabicName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'Amiri', color: AppColors.forest, fontSize: 14)),
          ],
        ),
        centerTitle: true,
      ),
      body: AsyncView<_ReaderData>(
        key: ValueKey(_future),
        load: () => _future,
        loadingLabel: 'Opening Surah ${surah.name}',
        builder: (context, data, refresh) {
          final translation = data.translation;
          final audioKey = ValueKey('${surah.id}-${data.ayahs.length}');
          return Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 370;
                    final pageMargin = compact ? 10.0 : 14.0;
                    final innerPad = compact ? 18.0 : 24.0;
                    final arabicSize = compact ? 21.5 : 24.0;
                    return ListView(
                      padding: EdgeInsets.fromLTRB(pageMargin, 6, pageMargin, 22),
                      children: [
                        MushafPageFrame(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(innerPad, 24, innerPad, 26),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SurahCartouche(surah: surah),
                                const SizedBox(height: 14),
                                const OrnamentRule(),
                                if (surah.number != 1 && surah.number != 9)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 16, bottom: 4),
                                    child: Text(
                                      'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                                      textDirection: TextDirection.rtl,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'AmiriQuran',
                                        color: AppColors.deepForest,
                                        fontSize: compact ? 25 : 28,
                                        height: 1.9,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                ListenableBuilder(
                                  key: audioKey,
                                  listenable: _audio,
                                  builder: (context, _) => Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      ...List.generate(data.ayahs.length, (index) {
                                        final ayah = data.ayahs[index];
                                        final playing = _audio.currentIndex == index;
                                        final selected = _selectedAyah == ayah.ayahNumber;
                                        return _AyahVerse(
                                          ayah: ayah,
                                          translation: translation?.translationFor(ayah.ayahNumber),
                                          footnotes: translation?.footnotesFor(ayah.ayahNumber),
                                          arabicSize: arabicSize,
                                          playing: playing,
                                          selected: selected,
                                          loading: playing && _audio.loading,
                                          isPlaying: playing && _audio.playing,
                                          showTranslation: _showTranslation,
                                          bookmarked: _bookmarks.contains(ayah.id),
                                          onSelect: () => _onAyahTap(ayah),
                                          onBookmark: () => _toggleBookmark(ayah),
                                          onPlay: () => _onPlayAyah(ayah, index),
                                        );
                                      }),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const OrnamentRule(),
                                const SizedBox(height: 16),
                                if (translation != null)
                                  _AttributionCard(source: translation.source)
                                else
                                  const EmptyHint(
                                    message:
                                        'Translation unavailable right now. The Arabic text is shown in full.',
                                  ),
                                const SizedBox(height: 12),
                                ListenableBuilder(
                                  listenable: _audio,
                                  builder: (context, _) => Text(
                                    'Recitation: ${_audio.reciter.name} · '
                                    'audio from the Ilm Nafi recitation service',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: AppColors.muted, fontSize: 10.5, height: 1.45),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              _MiniAudioBar(
                audio: _audio,
                onPickReciter: () => _pickReciter(data.reciters),
              ),
              _ReaderControls(
                showTranslation: _showTranslation,
                onTranslation: () {
                  setState(() {
                    _showTranslation = !_showTranslation;
                  });
                  QuranPrefs.showTranslation = _showTranslation;
                },
                onSource: () => _pickSource(data.sources),
                onRefresh: () => setState(() {
                  _future = _load();
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SurahCartouche extends StatelessWidget {
  const _SurahCartouche({required this.surah});

  final Surah surah;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF8ECCF), Color(0xFFEBD6A6), Color(0xFFF3E4C1)],
          ),
          border: Border.all(color: const Color(0xFFB08A46), width: 1.4),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8C6A2F).withValues(alpha: .14),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: const Color(0xFFB08A46).withValues(alpha: .5), width: .9),
          ),
          child: Column(
            children: [
              Text(
                'SURAH ${surah.number}',
                style: const TextStyle(
                  color: Color(0xFF8C6A2F),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  surah.arabicName,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    color: AppColors.deepForest,
                    fontSize: 31,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${surah.name} · ${surah.englishName}',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.deepForest,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${surah.ayahCount} VERSES · ${surah.revelationType.toUpperCase()} · PAGE ${surah.pageNumber}',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF8C6A2F),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .9,
                ),
              ),
            ],
          ),
        ),
      );
}

class _AyahVerse extends StatelessWidget {
  const _AyahVerse({
    required this.ayah,
    required this.translation,
    required this.footnotes,
    required this.arabicSize,
    required this.playing,
    required this.selected,
    required this.loading,
    required this.isPlaying,
    required this.showTranslation,
    required this.bookmarked,
    required this.onSelect,
    required this.onBookmark,
    required this.onPlay,
  });

  final Ayah ayah;
  final String? translation;
  final String? footnotes;
  final double arabicSize;
  final bool playing;
  final bool selected;
  final bool loading;
  final bool isPlaying;
  final bool showTranslation;
  final bool bookmarked;
  final VoidCallback onSelect;
  final VoidCallback onBookmark;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final markerSize = arabicSize + 2;
    final highlighted = playing || selected;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onSelect,
          splashColor: const Color(0xFFB08A46).withValues(alpha: .12),
          highlightColor: const Color(0xFFB08A46).withValues(alpha: .08),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            padding: const EdgeInsets.fromLTRB(8, 9, 8, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: playing
                  ? const Color(0xFFEBD391).withValues(alpha: .42)
                  : selected
                      ? const Color(0xFFB08A46).withValues(alpha: .11)
                      : Colors.transparent,
              border: Border.all(
                color: playing
                    ? const Color(0xFFB08A46).withValues(alpha: .6)
                    : selected
                        ? const Color(0xFFB08A46).withValues(alpha: .28)
                        : Colors.transparent,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontFamily: 'AmiriQuran',
                      color: AppColors.deepForest,
                      fontSize: arabicSize,
                      height: 2.05,
                    ),
                    children: [
                      TextSpan(text: '${ayah.text} '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: AyahMarker(number: ayah.ayahNumber, size: markerSize),
                        ),
                      ),
                    ],
                  ),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.justify,
                ),
                if (ayah.sajdah)
                  const Padding(
                    padding: EdgeInsets.only(top: 2, bottom: 2),
                    child: Text(
                      '۩ SAJDAH',
                      style: TextStyle(
                        color: Color(0xFFB07C2A),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8,
                      ),
                    ),
                  ),
                if (highlighted)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 2),
                    child: Row(
                      children: [
                        _RoundAction(
                          tooltip: isPlaying ? 'Pause recitation' : 'Play this ayah',
                          icon: loading
                              ? CupertinoIcons.hourglass
                              : isPlaying
                                  ? CupertinoIcons.pause_fill
                                  : CupertinoIcons.play_fill,
                          active: playing,
                          busy: loading,
                          onTap: loading ? null : onPlay,
                        ),
                        const SizedBox(width: 4),
                        _RoundAction(
                          tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark this ayah',
                          icon: bookmarked ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
                          active: bookmarked,
                          onTap: onBookmark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Ayah ${ayah.ayahNumber}${playing ? ' · ${isPlaying ? 'playing' : 'paused'}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF8C6A2F),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (showTranslation && translation != null && translation!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: const Color(0xFFB08A46).withValues(alpha: .45),
                          width: 2,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          translation!,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 13,
                            height: 1.55,
                          ),
                        ),
                        if (footnotes != null && footnotes!.trim().isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            footnotes!,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10.5,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.onTap,
    this.busy = false,
  });

  final String tooltip;
  final IconData icon;
  final bool active;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: active ? const Color(0xFF175B51) : const Color(0xFFB08A46).withValues(alpha: .16),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 32,
              height: 32,
              child: Center(
                child: busy
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 1.8, color: Color(0xFF175B51)),
                      )
                    : Icon(
                        icon,
                        size: 15,
                        color: active ? Colors.white : const Color(0xFF8C6A2F),
                      ),
              ),
            ),
          ),
        ),
      );
}

class _AttributionCard extends StatelessWidget {
  const _AttributionCard({required this.source});
  final TranslationSource source;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFBF4E4).withValues(alpha: .8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFB08A46).withValues(alpha: .3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(source.attribution,
              style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.45)),
          if (source.sourceUrl.isNotEmpty) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => launchUrl(Uri.parse(source.sourceUrl)),
              child: Text(source.sourceUrl,
                  softWrap: true,
                  style: const TextStyle(
                      color: AppColors.forest, fontSize: 11.5, decoration: TextDecoration.underline)),
            ),
          ],
        ]),
      );
}

class _SourcePicker extends StatelessWidget {
  const _SourcePicker({required this.sources, required this.selectedKey});

  final List<TranslationSource> sources;
  final String? selectedKey;

  @override
  Widget build(BuildContext context) {
    final languages = <String>{for (final source in sources) source.language}.toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .8,
      maxChildSize: .95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          const Text('Translation & tafsir',
              style: TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Published works are shown verbatim with their source credit.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
          ...languages.map((language) {
            final items = sources.where((source) => source.language == language).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 6),
                child: Text(
                  (_languageNames[language] ?? language).toUpperCase(),
                  style: const TextStyle(
                      color: AppColors.forest,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2),
                ),
              ),
              ...items.map((source) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () => Navigator.pop(context, source),
                    leading: Icon(
                      source.isTafsir ? CupertinoIcons.book_solid : CupertinoIcons.text_bubble,
                      color: source.key == selectedKey ? AppColors.forest : AppColors.muted,
                    ),
                    title: Text(source.title,
                        style: const TextStyle(
                            color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text(
                      '${source.isTafsir ? 'Tafsir' : 'Translation'} · version ${source.version}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
                    ),
                    trailing: source.key == selectedKey
                        ? const Icon(CupertinoIcons.check_mark_circled_solid, color: AppColors.forest)
                        : null,
                  )),
            ]);
          }),
        ],
      ),
    );
  }
}

class _ReciterPicker extends StatelessWidget {
  const _ReciterPicker({required this.reciters, required this.selectedId});

  final List<QuranReciter> reciters;
  final String selectedId;

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .62,
        maxChildSize: .9,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          children: [
            const Text('Reciter',
                style: TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Choose who recites the ayahs. You can switch at any time.',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 10),
            ...reciters.map((reciter) {
              final selected = reciter.id == selectedId;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => Navigator.pop(context, reciter),
                leading: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.forest : AppColors.mist,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(CupertinoIcons.mic_fill,
                      size: 18, color: selected ? Colors.white : AppColors.forest),
                ),
                title: Text(reciter.name,
                    style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 14)),
                subtitle: Text(
                  [if (reciter.arabicName.isNotEmpty) reciter.arabicName, reciter.style].join(' · '),
                  style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.4),
                ),
                trailing: selected
                    ? const Icon(CupertinoIcons.check_mark_circled_solid, color: AppColors.forest)
                    : null,
              );
            }),
            const SizedBox(height: 12),
            const Text(
              'Ayah recitations stream from the Ilm Nafi audio service, with the '
              'everyayah.com CDN as the fallback catalogue.',
              style: TextStyle(color: AppColors.muted, fontSize: 10.5, height: 1.45),
            ),
          ],
        ),
      );
}

class _MiniAudioBar extends StatelessWidget {
  const _MiniAudioBar({required this.audio, required this.onPickReciter});

  final QuranAudioController audio;
  final VoidCallback onPickReciter;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: audio,
        builder: (context, _) {
          final hasError = audio.error != null;
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF175B51), AppColors.deepForest],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: onPickReciter,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(CupertinoIcons.music_note_2, color: AppColors.gold, size: 13),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      audio.reciter.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const Icon(CupertinoIcons.chevron_up, color: Colors.white54, size: 11),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                audio.statusLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: hasError ? const Color(0xFFFFC9A8) : Colors.white70,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Previous ayah',
                      visualDensity: VisualDensity.compact,
                      onPressed: audio.hasPrevious && !audio.loading ? audio.previous : null,
                      icon: Icon(CupertinoIcons.backward_end_fill,
                          size: 18, color: audio.hasPrevious ? Colors.white : Colors.white30),
                    ),
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: Material(
                        color: AppColors.gold,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: audio.toggle,
                          child: Center(
                            child: audio.loading
                                ? const SizedBox(
                                    width: 17,
                                    height: 17,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.1,
                                      color: AppColors.deepForest,
                                    ),
                                  )
                                : Icon(
                                    audio.playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                                    color: AppColors.deepForest,
                                    size: 19,
                                  ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next ayah',
                      visualDensity: VisualDensity.compact,
                      onPressed: audio.hasNext && !audio.loading ? audio.next : null,
                      icon: Icon(CupertinoIcons.forward_end_fill,
                          size: 18, color: audio.hasNext || !audio.hasCurrent ? Colors.white : Colors.white30),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _AudioProgress(audio: audio),
                ),
              ],
            ),
          );
        },
      );
}

class _AudioProgress extends StatelessWidget {
  const _AudioProgress({required this.audio});

  final QuranAudioController audio;

  @override
  Widget build(BuildContext context) {
    if (!audio.hasCurrent) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Container(height: 2.5, color: Colors.white.withValues(alpha: .14)),
      );
    }
    if (audio.loading) {
      return const ClipRRect(
        borderRadius: BorderRadius.all(Radius.circular(4)),
        child: LinearProgressIndicator(
          minHeight: 2.5,
          backgroundColor: Color(0x22FFFFFF),
          color: AppColors.gold,
        ),
      );
    }
    return StreamBuilder<Duration?>(
      stream: audio.durationStream,
      builder: (context, durationSnapshot) {
        final duration = durationSnapshot.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: audio.positionStream,
          builder: (context, positionSnapshot) {
            final position = positionSnapshot.data ?? Duration.zero;
            final total = duration.inMilliseconds;
            final value = total > 0 ? (position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;
            return ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 2.5,
                backgroundColor: Colors.white.withValues(alpha: .14),
                color: AppColors.gold,
              ),
            );
          },
        );
      },
    );
  }
}

class _ReaderControls extends StatelessWidget {
  const _ReaderControls({
    required this.showTranslation,
    required this.onTranslation,
    required this.onSource,
    required this.onRefresh,
  });

  final bool showTranslation;
  final VoidCallback onTranslation;
  final VoidCallback onSource;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFFFFFCF4),
        elevation: 8,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
            child: Row(
              children: [
                IconButton(
                  onPressed: onSource,
                  icon: const Icon(CupertinoIcons.text_bubble, color: AppColors.forest),
                  tooltip: 'Translation & tafsir',
                ),
                Expanded(
                  child: Material(
                    color: showTranslation ? AppColors.mist : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: onTranslation,
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: showTranslation ? AppColors.forest.withValues(alpha: .35) : AppColors.line,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              showTranslation
                                  ? CupertinoIcons.text_bubble_fill
                                  : CupertinoIcons.text_bubble,
                              size: 14,
                              color: AppColors.forest,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                showTranslation ? 'Translation on' : 'Arabic only',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.forest,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onRefresh,
                  icon: const Icon(CupertinoIcons.refresh, color: AppColors.forest),
                  tooltip: 'Reload surah',
                ),
              ],
            ),
          ),
        ),
      );
}
