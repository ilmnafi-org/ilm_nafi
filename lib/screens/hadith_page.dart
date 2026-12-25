import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../models/models.dart';
import '../services/hadith_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';

/* -------------------------------------------------------------------------- */
/*                                 Collections                                */
/* -------------------------------------------------------------------------- */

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
                _PageHeader(
                  title: 'Hadith',
                  subtitle: '${collections.length} collections · served from Sunnah.com',
                  onBack: () => Navigator.pop(context),
                ),
                const SizedBox(height: 18),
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
                ...collections.map((collection) => _CollectionCard(
                      collection: collection,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HadithBooksPage(collection: collection),
                        ),
                      ),
                    )),
                const SizedBox(height: 16),
                const EmptyHint(
                  message:
                      'Narrations are served from Ilm Nafi\'s cache of Sunnah.com. '
                      'Source credit is shown with every hadith.',
                  icon: CupertinoIcons.check_mark_circled,
                ),
              ],
            ),
          ),
        ),
      );
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.collection, required this.onTap});

  final HadithCollection collection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF175B51), Color(0xFF0D3A34)],
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(17, 16, 17, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(CupertinoIcons.book_solid, color: AppColors.gold, size: 21),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(collection.titleEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(collection.titleAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                                fontFamily: 'Amiri', color: AppColors.mint, fontSize: 15, height: 1.4)),
                      ]),
                    ),
                    const Icon(CupertinoIcons.chevron_right, color: Colors.white54, size: 17),
                  ]),
                  const SizedBox(height: 13),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    _MetaPill(
                        icon: CupertinoIcons.text_quote,
                        label: '${_formatCount(collection.totalHadith)} narrations'),
                    _MetaPill(
                        icon: CupertinoIcons.square_list,
                        label: '${collection.bookCount} books'),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: .14)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: AppColors.mint, size: 11),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w700)),
        ]),
      );
}

String _formatCount(int value) {
  if (value < 1000) return '$value';
  final thousands = value / 1000;
  return '${thousands.toStringAsFixed(thousands >= 10 ? 0 : 1)}k';
}

/* -------------------------------------------------------------------------- */
/*                                    Books                                   */
/* -------------------------------------------------------------------------- */

class HadithBooksPage extends StatelessWidget {
  const HadithBooksPage({super.key, required this.collection});

  final HadithCollection collection;

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: _PagedList<HadithBook>(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          loadingLabel: 'Loading books',
          load: (page) => const HadithService().books(collection.name, page: page, limit: 20),
          header: [
            _PageHeader(
              title: collection.titleEn,
              subtitle: '${collection.bookCount} books · '
                  '${_formatCount(collection.totalHadith)} narrations',
              onBack: () => Navigator.pop(context),
            ),
            const SizedBox(height: 18),
          ],
          itemBuilder: (book, index) => _BookRow(
            book: book,
            collection: collection,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => HadithListPage(collection: collection, book: book),
              ),
            ),
          ),
        ),
      );
}

class _BookRow extends StatelessWidget {
  const _BookRow({required this.book, required this.collection, required this.onTap});

  final HadithBook book;
  final HadithCollection collection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final range = book.hadithStart > 0 ? '${book.hadithStart}–${book.hadithEnd}' : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.mist,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(book.bookNumber,
                    style: const TextStyle(
                        color: AppColors.forest, fontWeight: FontWeight.w800, fontSize: 13)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(book.nameEn,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          height: 1.25)),
                  if (book.nameAr.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(book.nameAr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                            fontFamily: 'Amiri', color: AppColors.muted, fontSize: 13.5)),
                  ],
                ]),
              ),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${book.hadithCount}',
                    style: const TextStyle(
                        color: AppColors.forest, fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(range ?? 'hadith',
                    style: const TextStyle(color: AppColors.muted, fontSize: 9.5)),
              ]),
              const SizedBox(width: 6),
              const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 15),
            ]),
          ),
        ),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                              Hadith in a book                              */
/* -------------------------------------------------------------------------- */

class HadithListPage extends StatelessWidget {
  const HadithListPage({super.key, required this.collection, required this.book});

  final HadithCollection collection;
  final HadithBook book;

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: _PagedList<Hadith>(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          loadingLabel: 'Loading narrations',
          load: (page) => const HadithService().hadiths(
            collection.name,
            book.bookNumber,
            page: page,
            limit: 10,
          ),
          header: [
            _PageHeader(
              title: collection.titleEn,
              subtitle: 'Book ${book.bookNumber} · ${book.hadithCount} narrations',
              onBack: () => Navigator.pop(context),
            ),
            const SizedBox(height: 16),
            _BookHero(collection: collection, book: book),
            const SizedBox(height: 18),
            Row(children: [
              const Text('Narrations',
                  style: TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
              const Spacer(),
              Flexible(
                child: Text(book.nameAr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontFamily: 'Amiri', color: AppColors.forest, fontSize: 15)),
              ),
            ]),
            const SizedBox(height: 10),
          ],
          itemBuilder: (hadith, index) => HadithEntryCard(
            hadith: hadith,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => HadithDetailPage(hadith: hadith)),
            ),
          ),
        ),
      );
}

