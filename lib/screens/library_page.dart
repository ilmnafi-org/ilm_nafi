import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/local_data.dart';
import '../core/snapshots.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';
import 'hadith_page.dart';
import 'opportunities_page.dart';

/// Everything saved on the device: hadith bookmarks, du'a, adhkar,
/// scholarships and personal notes.
class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 4,
        child: Scaffold(
          backgroundColor: AppColors.cream,
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                child: Row(children: [
                  CircleIconButton(
                      icon: CupertinoIcons.chevron_left,
                      onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Text('My library',
                        style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5)),
                  ),
                ]),
              ),
              const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppColors.forest,
                unselectedLabelColor: AppColors.muted,
                indicatorColor: AppColors.forest,
                labelStyle: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                tabs: [
                  Tab(text: 'Hadith'),
                  Tab(text: 'Du\'a & adhkar'),
                  Tab(text: 'Scholarships'),
                  Tab(text: 'Notes'),
                ],
              ),
              Expanded(
                child: AnimatedBuilder(
                  animation: LocalData.instance,
                  builder: (context, _) => TabBarView(children: [
                    _HadithTab(bookmarks: LocalData.instance.hadithBookmarks, recent: LocalData.instance.recentHadith),
                    _DuaTab(duas: LocalData.instance.duaFavourites, adhkar: LocalData.instance.adhkarFavourites),
                    _ScholarshipTab(items: LocalData.instance.savedScholarships),
                    _NotesTab(notes: LocalData.instance.notes),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
}

class _HadithTab extends StatelessWidget {
  const _HadithTab({required this.bookmarks, required this.recent});

  final List<Map<String, dynamic>> bookmarks;
  final List<Map<String, dynamic>> recent;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        children: [
          if (bookmarks.isEmpty && recent.isEmpty)
            const EmptyHint(
              message: 'Bookmark a narration or read one and it will appear here.',
              icon: CupertinoIcons.bookmark,
            ),
          if (bookmarks.isNotEmpty) ...[
            const ContentSectionHeader(title: 'Saved narrations'),
            const SizedBox(height: 10),
            ...bookmarks.map((snapshot) {
              final hadith = hadithFromSnapshot(snapshot);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SnapshotCard(
                  title: hadith.reference,
                  subtitle: hadith.chapterTitle,
                  arabic: hadith.arabic,
                  body: hadith.english,
                  trailing: IconButton(
                    tooltip: 'Remove bookmark',
                    onPressed: () => LocalData.instance.toggleHadithBookmark(snapshot),
                    icon: const Icon(CupertinoIcons.bookmark_solid, color: AppColors.gold, size: 18),
                  ),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => HadithDetailPage(hadith: hadith),
                  )),
                ),
              );
            }),
          ],
          if (recent.isNotEmpty) ...[
            const SizedBox(height: 18),
            const ContentSectionHeader(title: 'Recently read'),
            const SizedBox(height: 10),
            ...recent.take(10).map((snapshot) {
              final hadith = hadithFromSnapshot(snapshot);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SnapshotCard(
                  title: hadith.reference,
                  subtitle: hadith.chapterTitle,
                  arabic: hadith.arabic,
                  body: hadith.english,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => HadithDetailPage(hadith: hadith),
                  )),
                ),
              );
            }),
          ],
        ],
      );
}

class _DuaTab extends StatelessWidget {
  const _DuaTab({required this.duas, required this.adhkar});

