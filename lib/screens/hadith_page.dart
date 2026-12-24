import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../models/models.dart';
import '../services/hadith_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';

class HadithPage extends StatefulWidget {
  const HadithPage({super.key});

  @override
  State<HadithPage> createState() => _HadithPageState();
}

class _HadithPageState extends State<HadithPage> {
  final _hadith = const HadithService();
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _runSearch() {
    final query = _search.text.trim();
    if (query.length < 3) {
      showSnack(context, 'Type at least 3 characters to search.');
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => HadithSearchPage(query: query)),
    );
  }

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<List<HadithCollection>>(
          load: _hadith.collections,
          loadingLabel: 'Loading collections',
          isEmpty: (data) => data.isEmpty,
          builder: (context, collections, refresh) => RefreshIndicator(
            color: AppColors.forest,
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Row(children: [
                  CircleIconButton(
                    icon: CupertinoIcons.chevron_left,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 13),
                  const Text('Hadith',
                      style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5)),
                ]),
                const SizedBox(height: 21),
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _runSearch(),
                  decoration: InputDecoration(
                    hintText: 'Search hadith text',
                    prefixIcon: const Icon(CupertinoIcons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Search',
                      onPressed: _runSearch,
                      icon: const Icon(CupertinoIcons.arrow_right_circle),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const ContentSectionHeader(title: 'Collections'),
                const SizedBox(height: 12),
                ...collections.map((collection) => _CollectionTile(
                      collection: collection,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HadithBooksPage(collection: collection),
                        ),
                      ),
                    )),
                const SizedBox(height: 18),
                const EmptyHint(
                  message:
                      'Narrations are served from Ilm Nafi\'s local cache of Sunnah.com. '
                      'Source credit is shown with every hadith.',
                  icon: CupertinoIcons.check_mark_circled,
                ),
              ],
            ),
          ),
        ),
      );
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({required this.collection, required this.onTap});

  final HadithCollection collection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(14)),
                  child: Text('${collection.totalHadith >= 1000 ? '${(collection.totalHadith / 1000).toStringAsFixed(1)}k' : collection.totalHadith}',
                      style: const TextStyle(
                          color: AppColors.forest, fontSize: 11, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(collection.titleEn,
                        style: const TextStyle(
                            color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(collection.titleAr,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(color: AppColors.forest, fontSize: 12.5)),
                  ]),
                ),
                const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
              ]),
            ),
          ),
        ),
      );
}

/* -------------------------------------------------------------------------- */
/*                                    Books                                   */
/* -------------------------------------------------------------------------- */

class HadithBooksPage extends StatelessWidget {
  const HadithBooksPage({super.key, required this.collection});

  final HadithCollection collection;

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<Paged<HadithBook>>(
          load: () => const HadithService().books(collection.name, limit: 200),
          loadingLabel: 'Loading books',
          isEmpty: (data) => data.items.isEmpty,
          builder: (context, paged, refresh) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
            children: [
              Row(children: [
                CircleIconButton(
                  icon: CupertinoIcons.chevron_left,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(collection.titleEn,
                      style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5)),
                ),
              ]),
              const SizedBox(height: 6),
              Text('${paged.total} books · ${collection.totalHadith} narrations',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
              const SizedBox(height: 20),
              ...paged.items.map((book) => ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HadithListPage(collection: collection, book: book),
                      ),
                    ),
                    leading: Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration:
                          BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(12)),
                      child: Text(book.bookNumber,
                          style: const TextStyle(
                              color: AppColors.forest, fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                    title: Text(book.nameEn,
                        style: const TextStyle(
                            color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text('${book.hadithCount} hadith',
                        style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                    trailing: const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 16),
                  )),
            ],
          ),
        ),
      );
}

/* -------------------------------------------------------------------------- */
/*                                   Hadiths                                  */
/* -------------------------------------------------------------------------- */

class HadithListPage extends StatefulWidget {
  const HadithListPage({super.key, required this.collection, required this.book});

  final HadithCollection collection;
  final HadithBook book;

  @override
  State<HadithListPage> createState() => _HadithListPageState();
}

