import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../services/quran_audio.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';

/// Remembers the reader's chosen translation/tafsir and reciter between visits.
abstract final class QuranPrefs {
  static String? sourceKey;
  static String? reciterId;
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
                        style: const TextStyle(
                            color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 5),
                    Text('$verses verses',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ]),
                ),
                Text(arabic,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                        color: AppColors.forest, fontSize: 18, fontWeight: FontWeight.w700)),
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
  });

  final List<Ayah> ayahs;
  final List<TranslationSource> sources;
  final SurahTranslation? translation;
  final Set<int> bookmarks;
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
  final _audio = QuranAudioController.shared;
  late Future<_ReaderData> _future;
  bool _showTranslation = true;
  Set<int> _bookmarks = {};
  int? _selectedAyah;

  bool _followingNextSurah = false;

  @override
  void initState() {
    super.initState();
    _selectedAyah = widget.initialAyah;
    _audio.addListener(_onAudioChanged);
    _future = _load(saveProgressOnOpen: true);
  }

  @override
  void dispose() {
    _audio.removeListener(_onAudioChanged);
    super.dispose();
  }

  /// When a full-surah recitation finishes and the shared player moves on to
  /// the next surah, follow it with the reader instead of showing old text.
  void _onAudioChanged() {
    if (!mounted || _followingNextSurah) return;
    final current = _audio.surahNumber;
    if (current == 0 || current == widget.surah.number) return;
    if (!_audio.hasCurrent && !_audio.playing && !_audio.loading) return;
    _followingNextSurah = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final next = await _quran.surah(current);
        if (!mounted) return;
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => QuranReaderPage(surah: next)),
        );
      } catch (_) {
        _followingNextSurah = false;
      }
    });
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

    var reciters = const <QuranReciter>[];
    try {
      reciters = await _quran.chapterReciters();
    } catch (_) {
      // Fall back to the ayah catalogue below.
    }
    if (reciters.isEmpty) {
      try {
        reciters = await _quran.reciters();
      } catch (_) {
        reciters = QuranService.fallbackReciters;
      }
    }
    _audio.configure(
      surahNumber: widget.surah.number,
      surahName: widget.surah.name,
      surahArabicName: widget.surah.arabicName,
      ayahs: ayahs,
      reciters: reciters,
      preferredReciterId: QuranPrefs.reciterId,
    );

    _bookmarks = bookmarks;
    return _ReaderData(ayahs: ayahs, sources: sources, translation: translation, bookmarks: bookmarks);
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
      setState(() => _selectedAyah = ayah.ayahNumber);
    }
    _quran
        .saveProgress(
          surahId: widget.surah.id,
          ayahId: ayah.id,
          pageNumber: widget.surah.pageNumber,
        )
        .catchError((Object _) {});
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
    setState(() => _future = _load());
  }

  Future<void> _pickReciter() async {
    final selected = await showModalBottomSheet<QuranReciter>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (_) => _ReciterPicker(
        reciters: _audio.reciters,
        selectedId: _audio.reciter.id,
      ),
    );
    if (selected == null || !mounted) return;
    QuranPrefs.reciterId = selected.id;
    await _audio.selectReciter(selected);
  }

  Future<void> _openPlayer() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ExpandedPlayer(
        audio: _audio,
        onPickReciter: _pickReciter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surah = widget.surah;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F0DF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F0DF),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink),
        ),
        title: Column(
          children: [
            Text(surah.name,
                style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
            Text(surah.arabicName, style: const TextStyle(color: AppColors.forest, fontSize: 12)),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Reciter',
            onPressed: _pickReciter,
            icon: const Icon(CupertinoIcons.mic_fill, color: AppColors.ink),
          ),
          IconButton(
            tooltip: 'Translation or tafsir',
            onPressed: () async {
              final data = await _future;
              if (!mounted) return;
              _pickSource(data.sources);
            },
            icon: const Icon(CupertinoIcons.text_bubble, color: AppColors.ink),
          ),
        ],
      ),
      body: AsyncView<_ReaderData>(
        key: ValueKey(_future),
        load: () => _future,
        loadingLabel: 'Opening Surah ${surah.name}',
        builder: (context, data, refresh) {
          final translation = data.translation;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 13),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'SURAH ${surah.number}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${surah.ayahCount} VERSES · PAGE ${surah.pageNumber}',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2),
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: const Color(0xFFE3D7BF)),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 130),
                  children: [
                    if (surah.number != 1 && surah.number != 9)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 22),
                        child: Text(
                          'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.deepForest,
                              fontSize: 23,
                              height: 1.7,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ...data.ayahs.map((ayah) {
                      final highlighted =
                          ayah.ayahNumber == widget.initialAyah || ayah.ayahNumber == _selectedAyah;
                      return _AyahBlock(
                        ayah: ayah,
                        translation: translation?.translationFor(ayah.ayahNumber),
                        footnotes: translation?.footnotesFor(ayah.ayahNumber),
                        highlighted: highlighted,
                        showTranslation: _showTranslation,
                        bookmarked: _bookmarks.contains(ayah.id),
                        onBookmark: () => _toggleBookmark(ayah),
                        onTap: () => _onAyahTap(ayah),
                      );
                    }),
                    if (translation != null) ...[
                      const SizedBox(height: 10),
                      _AttributionCard(source: translation.source),
                    ] else
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: EmptyHint(
                          message: 'Translation unavailable right now. The Arabic text is shown in full.',
                        ),
                      ),
                  ],
                ),
              ),
              _MiniAudioBar(
                audio: _audio,
                onPickReciter: _pickReciter,
                onOpen: _openPlayer,
              ),
              _ReaderControls(
                showTranslation: _showTranslation,
                onTranslation: () => setState(() => _showTranslation = !_showTranslation),
                onRefresh: () => setState(() => _future = _load()),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AyahBlock extends StatelessWidget {
  const _AyahBlock({
    required this.ayah,
    required this.translation,
    required this.footnotes,
    required this.highlighted,
    required this.showTranslation,
    required this.bookmarked,
    required this.onBookmark,
    required this.onTap,
  });

  final Ayah ayah;
  final String? translation;
  final String? footnotes;
  final bool highlighted;
  final bool showTranslation;
  final bool bookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            color: highlighted ? const Color(0xFFECE5D1) : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: highlighted ? Border.all(color: const Color(0xFFD8CBAE)) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ayah.text,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    color: AppColors.deepForest, fontSize: 26, height: 1.9, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.forest, shape: BoxShape.circle),
                    child: Text('${ayah.ayahNumber}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                  if (ayah.sajdah) ...[
                    const SizedBox(width: 8),
                    const Text('SAJDAH',
                        style: TextStyle(
                            color: AppColors.gold, fontSize: 9, fontWeight: FontWeight.w800)),
                  ],
                  const Spacer(),
                  IconButton(
                    onPressed: onBookmark,
                    visualDensity: VisualDensity.compact,
                    tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark this ayah',
                    icon: Icon(
                      bookmarked ? CupertinoIcons.bookmark_solid : CupertinoIcons.bookmark,
                      color: bookmarked ? AppColors.forest : AppColors.muted,
                      size: 18,
                    ),
                  ),
                ],
              ),
              if (showTranslation && translation != null && translation!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(translation!,
                    style: const TextStyle(color: AppColors.ink, fontSize: 14, height: 1.55)),
                if (footnotes != null && footnotes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(footnotes!,
                      style: const TextStyle(color: AppColors.muted, fontSize: 11, height: 1.45)),
                ],
              ],
            ],
          ),
        ),
      );
}

