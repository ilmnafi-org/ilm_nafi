import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/local_data.dart';
import '../core/snapshots.dart';
import '../models/models.dart';
import '../services/adhkar_service.dart';
import '../services/content_service.dart';
import '../services/hadith_service.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';
import 'hadith_page.dart';
import 'opportunities_page.dart';
import 'quran_reader_page.dart';

class _SearchResults {
  const _SearchResults({
    required this.surahs,
    required this.hadith,
    required this.scholarships,
    required this.duas,
    required this.adhkar,
    required this.notes,
  });

  final List<Surah> surahs;
  final List<Hadith> hadith;
  final List<Scholarship> scholarships;
  final List<Dua> duas;
  final List<Dhikr> adhkar;
  final Map<String, String> notes;

  bool get isEmpty =>
      surahs.isEmpty &&
      hadith.isEmpty &&
      scholarships.isEmpty &&
      duas.isEmpty &&
      adhkar.isEmpty &&
      notes.isEmpty;
}

/// One search across the Qur'an index, hadith, du'a, adhkar, scholarships and
/// personal notes.
class GlobalSearchPage extends StatefulWidget {
  const GlobalSearchPage({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends State<GlobalSearchPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialQuery;
    _query = widget.initialQuery.trim();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_SearchResults> _run() async {
    final query = _query;
    if (query.isEmpty) {
      return const _SearchResults(
        surahs: [],
        hadith: [],
        scholarships: [],
        duas: [],
        adhkar: [],
        notes: {},
      );
    }

    final surahs = <Surah>[];
    try {
      final all = await const QuranService().surahs();
      surahs.addAll(all.where((surah) =>
          surah.name.toLowerCase().contains(query.toLowerCase()) ||
          surah.englishName.toLowerCase().contains(query.toLowerCase()) ||
          surah.arabicName.contains(query)));
    } catch (_) {}

    final hadith = <Hadith>[];
    try {
      hadith.addAll(await const HadithService().search(query, limit: 10));
    } catch (_) {}

    final scholarships = <Scholarship>[];
    try {
      final paged = await const ScholarshipService().list(search: query, limit: 8);
      scholarships.addAll(paged.items);
    } catch (_) {}

    final duas = <Dua>[];
    try {
      final categories = await const DuaService().categories();
      final lists = await Future.wait(categories
          .map((category) => const DuaService().duasForCategory(category.id))
          .map((future) => future.catchError((Object _) => <Dua>[])));
      for (final list in lists) {
        duas.addAll(list.where((dua) =>
            dua.title.toLowerCase().contains(query.toLowerCase()) ||
            dua.translation.toLowerCase().contains(query.toLowerCase()) ||
            dua.transliteration?.toLowerCase().contains(query.toLowerCase()) == true));
      }
    } catch (_) {}

    final adhkar = <Dhikr>[];
    try {
      final categories = await const AdhkarService().categories();
      final lists = await Future.wait(categories
          .map((category) => const AdhkarService().adhkarForCategory(category.id))
          .map((future) => future.catchError((Object _) => <Dhikr>[])));
      for (final list in lists) {
        adhkar.addAll(list.where((dhikr) =>
            (dhikr.title ?? '').toLowerCase().contains(query.toLowerCase()) ||
            dhikr.translation.toLowerCase().contains(query.toLowerCase()) ||
            dhikr.transliteration?.toLowerCase().contains(query.toLowerCase()) == true));
      }
    } catch (_) {}

    final notes = <String, String>{};
    LocalData.instance.notes.forEach((key, value) {
      if (value.toLowerCase().contains(query.toLowerCase())) notes[key] = value;
    });

    return _SearchResults(
      surahs: surahs,
      hadith: hadith.take(10).toList(),
      scholarships: scholarships,
      duas: duas.take(10).toList(),
      adhkar: adhkar.take(10).toList(),
      notes: notes,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(children: [
                CircleIconButton(
                    icon: CupertinoIcons.chevron_left,
                    onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                const Expanded(
                  child: Text('Search',
                      style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: TextField(
                controller: _search,
                autofocus: widget.initialQuery.isEmpty,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value.trim()),
                onSubmitted: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: 'Search Qur\'an, hadith, du\'a, adhkar, scholarships',
                  prefixIcon: const Icon(CupertinoIcons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(CupertinoIcons.xmark_circle_fill),
                        ),
                ),
              ),
            ),
            Expanded(
              child: _query.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Text(
                          'Search across every part of Ilm Nafi. Type a name, a word or a phrase.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.5),
                        ),
                      ),
                    )
                  : AsyncView<_SearchResults>(
                      key: ValueKey(_query),
                      load: _run,
                      loadingLabel: 'Searching',
                      isEmpty: (data) => data.isEmpty,
                      emptyBuilder: (context) => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Text(
                            'Nothing matched that search. Try a shorter word or a different spelling.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.5),
                          ),
                        ),
                      ),
                      builder: (context, data, refresh) => ListView(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
                        children: [
                          if (data.surahs.isNotEmpty) ...[
                            _Section('SURAHS'),
                            ...data.surahs.take(8).map((surah) => QuranSurahTile(
                                  number: surah.number,
                                  name: surah.name,
                                  arabic: surah.arabicName,
                                  verses: surah.ayahCount,
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => QuranReaderPage(surah: surah),
                                  )),
                                )),
                            const SizedBox(height: 16),
                          ],
                          if (data.hadith.isNotEmpty) ...[
                            _Section('HADITH'),
                            ...data.hadith.take(5).map((hadith) => HadithEntryCard(
                                  hadith: hadith,
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => HadithDetailPage(hadith: hadith),
                                  )),
                                )),
                            if (data.hadith.isNotEmpty)
                              _MoreButton(
                                label: 'See all hadith results',
                                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => HadithSearchPage(query: _query),
                                )),
                              ),
                            const SizedBox(height: 16),
                          ],
                          if (data.duas.isNotEmpty) ...[
                            _Section('DU\'A'),
                            ...data.duas.map((dua) => _DuaTile(dua: dua)),
                            const SizedBox(height: 16),
                          ],
                          if (data.adhkar.isNotEmpty) ...[
                            _Section('ADHKAR'),
                            ...data.adhkar.map((dhikr) => _DhikrTile(dhikr: dhikr)),
                            const SizedBox(height: 16),
                          ],
                          if (data.scholarships.isNotEmpty) ...[
                            _Section('SCHOLARSHIPS'),
                            ...data.scholarships.map((item) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(item.title,
                                      style: const TextStyle(
                                          color: AppColors.ink,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700)),
                                  subtitle: Text('${item.provider} · ${item.hostCountry}',
                                      style: const TextStyle(
                                          color: AppColors.muted, fontSize: 11)),
                                  trailing: const Icon(CupertinoIcons.chevron_right,
                                      size: 16, color: AppColors.muted),
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) =>
                                        ScholarshipDetailPage(scholarship: item),
                                  )),
                                )),
                            const SizedBox(height: 16),
                          ],
                          if (data.notes.isNotEmpty) ...[
                            _Section('YOUR NOTES'),
                            ...data.notes.entries.map((entry) => Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.line),
                                  ),
                                  child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(entry.key,
                                            style: const TextStyle(
                                                color: AppColors.forest,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800)),
                                        const SizedBox(height: 4),
                                        Text(entry.value,
                                            style: const TextStyle(
                                                color: AppColors.ink,
                                                fontSize: 12.5,
                                                height: 1.45)),
                                      ]),
                                )),
                          ],
                        ],
                      ),
                    ),
            ),
          ]),
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(title,
            style: const TextStyle(
                color: AppColors.forest,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3)),
      );
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        child: Text(label,
            style: const TextStyle(
                color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800)),
      );
}

class _DuaTile extends StatelessWidget {
  const _DuaTile({required this.dua});
  final Dua dua;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(dua.title,
              style: const TextStyle(
                  color: AppColors.ink, fontSize: 12.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(dua.translation,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.4)),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => LocalData.instance.toggleDuaFavourite(duaSnapshot(dua)),
              child: Text(LocalData.instance.isDuaFavourite(dua.id) ? 'Saved' : 'Save',
                  style: const TextStyle(
                      color: AppColors.forest, fontSize: 11, fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      );
}

class _DhikrTile extends StatelessWidget {
  const _DhikrTile({required this.dhikr});
  final Dhikr dhikr;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(dhikr.title ?? 'Dhikr',
              style: const TextStyle(
                  color: AppColors.ink, fontSize: 12.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(dhikr.translation,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.4)),
        ]),
      );
}