class _HadithListPageState extends State<HadithListPage> {
  static const _pageSize = 20;
  final _hadith = const HadithService();
  final List<Hadith> _items = [];
  int _page = 0;
  int _total = 0;
  bool _loading = false;
  bool _initialLoaded = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading) return;
    if (_initialLoaded && _items.length >= _total) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final next = await _hadith.hadiths(
        widget.collection.name,
        widget.book.bookNumber,
        page: _page + 1,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _page += 1;
        _total = next.total;
        _items.addAll(next.items);
        _initialLoaded = true;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
          children: [
            Row(children: [
              CircleIconButton(
                icon: CupertinoIcons.chevron_left,
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(widget.book.nameEn,
                    style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4)),
              ),
            ]),
            const SizedBox(height: 6),
            Text('${widget.collection.titleEn} · Book ${widget.book.bookNumber}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            const SizedBox(height: 20),
            if (_items.isEmpty && _loading)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator(color: AppColors.forest)),
              )
            else if (_items.isEmpty && _error != null)
              _InlineError(error: _error!, onRetry: _loadMore)
            else ...[
              ..._items.map((hadith) => _HadithTile(
                    hadith: hadith,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => HadithDetailPage(hadith: hadith)),
                    ),
                  )),
              if (_items.length < _total)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton(
                    onPressed: _loading ? null : _loadMore,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.forest,
                      side: const BorderSide(color: AppColors.line),
                      minimumSize: const Size.fromHeight(46),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text('Load more (${_items.length} of $_total)'),
                  ),
                ),
            ],
          ],
        ),
      );
}

class _HadithTile extends StatelessWidget {
  const _HadithTile({required this.hadith, required this.onTap});

  final Hadith hadith;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(hadith.reference,
                      style: const TextStyle(
                          color: AppColors.forest, fontSize: 11, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 15),
                ]),
                const SizedBox(height: 8),
                if (hadith.chapterTitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(hadith.chapterTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                  ),
                Text(
                  hadith.english.replaceAll(RegExp(r'\s+'), ' ').trim(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.ink, fontSize: 13.5, height: 1.5),
                ),
              ]),
            ),
          ),
        ),
      );
}

class HadithDetailPage extends StatelessWidget {
  const HadithDetailPage({super.key, required this.hadith});

  final Hadith hadith;

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
          children: [
            Row(children: [
              CircleIconButton(
                icon: CupertinoIcons.chevron_left,
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Text('The Hadith',
                    style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.5)),
              ),
            ]),
            const SizedBox(height: 22),
            if (hadith.chapterTitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(hadith.chapterTitle,
                    style: const TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4)),
              ),
            Container(
              padding: const EdgeInsets.all(21),
              decoration: BoxDecoration(color: AppColors.deepForest, borderRadius: BorderRadius.circular(25)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(hadith.reference.toUpperCase(),
                    style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1)),
                const SizedBox(height: 20),
                Text(
                  hadith.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 22, height: 1.85, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 20),
                Text(
                  hadith.english.trim(),
                  style: const TextStyle(color: AppColors.mint, fontSize: 14.5, height: 1.55),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(children: [
                const Icon(CupertinoIcons.check_mark_circled, color: AppColors.forest),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(hadith.reference,
                        style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      'Book ${hadith.bookNumber} · Hadith ${hadith.hadithNumber} · Source: Sunnah.com',
                      style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            const EmptyHint(
              message: 'Narration text is shown verbatim. Ilm Nafi does not translate or paraphrase hadith.',
              icon: CupertinoIcons.info_circle,
            ),
          ],
        ),
      );
}

/* -------------------------------------------------------------------------- */
/*                                   Search                                   */
/* -------------------------------------------------------------------------- */

class HadithSearchPage extends StatefulWidget {
  const HadithSearchPage({super.key, required this.query, this.collection});

  final String query;
  final String? collection;

  @override
  State<HadithSearchPage> createState() => _HadithSearchPageState();
}

class _HadithSearchPageState extends State<HadithSearchPage> {
  final _hadith = const HadithService();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cream,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink),
          ),
          title: Text('“${widget.query}”',
              style: const TextStyle(color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
        ),
        body: AsyncView<List<Hadith>>(
          load: () => _hadith.search(widget.query, collection: widget.collection),
          loadingLabel: 'Searching narrations',
          isEmpty: (data) => data.isEmpty,
          emptyBuilder: (context) => const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Text(
                'No narration matched that search. Try a shorter phrase or a different word.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.5),
              ),
            ),
          ),
          builder: (context, results, refresh) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
            children: [
              Text('${results.length} results',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 12),
              ...results.map((hadith) => _HadithTile(
                    hadith: hadith,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => HadithDetailPage(hadith: hadith)),
                    ),
                  )),
            ],
          ),
        ),
      );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.error, required this.onRetry});

  final Object error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 30),
        child: Column(children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.muted, size: 38),
          const SizedBox(height: 12),
          Text(
            error is ApiException && (error as ApiException).code == 'HADITH_NOT_IMPORTED'
                ? 'The hadith cache has not been imported on the server yet.'
                : 'Could not load narrations.',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => onRetry(),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.forest),
            child: const Text('Try again'),
          ),
        ]),
      );
}