class _AttributionCard extends StatelessWidget {
  const _AttributionCard({required this.source});
  final TranslationSource source;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(source.attribution,
              style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.45)),
          if (source.sourceUrl.isNotEmpty) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => launchUrl(Uri.parse(source.sourceUrl)),
              child: Text(source.sourceUrl,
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

class _ReaderControls extends StatelessWidget {
  const _ReaderControls({
    required this.showTranslation,
    required this.onTranslation,
    required this.onRefresh,
  });

  final bool showTranslation;
  final VoidCallback onTranslation;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFFFFFCF4),
        elevation: 12,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: onTranslation,
                  icon: Icon(
                    showTranslation ? CupertinoIcons.text_bubble_fill : CupertinoIcons.text_bubble,
                    color: AppColors.forest,
                  ),
                  tooltip: 'Toggle translation',
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: showTranslation ? 1 : 0,
                      minHeight: 5,
                      color: AppColors.gold,
                      backgroundColor: AppColors.mist,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: () => onRefresh(),
                  icon: const Icon(CupertinoIcons.refresh, color: AppColors.forest),
                  tooltip: 'Reload surah',
                ),
              ],
            ),
          ),
        ),
      );
}

class _MiniAudioBar extends StatelessWidget {
  const _MiniAudioBar({
    required this.audio,
    required this.onPickReciter,
    required this.onOpen,
  });