  final List<Map<String, dynamic>> duas;
  final List<Map<String, dynamic>> adhkar;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        children: [
          if (duas.isEmpty && adhkar.isEmpty)
            const EmptyHint(
              message: 'Tap the heart on a du\'a or dhikr to keep it here.',
              icon: CupertinoIcons.heart,
            ),
          if (duas.isNotEmpty) ...[
            const ContentSectionHeader(title: 'Saved du\'a'),
            const SizedBox(height: 10),
            ...duas.map((snapshot) {
              final dua = duaFromSnapshot(snapshot);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SnapshotCard(
                  title: dua.title.isEmpty ? 'Du\'a' : dua.title,
                  subtitle: dua.transliteration ?? '',
                  arabic: dua.arabicText,
                  body: dua.translation,
                  trailing: IconButton(
                    tooltip: 'Remove',
                    onPressed: () => LocalData.instance.toggleDuaFavourite(snapshot),
                    icon: const Icon(CupertinoIcons.heart_fill, color: AppColors.coral, size: 18),
                  ),
                ),
              );
            }),
          ],
          if (adhkar.isNotEmpty) ...[
            const SizedBox(height: 18),
            const ContentSectionHeader(title: 'Saved adhkar'),
            const SizedBox(height: 10),
            ...adhkar.map((snapshot) {
              final dhikr = dhikrFromSnapshot(snapshot);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SnapshotCard(
                  title: dhikr.title ?? 'Dhikr',
                  subtitle: dhikr.transliteration ?? '',
                  arabic: dhikr.arabicText,
                  body: dhikr.translation,
                  trailing: IconButton(
                    tooltip: 'Remove',
                    onPressed: () => LocalData.instance.toggleAdhkarFavourite(snapshot),
                    icon: const Icon(CupertinoIcons.heart_fill, color: AppColors.gold, size: 18),
                  ),
                ),
              );
            }),
          ],
        ],
      );
}

class _ScholarshipTab extends StatelessWidget {
  const _ScholarshipTab({required this.items});

  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        children: [
          if (items.isEmpty)
            const EmptyHint(
              message: 'Save a scholarship to track its deadline here.',
              icon: CupertinoIcons.briefcase,
            )
          else
            ...items.map((snapshot) {
              final item = scholarshipFromSnapshot(snapshot);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SnapshotCard(
                  title: item.title,
                  subtitle: '${item.provider} · ${item.deadlineText}',
                  body: item.fundingSummary,
                  trailing: IconButton(
                    tooltip: 'Remove',
                    onPressed: () => LocalData.instance.toggleScholarship(snapshot),
                    icon: const Icon(CupertinoIcons.bookmark_solid, color: AppColors.gold, size: 18),
                  ),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ScholarshipDetailPage(scholarship: item),
                  )),
                ),
              );
            }),
        ],
      );
}

class _NotesTab extends StatelessWidget {
  const _NotesTab({required this.notes});

  final Map<String, String> notes;

  String _label(String key) {
    if (key.startsWith('quran:')) {
      final parts = key.split(':');
      if (parts.length >= 3) return 'Qur\'an ${parts[1]}:${parts[2]}';
    }
    if (key.startsWith('hadith:')) return 'Hadith · ${key.substring(7)}';
    if (key.startsWith('dua:')) return 'Du\'a · ${key.substring(4)}';
    return key;
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        children: [
          if (notes.isEmpty)
            const EmptyHint(
              message: 'Notes you add to an ayah or narration appear here.',
              icon: CupertinoIcons.pencil,
            )
          else
            ...notes.entries.map((entry) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.fromLTRB(15, 13, 6, 13),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_label(entry.key),
                            style: const TextStyle(
                                color: AppColors.forest,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .4)),
                        const SizedBox(height: 5),
                        Text(entry.value,
                            style: const TextStyle(
                                color: AppColors.ink, fontSize: 13, height: 1.45)),
                      ]),
                    ),
                    IconButton(
                      tooltip: 'Delete note',
                      onPressed: () => LocalData.instance.setNote(entry.key, ''),
                      icon: const Icon(CupertinoIcons.trash, color: AppColors.muted, size: 17),
                    ),
                  ]),
                )),
        ],
      );
}

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({
    required this.title,
    required this.body,
    this.subtitle,
    this.arabic,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? arabic;
  final String body;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(15, 13, 8, 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800)),
                ),
                if (trailing != null) trailing! else const SizedBox(width: 8),
              ]),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
              ],
              if (arabic != null && arabic!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(arabic!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontFamily: 'Amiri',
                        color: AppColors.deepForest,
                        fontSize: 18,
                        height: 1.8,
                        fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 6),
              Text(body,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.ink, fontSize: 12.5, height: 1.45)),
            ]),
          ),
        ),
      );
}
