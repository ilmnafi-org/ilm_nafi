import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/local_data.dart';
import '../core/share_utils.dart';
import '../models/models.dart';
import '../services/quran_audio.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/player_widgets.dart';
import '../widgets/reader_settings.dart';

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
              final sourceKey = LocalData.instance.preferredSourceKey;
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
                    if (sourceKey != null) ...[
                      const SizedBox(height: 14),
                      _SourceBanner(keyName: sourceKey),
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
    this.tafsir,
    this.fromCache = false,
  });

  final List<Ayah> ayahs;
  final List<TranslationSource> sources;
  final SurahTranslation? translation;
  final Set<int> bookmarks;
  final SurahTranslation? tafsir;
  final bool fromCache;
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
    final prefs = LocalData.instance;
    unawaited(prefs.ensureLoaded());

    List<Ayah> ayahs;
    var fromCache = false;
    Map<String, dynamic>? cached;
    try {
      ayahs = await _quran.ayahs(widget.surah.id);
    } catch (_) {
      cached = prefs.cachedSurah(widget.surah.number);
      if (cached == null) rethrow;
      ayahs = asList(cached['ayahs']).map(Ayah.fromJson).toList();
      fromCache = true;
    }

    List<TranslationSource> sources = const [];
    SurahTranslation? translation;
    SurahTranslation? tafsir;
    final cachedTranslation = cached?['translation'];
    if (cachedTranslation is Map<String, dynamic>) {
      translation = SurahTranslation.fromJson(cachedTranslation);
    }
    try {
      sources = await _quran.translationSources();
      final key = _resolveSourceKey(sources);
      if (key != null) {
        prefs.preferredSourceKey = key;
        translation ??= await _quran.surahTranslation(key, widget.surah.id);
      }
      final tafsirKey = _resolveTafsirKey(sources);
      if (tafsirKey != null) {
        try {
          tafsir = await _quran.surahTranslation(tafsirKey, widget.surah.id);
        } catch (_) {}
      }
    } catch (_) {
      // The Arabic text still renders if translations are unavailable.
    }

    final bookmarks = <int>{};
    try {
      for (final bookmark in await _quran.bookmarks()) {
        bookmarks.add(bookmark.ayahId);
      }
      prefs.setQuranBookmarkIds(bookmarks);
    } catch (_) {
      bookmarks.addAll(prefs.quranBookmarkIds);
    }

    if (!fromCache) {
      prefs.cacheSurah(
        widget.surah.number,
        ayahs.map((ayah) => ayah.toJson()).toList(),
        translation?.toJson(),
      );
    }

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
      preferredReciterId: prefs.reciterId,
    );

    _bookmarks = bookmarks;
    return _ReaderData(
      ayahs: ayahs,
      sources: sources,
      translation: translation,
      bookmarks: bookmarks,
      tafsir: tafsir,
      fromCache: fromCache,
    );
  }

  String? _resolveSourceKey(List<TranslationSource> sources) {
    if (sources.isEmpty) return null;
    final preferred = LocalData.instance.preferredSourceKey;
    if (preferred != null && sources.any((source) => source.key == preferred)) {
      return preferred;
    }
    final language = LocalData.instance.preferredTranslationLanguage ?? 'en';
    final preferredOrder = switch (language) {
      'fr' => ['french_hameedullah', 'french_montada', 'french_rashid'],
      'ha' => ['hausa_gummi'],
      'yo' => ['yoruba_mikail'],
      'ar' => ['arabic_mokhtasar'],
      _ => ['english_saheeh', 'english_rwwad', 'english_hilali_khan', 'english_yacob'],
    };
    for (final key in preferredOrder) {
      if (sources.any((source) => source.key == key)) return key;
    }
    final matching = sources.where((source) => source.language == language && !source.isTafsir);
    if (matching.isNotEmpty) return matching.first.key;
    final english = sources.where((source) => source.language == 'en' && !source.isTafsir);
    if (english.isNotEmpty) return english.first.key;
    return sources.first.key;
  }

  String? _resolveTafsirKey(List<TranslationSource> sources) {
    final language = LocalData.instance.preferredTranslationLanguage ?? 'en';
    if (language == 'fr') {
      final french = sources.where((source) => source.isTafsir && source.language == 'fr');
      if (french.isNotEmpty) return french.first.key;
    }
    if (language == 'ar') {
      final arabic = sources.where((source) => source.key == 'arabic_mokhtasar');
      if (arabic.isNotEmpty) return 'arabic_mokhtasar';
    }
    final arabic = sources.where((source) => source.key == 'arabic_mokhtasar');
    if (arabic.isNotEmpty) return 'arabic_mokhtasar';
    final anyTafsir = sources.where((source) => source.isTafsir);
    return anyTafsir.isEmpty ? null : anyTafsir.first.key;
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
    LocalData.instance.setQuranBookmarkIds(_bookmarks);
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
      LocalData.instance.setQuranBookmarkIds(_bookmarks);
      showErrorSnack(context, error);
    }
  }

  void _onAyahTap(Ayah ayah) {
    if (_selectedAyah != ayah.ayahNumber) {
      setState(() => _selectedAyah = ayah.ayahNumber);
    }
    LocalData.instance.recordReading(
      1,
      surahNumber: widget.surah.number,
      surahName: widget.surah.name,
    );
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
      builder: (_) => _SourcePicker(
        sources: sources,
        selectedKey: LocalData.instance.preferredSourceKey,
      ),
    );
    if (selected == null || !mounted) return;
    LocalData.instance.preferredSourceKey = selected.key;
    setState(() => _future = _load());
  }

  Future<void> _pickReciter() => showReciterPicker(context);

  Future<void> _openPlayer() async {
    await showQuranPlayer(context);
  }

  Future<void> _openTafsir(_ReaderData data, Ayah ayah) async {
    final tafsir = data.tafsir;
    if (tafsir == null) {
      showSnack(context, 'Tafsir is not available for this surah right now.');
      return;
    }
    final text = tafsir.translationFor(ayah.ayahNumber);
    if (text.trim().isEmpty) {
      showSnack(context, 'No tafsir entry for this ayah.');
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        top: false,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: .6,
          maxChildSize: .92,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
            children: [
              Text('Tafsir · $surahTitle',
                  style: const TextStyle(
                      color: AppColors.forest,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1)),
              const SizedBox(height: 8),
              Text('Ayah ${ayah.ayahNumber}',
                  style: const TextStyle(
                      color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Text(ayah.text,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      color: AppColors.deepForest,
                      fontSize: 24 * LocalData.instance.arabicScale,
                      height: 1.9,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Text(text,
                  textDirection:
                      tafsir.source.language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                  textAlign: tafsir.source.language == 'ar' ? TextAlign.right : TextAlign.left,
                  style: TextStyle(
                      fontFamily: tafsir.source.language == 'ar' ? 'Amiri' : null,
                      color: AppColors.ink,
                      fontSize: 14.5,
                      height: 1.7)),
              const SizedBox(height: 16),
              _AttributionCard(source: tafsir.source),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _shareAyah(_ReaderData data, Ayah ayah) async {
    final translation = data.translation?.translationFor(ayah.ayahNumber) ?? '';
    final source = data.translation?.source;
    final buffer = StringBuffer()
      ..writeln(ayah.text)
      ..writeln()
      ..writeln(translation)
      ..writeln()
      ..writeln('Surah ${widget.surah.name} ${widget.surah.number}:${ayah.ayahNumber}');
    if (source != null) {
      buffer.write('Translation: ${source.title}');
      if (source.sourceUrl.isNotEmpty) buffer.write(' (${source.sourceUrl})');
    }
    await shareText(buffer.toString(), subject: 'Qur\'an · ${widget.surah.name} ${ayah.ayahNumber}');
  }

  Future<void> _copyAyah(_ReaderData data, Ayah ayah) async {
    final translation = data.translation?.translationFor(ayah.ayahNumber) ?? '';
    final buffer = StringBuffer()
      ..writeln(ayah.text)
      ..writeln(translation)
      ..write('— Surah ${widget.surah.name} ${widget.surah.number}:${ayah.ayahNumber}');
    await copyText(buffer.toString());
    if (mounted) showSnack(context, 'Ayah copied with its source.');
  }

  Future<void> _editNote(Ayah ayah) async {
    final key = 'quran:${widget.surah.number}:${ayah.ayahNumber}';
    final controller = TextEditingController(text: LocalData.instance.noteFor(key));
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Note on ${widget.surah.name} ${ayah.ayahNumber}'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Your reflection on this ayah'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, ''), child: const Text('Delete')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null) return;
    LocalData.instance.setNote(key, saved);
    if (mounted) setState(() {});
  }

  String get surahTitle => 'Surah ${widget.surah.name}';

  ReaderPalette get _palette => ReaderPalette.of(LocalData.instance.readerTheme);

  @override
  Widget build(BuildContext context) {
    final surah = widget.surah;
    final palette = _palette;
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        foregroundColor: palette.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(CupertinoIcons.chevron_left, color: palette.ink),
        ),
        title: Column(
          children: [
            Text(surah.name,
                style: TextStyle(
                    color: palette.ink, fontWeight: FontWeight.w800, fontSize: 17)),
            Text(surah.arabicName,
                style: const TextStyle(color: AppColors.forest, fontSize: 12)),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Reading appearance',
            onPressed: () async {
              await showReaderSettings(context);
              if (mounted) setState(() {});
            },
            icon: Icon(CupertinoIcons.textformat_size, color: palette.ink),
          ),
          IconButton(
            tooltip: 'Reciter',
            onPressed: _pickReciter,
            icon: Icon(CupertinoIcons.mic_fill, color: palette.ink),
          ),
          IconButton(
            tooltip: 'Translation or tafsir',
            onPressed: () async {
              final data = await _future;
              if (!mounted) return;
              _pickSource(data.sources);
            },
            icon: Icon(CupertinoIcons.text_bubble, color: palette.ink),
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
                        style: TextStyle(
                            color: palette.muted,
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
                        style: TextStyle(
                            color: palette.muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2),
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: palette.divider),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 130),
                  children: [
                    if (data.fromCache)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(children: [
                          const Icon(CupertinoIcons.wifi_slash,
                              size: 13, color: AppColors.coral),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Offline copy — showing the last saved text for this surah.',
                              style: TextStyle(color: palette.muted, fontSize: 11),
                            ),
                          ),
                        ]),
                      ),
                    if (surah.number != 1 && surah.number != 9)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 22),
                        child: Text(
                          'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: palette.isDark ? palette.ink : AppColors.deepForest,
                              fontSize: 23 * LocalData.instance.arabicScale,
                              height: 1.7,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ...data.ayahs.map((ayah) {
                      final highlighted =
                          ayah.ayahNumber == widget.initialAyah || ayah.ayahNumber == _selectedAyah;
                      final noteKey = 'quran:${surah.number}:${ayah.ayahNumber}';
                      return _AyahBlock(
                        ayah: ayah,
                        translation: translation?.translationFor(ayah.ayahNumber),
                        footnotes: translation?.footnotesFor(ayah.ayahNumber),
                        highlighted: highlighted,
                        showTranslation: _showTranslation,
                        bookmarked: _bookmarks.contains(ayah.id),
                        palette: palette,
                        arabicScale: LocalData.instance.arabicScale,
                        translationScale: LocalData.instance.translationScale,
                        note: LocalData.instance.noteFor(noteKey),
                        hasTafsir: data.tafsir != null,
                        onBookmark: () => _toggleBookmark(ayah),
                        onTap: () => _onAyahTap(ayah),
                        onShare: () => _shareAyah(data, ayah),
                        onCopy: () => _copyAyah(data, ayah),
                        onNote: () => _editNote(ayah),
                        onTafsir: () => _openTafsir(data, ayah),
                      );
                    }),
                    if (translation != null) ...[
                      const SizedBox(height: 10),
                      _AttributionCard(source: translation.source),
                    ] else
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: EmptyHint(
                          message: data.fromCache
                              ? 'Translation is not cached for this surah. Reconnect to load it.'
                              : 'Translation unavailable right now. The Arabic text is shown in full.',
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
    required this.palette,
    required this.arabicScale,
    required this.translationScale,
    required this.note,
    required this.hasTafsir,
    required this.onBookmark,
    required this.onTap,
    required this.onShare,
    required this.onCopy,
    required this.onNote,
    required this.onTafsir,
  });

  final Ayah ayah;
  final String? translation;
  final String? footnotes;
  final bool highlighted;
  final bool showTranslation;
  final bool bookmarked;
  final ReaderPalette palette;
  final double arabicScale;
  final double translationScale;
  final String note;
  final bool hasTafsir;
  final VoidCallback onBookmark;
  final VoidCallback onTap;
  final VoidCallback onShare;
  final VoidCallback onCopy;
  final VoidCallback onNote;
  final VoidCallback onTafsir;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          decoration: BoxDecoration(
            color: highlighted ? palette.highlight : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: highlighted ? Border.all(color: palette.divider) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ayah.text,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: TextStyle(
                    color: palette.isDark ? palette.ink : AppColors.deepForest,
                    fontSize: 26 * arabicScale,
                    height: 1.9,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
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
                  if (note.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    const Icon(CupertinoIcons.pencil, size: 11, color: AppColors.gold),
                  ],
                  const Spacer(),
                  if (hasTafsir)
                    IconButton(
                      onPressed: onTafsir,
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Open tafsir',
                      icon: Icon(CupertinoIcons.book,
                          color: palette.isDark ? palette.muted : AppColors.muted, size: 18),
                    ),
                  IconButton(
                    onPressed: onNote,
                    visualDensity: VisualDensity.compact,
                    tooltip: note.isEmpty ? 'Add a note' : 'Edit note',
                    icon: Icon(CupertinoIcons.pencil,
                        color: note.isEmpty
                            ? (palette.isDark ? palette.muted : AppColors.muted)
                            : AppColors.gold,
                        size: 18),
                  ),
                  IconButton(
                    onPressed: onCopy,
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Copy with source',
                    icon: Icon(CupertinoIcons.doc_on_doc,
                        color: palette.isDark ? palette.muted : AppColors.muted, size: 18),
                  ),
                  IconButton(
                    onPressed: onShare,
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Share ayah',
                    icon: Icon(CupertinoIcons.share,
                        color: palette.isDark ? palette.muted : AppColors.muted, size: 18),
                  ),
                  IconButton(
                    onPressed: onBookmark,
                    visualDensity: VisualDensity.compact,
                    tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark this ayah',
                    icon: Icon(
                      bookmarked ? CupertinoIcons.bookmark_solid : CupertinoIcons.bookmark,
                      color: bookmarked
                          ? AppColors.forest
                          : (palette.isDark ? palette.muted : AppColors.muted),
                      size: 18,
                    ),
                  ),
                ],
              ),
              if (showTranslation && translation != null && translation!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(translation!,
                    style: TextStyle(
                        color: palette.ink,
                        fontSize: 14 * translationScale,
                        height: 1.55)),
                if (footnotes != null && footnotes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(footnotes!,
                      style: TextStyle(
                          color: palette.muted, fontSize: 11 * translationScale, height: 1.45)),
                ],
              ],
              if (note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(CupertinoIcons.pencil, size: 12, color: AppColors.gold),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(note,
                          style: TextStyle(
                              color: palette.ink, fontSize: 12, height: 1.45)),
                    ),
                  ]),
                ),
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