class _BookHero extends StatelessWidget {
  const _BookHero({required this.collection, required this.book});

  final HadithCollection collection;
  final HadithBook book;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(CupertinoIcons.book_solid, color: AppColors.gold, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('BOOK ${book.bookNumber}',
                    style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2)),
                const SizedBox(height: 4),
                Text(book.nameEn,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.2)),
              ]),
            ),
          ]),
          if (book.nameAr.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(book.nameAr,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                    fontFamily: 'Amiri', color: AppColors.mint, fontSize: 17, height: 1.5)),
          ],
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 6, children: [
            _MetaPill(icon: CupertinoIcons.text_quote, label: '${book.hadithCount} narrations'),
            if (book.hadithStart > 0)
              _MetaPill(
                  icon: CupertinoIcons.number,
                  label: 'Hadith ${book.hadithStart}–${book.hadithEnd}'),
          ]),
        ]),
      );
}

/// One narration in a list. Shared by the book page and search results.
class HadithEntryCard extends StatelessWidget {
  const HadithEntryCard({super.key, required this.hadith, required this.onTap});

  final Hadith hadith;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final english = hadith.english.replaceAll(RegExp(r'\s+'), ' ').trim();
    final grade = hadith.grades.isEmpty ? null : hadith.grades.first;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(hadith.reference,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFF8C6A2F), fontSize: 10, fontWeight: FontWeight.w800)),
                  ),
                ),
                if (grade != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.mist,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(grade,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.forest, fontSize: 9.5, fontWeight: FontWeight.w800)),
                  ),
                ],
                const Spacer(),
                const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 15),
              ]),
              if (hadith.chapterTitle.isNotEmpty) ...[
                const SizedBox(height: 9),
                Text(hadith.chapterTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
              const SizedBox(height: 9),
              Text(
                hadith.arabic,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  color: AppColors.deepForest,
                  fontSize: 20,
                  height: 1.75,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                english,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.ink, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Text('Narration ${hadith.hadithNumber}',
                    style: const TextStyle(color: AppColors.muted, fontSize: 10)),
                const Spacer(),
                const Text('Read',
                    style: TextStyle(
                        color: AppColors.forest, fontSize: 11, fontWeight: FontWeight.w800)),
                const SizedBox(width: 3),
                const Icon(CupertinoIcons.arrow_right, color: AppColors.forest, size: 12),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                   Detail                                   */
/* -------------------------------------------------------------------------- */

class HadithDetailPage extends StatelessWidget {
  const HadithDetailPage({super.key, required this.hadith});

  final Hadith hadith;

  @override
  Widget build(BuildContext context) {
    final grade = hadith.grades.isEmpty ? null : hadith.grades.first;
    return ContentScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
        children: [
          _PageHeader(
            title: 'The Hadith',
            subtitle: hadith.reference,
            onBack: () => Navigator.pop(context),
          ),
          const SizedBox(height: 20),
          if (hadith.chapterTitle.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(hadith.chapterTitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4)),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            decoration: BoxDecoration(
              color: AppColors.deepForest,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(hadith.reference.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.gold,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1)),
                ),
                if (grade != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.gold.withValues(alpha: .3)),
                    ),
                    child: Text(grade,
                        style: const TextStyle(
                            color: AppColors.gold, fontSize: 9.5, fontWeight: FontWeight.w800)),
                  ),
                ],
              ]),
              const SizedBox(height: 18),
              Text(
                hadith.arabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontFamily: 'Amiri',
                    color: Colors.white,
                    fontSize: 22,
                    height: 1.85,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 18),
              Container(height: 1, color: Colors.white.withValues(alpha: .14)),
              const SizedBox(height: 16),
              Text(
                hadith.english.trim(),
                style: const TextStyle(color: AppColors.mint, fontSize: 14, height: 1.6),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(CupertinoIcons.check_mark_circled, color: AppColors.forest),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(hadith.reference,
                      style: const TextStyle(
                          color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    'Book ${hadith.bookNumber} · Hadith ${hadith.hadithNumber} · Source: Sunnah.com',
                    style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.4),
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
        ),
        body: AsyncView<List<Hadith>>(
          load: () => _hadith.search(widget.query, collection: widget.collection, limit: 40),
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
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
            children: [
              Text('${results.length} results',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 12),
              ...results.map((hadith) => HadithEntryCard(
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

/* -------------------------------------------------------------------------- */
/*                                  Shared UI                                 */
/* -------------------------------------------------------------------------- */

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.title, required this.onBack, this.subtitle});

  final String title;
  final String? subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(children: [
        CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: onBack),
        const SizedBox(width: 13),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.6)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ]),
        ),
      ]);
}