  final QuranAudioController audio;
  final VoidCallback onPickReciter;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: audio,
        builder: (context, _) {
          final hasError = audio.error != null;
          final canStep = audio.hasCurrent && !audio.loading;
          return Material(
            color: const Color(0xFFFFFCF4),
            elevation: 2,
            child: Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFE3D7BF))),
              ),
              child: SafeArea(
                top: false,
                bottom: false,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onOpen,
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) < -60) onOpen();
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 2, 10, 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 34,
                          height: 4,
                          margin: const EdgeInsets.only(top: 3, bottom: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD8CCB4),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Row(
                          children: [
                            _BarStepButton(
                              tooltip: audio.isChapter
                                  ? 'Rewind 10 seconds'
                                  : 'Previous ayah',
                              icon: CupertinoIcons.backward_end_fill,
                              enabled: canStep,
                              onTap: audio.skipPrevious,
                            ),
                            const SizedBox(width: 2),
                            SizedBox(
                              width: 40,
                              height: 40,
                              child: Material(
                                color: AppColors.forest,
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
                                              color: Colors.white,
                                            ),
                                          )
                                        : Icon(
                                            audio.playing
                                                ? CupertinoIcons.pause_fill
                                                : CupertinoIcons.play_fill,
                                            color: Colors.white,
                                            size: 19,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            _BarStepButton(
                              tooltip: audio.isChapter
                                  ? 'Forward 10 seconds'
                                  : 'Next ayah',
                              icon: CupertinoIcons.forward_end_fill,
                              enabled: canStep,
                              onTap: audio.skipNext,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Tooltip(
                                    message: 'Choose reciter',
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: onPickReciter,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 1),
                                        child: Row(
                                          children: [
                                            const Icon(CupertinoIcons.music_note_2,
                                                color: AppColors.forest, size: 12),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                audio.reciter.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: AppColors.ink,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    audio.statusLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: hasError
                                          ? const Color(0xFFB3261E)
                                          : AppColors.muted,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  _AudioProgress(audio: audio, dark: false),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Padding(
                              padding: EdgeInsets.only(left: 2),
                              child: Icon(CupertinoIcons.chevron_up,
                                  color: AppColors.forest, size: 16),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class _BarStepButton extends StatelessWidget {
  const _BarStepButton({
    required this.tooltip,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: enabled ? onTap : null,
              child: Icon(
                icon,
                size: 18,
                color: enabled ? AppColors.forest : AppColors.muted.withValues(alpha: .4),
              ),
            ),
          ),
        ),
      );
}

class _ExpandedPlayer extends StatelessWidget {
  const _ExpandedPlayer({required this.audio, required this.onPickReciter});

  final QuranAudioController audio;
  final VoidCallback onPickReciter;

  static String _duration(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFFFCF4),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
          child: ListenableBuilder(
            listenable: audio,
            builder: (context, _) {
              final canStep = audio.hasCurrent && !audio.loading;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8CCB4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Now reciting',
                            style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w800)),
                      ),
                      IconButton(
                        tooltip: 'Close player',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(CupertinoIcons.chevron_down, color: AppColors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 86,
                    height: 86,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF175B51), AppColors.deepForest],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.deepForest.withValues(alpha: .22),
                          blurRadius: 20,
                          offset: const Offset(0, 9),
                        ),
                      ],
                    ),
                    child: const Icon(CupertinoIcons.music_note_2, color: AppColors.gold, size: 36),
                  ),
                  const SizedBox(height: 14),
                  Text('Surah ${audio.surahName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.ink, fontSize: 21, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    audio.statusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: audio.error != null ? const Color(0xFFB3261E) : AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<Duration?>(
                    stream: audio.durationStream,
                    builder: (context, durationSnapshot) {
                      final duration = durationSnapshot.data ?? Duration.zero;
                      return StreamBuilder<Duration>(
                        stream: audio.positionStream,
                        builder: (context, positionSnapshot) {
                          final position = positionSnapshot.data ?? Duration.zero;
                          final totalMs = duration.inMilliseconds;
                          final positionMs =
                              position.inMilliseconds.clamp(0, totalMs > 0 ? totalMs : 0);
                          final value =
                              totalMs > 0 ? (positionMs / totalMs).clamp(0.0, 1.0) : 0.0;
                          return Column(
                            children: [
                              SizedBox(
                                height: 32,
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    thumbShape:
                                        const RoundSliderThumbShape(enabledThumbRadius: 7),
                                    overlayShape:
                                        const RoundSliderOverlayShape(overlayRadius: 14),
                                    activeTrackColor: AppColors.forest,
                                    inactiveTrackColor: AppColors.mist,
                                    thumbColor: AppColors.forest,
                                  ),
                                  child: Slider(
                                    value: value.toDouble(),
                                    onChanged: audio.hasCurrent && totalMs > 0
                                        ? (value) => audio.seek(
                                              Duration(milliseconds: (value * totalMs).round()),
                                            )
                                        : null,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Row(
                                  children: [
                                    Text(_duration(position),
                                        style: const TextStyle(
                                            color: AppColors.muted, fontSize: 10.5)),
                                    const Spacer(),
                                    Text(_duration(duration),
                                        style: const TextStyle(
                                            color: AppColors.muted, fontSize: 10.5)),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _BigControlButton(
                        tooltip: audio.isChapter ? 'Rewind 10 seconds' : 'Previous ayah',
                        icon: CupertinoIcons.backward_end_fill,
                        size: 50,
                        enabled: canStep,
                        onTap: audio.skipPrevious,
                      ),
                      const SizedBox(width: 22),
                      SizedBox(
                        width: 64,
                        height: 64,
                        child: Material(
                          color: AppColors.forest,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: audio.toggle,
                            child: Center(
                              child: audio.loading
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.4, color: Colors.white),
                                    )
                                  : Icon(
                                      audio.playing
                                          ? CupertinoIcons.pause_fill
                                          : CupertinoIcons.play_fill,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 22),
                      _BigControlButton(
                        tooltip: audio.isChapter ? 'Forward 10 seconds' : 'Next ayah',
                        icon: CupertinoIcons.forward_end_fill,
                        size: 50,
                        enabled: canStep,
                        onTap: audio.skipNext,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Material(
                    color: AppColors.mist,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: onPickReciter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                        child: Row(
                          children: [
                            const Icon(CupertinoIcons.mic_fill,
                                color: AppColors.forest, size: 17),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                audio.reciter.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text('Change',
                                style: TextStyle(
                                    color: AppColors.forest,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(width: 2),
                            const Icon(CupertinoIcons.chevron_right,
                                color: AppColors.forest, size: 14),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
}

class _BigControlButton extends StatelessWidget {
  const _BigControlButton({
    required this.tooltip,
    required this.icon,
    required this.size,
    required this.enabled,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final double size;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: SizedBox(
          width: size,
          height: size,
          child: Material(
            color: AppColors.mist,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: enabled ? onTap : null,
              child: Icon(
                icon,
                size: 24,
                color: enabled ? AppColors.forest : AppColors.muted.withValues(alpha: .4),
              ),
            ),
          ),
        ),
      );
}

class _AudioProgress extends StatelessWidget {
  const _AudioProgress({required this.audio, this.dark = true});

  final QuranAudioController audio;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final track = dark ? Colors.white.withValues(alpha: .14) : AppColors.mist;
    if (!audio.hasCurrent) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Container(height: 3, color: track),
      );
    }
    if (audio.loading) {
      return ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        child: LinearProgressIndicator(
          minHeight: 3,
          backgroundColor: track,
          color: dark ? AppColors.gold : AppColors.forest,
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
                minHeight: 3,
                backgroundColor: track,
                color: dark ? AppColors.gold : AppColors.forest,
              ),
            );
          },
        );
      },
    );
  }
}

class _ReciterPicker extends StatefulWidget {
  const _ReciterPicker({required this.reciters, required this.selectedId});

  final List<QuranReciter> reciters;
  final String selectedId;

  @override
  State<_ReciterPicker> createState() => _ReciterPickerState();
}

class _ReciterPickerState extends State<_ReciterPicker> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<QuranReciter> get _filtered {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.reciters;
    return widget.reciters.where((reciter) {
      return reciter.name.toLowerCase().contains(query) ||
          reciter.arabicName.toLowerCase().contains(query) ||
          reciter.style.toLowerCase().contains(query) ||
          reciter.qirat.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: .85,
        maxChildSize: .95,
        builder: (context, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Reciter',
                      style: TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.reciters.length} reciters available. Choose who recites the surah.',
                    style: const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _search,
                    onChanged: (value) => setState(() => _query = value),
                    style: const TextStyle(color: AppColors.ink, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search reciter',
                      hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
                      prefixIcon: const Icon(CupertinoIcons.search, size: 18, color: AppColors.forest),
                      filled: true,
                      fillColor: AppColors.mist,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text(
                        'No reciter matches that search.',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    )
                  : ListView.builder(
                      controller: controller,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final reciter = items[index];
                        final selected = reciter.id == widget.selectedId;
                        final parts = <String>[];
                        for (final raw in [
                          reciter.arabicName,
                          reciter.style,
                          reciter.qirat,
                        ]) {
                          for (final piece in raw.split('·')) {
                            final token = piece.trim();
                            if (token.isEmpty) continue;
                            final lower = token.toLowerCase();
                            if (parts.any((item) =>
                                item.toLowerCase() == lower ||
                                item.toLowerCase().contains(lower))) {
                              continue;
                            }
                            parts.add(token);
                          }
                        }
                        final details = parts.join(' · ');
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: () => Navigator.pop(context, reciter),
                          leading: Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? AppColors.forest : AppColors.mist,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(CupertinoIcons.mic_fill,
                                size: 17, color: selected ? Colors.white : AppColors.forest),
                          ),
                          title: Text(
                            reciter.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          subtitle: details.isEmpty
                              ? null
                              : Text(
                                  details,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.35),
                                ),
                          trailing: selected
                              ? const Icon(CupertinoIcons.check_mark_circled_solid, color: AppColors.forest)
                              : null,
                        );
                      },
                    ),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}
