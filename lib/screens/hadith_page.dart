import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../core/local_data.dart';
import '../core/share_utils.dart';
import '../core/snapshots.dart';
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
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          loadingLabel: 'Loading books',
          columns: 2,
          gridExtent: 178,
          load: (page) => const HadithService().books(collection.name, page: page, limit: 20),
          header: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _PageHeader(
                title: collection.titleEn,
                subtitle: '${collection.bookCount} books · '
                    '${_formatCount(collection.totalHadith)} narrations',
                onBack: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(children: [
                const Icon(CupertinoIcons.square_grid_2x2, color: AppColors.forest, size: 15),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Choose a book to read its narrations',
                    style: const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
          ],
          itemBuilder: (book, index) => _BookCard(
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

class _BookCard extends StatelessWidget {
  const _BookCard({required this.book, required this.collection, required this.onTap});

  final HadithBook book;
  final HadithCollection collection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final range = book.hadithStart > 0 ? '${book.hadithStart}–${book.hadithEnd}' : null;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 34),
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(book.bookNumber,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                ),
                const Spacer(),
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.mist,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(CupertinoIcons.arrow_up_right, color: AppColors.forest, size: 13),
                ),
              ]),
              const SizedBox(height: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(book.nameEn,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            height: 1.22)),
                    if (book.nameAr.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(book.nameAr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                              fontFamily: 'Amiri', color: AppColors.forest, fontSize: 14, height: 1.4)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F2E6),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${book.hadithCount} narrations',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800)),
                  if (range != null) ...[
                    const SizedBox(height: 1),
                    Text('Hadith $range',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.muted, fontSize: 9)),
                  ],
                ]),
              ),
            ],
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
            _HadithBookHeader(collection: collection, book: book, onBack: () => Navigator.pop(context)),
            const SizedBox(height: 16),
            _BookSummaryCard(collection: collection, book: book),
            const SizedBox(height: 22),
            Row(children: [
              const Text('Narrations',
                  style: TextStyle(color: AppColors.ink, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(width: 9),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.mist,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${book.hadithCount}',
                    style: const TextStyle(
                        color: AppColors.forest, fontSize: 10.5, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(book.nameAr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontFamily: 'Amiri', color: AppColors.forest, fontSize: 15)),
              ),
            ]),
            const SizedBox(height: 12),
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

class _HadithBookHeader extends StatelessWidget {
  const _HadithBookHeader({required this.collection, required this.book, required this.onBack});

  final HadithCollection collection;
  final HadithBook book;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: onBack),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(collection.titleEn.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.forest,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2)),
            const SizedBox(height: 5),
            Text(book.nameEn,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -.5)),
          ]),
        ),
      ]);
}

class _BookSummaryCard extends StatelessWidget {
  const _BookSummaryCard({required this.collection, required this.book});

  final HadithCollection collection;
  final HadithBook book;

  @override
  Widget build(BuildContext context) {
    final range = book.hadithStart > 0 ? '${book.hadithStart}–${book.hadithEnd}' : null;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepForest.withValues(alpha: .05),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3DF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(CupertinoIcons.book_solid, color: AppColors.forest, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('BOOK ${book.bookNumber} · ${collection.titleEn}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .9)),
              const SizedBox(height: 4),
              Text(book.nameEn,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      height: 1.2)),
            ]),
          ),
        ]),
        if (book.nameAr.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(height: 1, color: AppColors.line),
          const SizedBox(height: 10),
          Text(book.nameAr,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: const TextStyle(
                  fontFamily: 'Amiri',
                  color: AppColors.deepForest,
                  fontSize: 22,
                  height: 1.55,
                  fontWeight: FontWeight.w700)),
        ],
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 6, children: [
          _LightChip(icon: CupertinoIcons.text_quote, label: '${book.hadithCount} narrations'),
          if (range != null) _LightChip(icon: CupertinoIcons.number, label: 'Hadith $range'),
        ]),
      ]),
    );
  }
}