/// A server-paginated list with a header, pull-to-refresh, cached pages and a
/// page bar. Used by the books index and the narrations of a book.
class _PagedList<T> extends StatefulWidget {
  const _PagedList({
    required this.load,
    required this.header,
    required this.itemBuilder,
    required this.loadingLabel,
    required this.padding,
  });

  final Future<Paged<T>> Function(int page) load;
  final List<Widget> header;
  final Widget Function(T item, int index) itemBuilder;
  final String loadingLabel;
  final EdgeInsets padding;

  @override
  State<_PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<_PagedList<T>> {
  final Map<int, Paged<T>> _cache = {};
  final ScrollController _scroll = ScrollController();
  int _page = 1;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _fetch(1);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _fetch(int page, {bool force = false}) async {
    if (!force && _cache.containsKey(page)) {
      setState(() {
        _page = page;
        _error = null;
      });
      _toTop();
      return;
    }
    setState(() {
      _page = page;
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.load(page);
      if (!mounted) return;
      setState(() {
        _cache[page] = data;
        _loading = false;
      });
      _toTop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  void _showPagePicker(int pageCount) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Jump to page',
                  style: TextStyle(color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var page = 1; page <= pageCount; page++)
                        ChoiceChip(
                          label: Text('$page'),
                          selected: page == _page,
                          onSelected: (_) {
                            Navigator.pop(sheetContext);
                            _fetch(page);
                          },
                          selectedColor: AppColors.mist,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.line),
                          labelStyle: TextStyle(
                            color: page == _page ? AppColors.forest : AppColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _cache[_page];
    final pageCount = data == null ? 1 : math.max(1, (data.total / data.limit).ceil());
    final first = data == null || data.items.isEmpty ? 0 : (data.page - 1) * data.limit + 1;
    final last = data == null ? 0 : first + data.items.length - 1;

    return Column(children: [
      Expanded(
        child: RefreshIndicator(
          color: AppColors.forest,
          onRefresh: () => _fetch(_page, force: true),
          child: ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: widget.padding,
            children: [
              ...widget.header,
              if (data == null && _loading)
                Padding(
                  padding: const EdgeInsets.only(top: 48),
                  child: Column(children: [
                    const CircularProgressIndicator(color: AppColors.forest),
                    const SizedBox(height: 14),
                    Text(widget.loadingLabel,
                        style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ]),
                )
              else if (data == null && _error != null)
                _InlineError(error: _error!, onRetry: () => _fetch(_page, force: true))
              else if (data != null) ...[
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(minHeight: 2, color: AppColors.forest),
                  ),
                if (data.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Center(
                      child: Text('Nothing published here yet.',
                          style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    ),
                  )
                else
                  ...data.items.asMap().entries.map(
                        (entry) => widget.itemBuilder(entry.value, entry.key),
                      ),
              ],
            ],
          ),
        ),
      ),
      if (data != null && pageCount > 1)
        _PagerBar(
          busy: _loading,
          page: _page,
          pageCount: pageCount,
          summary: first == 0 ? 'No items' : '$first–$last of ${data.total}',
          onPage: _fetch,
          onPick: () => _showPagePicker(pageCount),
        ),
    ]);
  }
}

class _PagerBar extends StatelessWidget {
  const _PagerBar({
    required this.page,
    required this.pageCount,
    required this.summary,
    required this.busy,
    required this.onPage,
    required this.onPick,
  });

  final int page;
  final int pageCount;
  final String summary;
  final bool busy;
  final ValueChanged<int> onPage;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Row(children: [
              IconButton(
                tooltip: 'Previous page',
                onPressed: page > 1 && !busy ? () => onPage(page - 1) : null,
                icon: const Icon(CupertinoIcons.chevron_left),
                color: AppColors.forest,
                disabledColor: AppColors.line,
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: busy ? null : onPick,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(children: [
                      Text('Page $page of $pageCount',
                          style: const TextStyle(
                              color: AppColors.ink, fontSize: 12.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(summary, style: const TextStyle(color: AppColors.muted, fontSize: 10)),
                    ]),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next page',
                onPressed: page < pageCount && !busy ? () => onPage(page + 1) : null,
                icon: const Icon(CupertinoIcons.chevron_right),
                color: AppColors.forest,
                disabledColor: AppColors.line,
              ),
            ]),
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
            textAlign: TextAlign.center,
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