class _LightChip extends StatelessWidget {
  const _LightChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.mist,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: AppColors.forest, size: 11),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800)),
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
    final number = hadith.hadithNumber;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.line),
              boxShadow: [
                BoxShadow(
                  color: AppColors.deepForest.withValues(alpha: .05),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: Container(color: AppColors.gold.withValues(alpha: .8)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(19, 15, 15, 13),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        constraints: const BoxConstraints(minWidth: 32),
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppColors.forest, shape: BoxShape.circle),
                        child: Text(number.isEmpty ? '•' : number,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(hadith.reference,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.ink, fontSize: 12.5, fontWeight: FontWeight.w800)),
                          if (hadith.chapterTitle.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(hadith.chapterTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
                          ],
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Text(
                      hadith.arabic,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontFamily: 'Amiri',
                        color: AppColors.deepForest,
                        fontSize: 21,
                        height: 1.85,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: Container(height: 1, color: AppColors.line)),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(CupertinoIcons.circle_fill, color: AppColors.gold, size: 5),
                      ),
                      Expanded(child: Container(height: 1, color: AppColors.line)),
                    ]),
                    const SizedBox(height: 10),
                    Text(
                      english,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.ink, fontSize: 13.5, height: 1.55),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      if (grade != null)
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF4EC),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(grade,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.forest,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800)),
                          ),
                        )
                      else
                        const Text('Sunnah.com',
                            style: TextStyle(color: AppColors.muted, fontSize: 10)),
                      const Spacer(),
                      const Text('Read narration',
                          style: TextStyle(
                              color: AppColors.forest, fontSize: 11, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 3),
                      const Icon(CupertinoIcons.arrow_right, color: AppColors.forest, size: 12),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                   Detail                                   */
/* -------------------------------------------------------------------------- */

class HadithDetailPage extends StatefulWidget {
  const HadithDetailPage({super.key, required this.hadith});

  final Hadith hadith;

  @override
  State<HadithDetailPage> createState() => _HadithDetailPageState();
}

class _HadithDetailPageState extends State<HadithDetailPage> {
  Hadith get hadith => widget.hadith;

  @override
  void initState() {
    super.initState();
    LocalData.instance.addRecentHadith(hadithSnapshot(hadith));
  }

  Future<void> _toggleBookmark() async {
    LocalData.instance.toggleHadithBookmark(hadithSnapshot(hadith));
    if (mounted) setState(() {});
  }

  Future<void> _share() async {
    final url = hadith.collection.isEmpty || hadith.hadithNumber.isEmpty
        ? 'https://sunnah.com'
        : 'https://sunnah.com/${hadith.collection}:${hadith.hadithNumber}';
    final text = '${hadith.reference}\n\n${hadith.arabic}\n\n${hadith.english.trim()}\n\nSource: Sunnah.com\n$url';
    await shareText(text, subject: hadith.reference);
  }

  Future<void> _editNote() async {
    final key = 'hadith:${hadith.id}';
    final controller = TextEditingController(text: LocalData.instance.noteFor(key));
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Note on this narration'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Your reflection'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, ''), child: const Text('Delete')),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (saved == null) return;
    LocalData.instance.setNote(key, saved);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final grade = hadith.grades.isEmpty ? null : hadith.grades.first;
    final bookmarked = LocalData.instance.isHadithBookmarked(hadith.id);
    final note = LocalData.instance.noteFor('hadith:${hadith.id}');
    return ContentScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
        children: [
          _PageHeader(
            title: 'The Hadith',
            subtitle: hadith.reference,
            onBack: () => Navigator.pop(context),
          ),
          const SizedBox(height: 14),
          Row(children: [
            OutlinedButton.icon(
              onPressed: _toggleBookmark,
              icon: Icon(
                  bookmarked ? CupertinoIcons.bookmark_solid : CupertinoIcons.bookmark,
                  size: 16),
              label: Text(bookmarked ? 'Saved' : 'Save'),
              style: OutlinedButton.styleFrom(
                foregroundColor: bookmarked ? AppColors.gold : AppColors.forest,
                side: const BorderSide(color: AppColors.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _share,
              icon: const Icon(CupertinoIcons.share, size: 16),
              label: const Text('Share'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.forest,
                side: const BorderSide(color: AppColors.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _editNote,
              icon: const Icon(CupertinoIcons.pencil, size: 16),
              label: Text(note.isEmpty ? 'Note' : 'Edit note'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.forest,
                side: const BorderSide(color: AppColors.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ]),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(note,
                  style: const TextStyle(color: AppColors.ink, fontSize: 12.5, height: 1.45)),
            ),
          ],
          const SizedBox(height: 16),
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
  final _book = TextEditingController();
  String? _collection;
  bool _gradedOnly = false;

  @override
  void initState() {
    super.initState();
    _collection = widget.collection;
  }

  @override
  void dispose() {
    _book.dispose();
    super.dispose();
  }

  Future<List<Hadith>> _load() async {
    final results = await _hadith.search(
      widget.query,
      collection: _collection,
      limit: 60,
    );
    final book = _book.text.trim();
    return results.where((hadith) {
      if (book.isNotEmpty && hadith.bookNumber != book) return false;
      if (_gradedOnly && hadith.grades.isEmpty) return false;
      return true;
    }).toList();
  }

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
          title: Text('"${widget.query}"',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
        ),
        body: Column(children: [
          SizedBox(
            height: 42,
            child: FutureBuilder<List<HadithCollection>>(
              future: _hadith.collections(),
              builder: (context, snapshot) {
                final collections = snapshot.data ?? const <HadithCollection>[];
                return ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: ChoiceChip(
                        label: const Text('All collections'),
                        selected: _collection == null,
                        selectedColor: AppColors.mist,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.line),
                        labelStyle: TextStyle(
                            color: _collection == null ? AppColors.forest : AppColors.muted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700),
                        onSelected: (_) => setState(() => _collection = null),
                      ),
                    ),
                    ...collections.map((collection) => Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ChoiceChip(
                            label: Text(collection.titleEn),
                            selected: _collection == collection.name,
                            selectedColor: AppColors.mist,
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.line),
                            labelStyle: TextStyle(
                                color: _collection == collection.name
                                    ? AppColors.forest
                                    : AppColors.muted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700),
                            onSelected: (_) => setState(
                                () => _collection = _collection == collection.name ? null : collection.name),
                          ),
                        )),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
            child: Row(children: [
              SizedBox(
                width: 104,
                height: 42,
                child: TextField(
                  controller: _book,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Book #',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Graded only'),
                selected: _gradedOnly,
                selectedColor: AppColors.mist,
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.line),
                labelStyle: TextStyle(
                    color: _gradedOnly ? AppColors.forest : AppColors.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700),
                onSelected: (value) => setState(() => _gradedOnly = value),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  _book.clear();
                  setState(() {
                    _collection = null;
                    _gradedOnly = false;
                  });
                },
                child: const Text('Reset',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            ]),
          ),
          Expanded(
            child: AsyncView<List<Hadith>>(
              key: ValueKey('$_collection|${_book.text}|$_gradedOnly'),
              load: _load,
              loadingLabel: 'Searching narrations',
              isEmpty: (data) => data.isEmpty,
              emptyBuilder: (context) => const Center(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'No narration matched those filters. Try a shorter phrase or a different collection.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.5),
                  ),
                ),
              ),
              builder: (context, results, refresh) => ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
                children: [
                  Text('${results.length} results',
                      style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 12),
                  ...results.map((hadith) => HadithEntryCard(
                        hadith: hadith,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => HadithDetailPage(hadith: hadith)),
                        ),
                      )),
                ],
              ),
            ),
          ),
        ]),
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
    this.columns = 1,
    this.gridExtent = 178,
  });

  final Future<Paged<T>> Function(int page) load;
  final List<Widget> header;
  final Widget Function(T item, int index) itemBuilder;
  final String loadingLabel;
  final EdgeInsets padding;

  /// When greater than one, items are laid out in a fixed-height grid row.
  final int columns;
  final double gridExtent;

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

  List<Widget> _items(List<T> items) {
    if (widget.columns <= 1) {
      return [
        for (var index = 0; index < items.length; index++)
          widget.itemBuilder(items[index], index),
      ];
    }
    final rows = <Widget>[];
    for (var index = 0; index < items.length; index += widget.columns) {
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
          height: widget.gridExtent,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var column = 0; column < widget.columns; column++) ...[
                if (column > 0) const SizedBox(width: 12),
                Expanded(
                  child: index + column < items.length
                      ? widget.itemBuilder(items[index + column], index + column)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ));
    }
    return rows;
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
                  ..._items(data.items),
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
