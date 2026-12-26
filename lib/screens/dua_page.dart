import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/local_data.dart';
import '../core/share_utils.dart';
import '../core/snapshots.dart';
import '../models/models.dart';
import '../services/adhkar_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/audio_clip_button.dart';
import '../widgets/content_widgets.dart';
import 'library_page.dart';

class DuaPage extends StatelessWidget {
  const DuaPage({super.key});

  static IconData iconFor(String key) {
    switch (key) {
      case 'shield':
        return CupertinoIcons.shield;
      case 'heart':
        return CupertinoIcons.heart;
      case 'compass':
        return CupertinoIcons.compass;
      case 'home':
        return CupertinoIcons.house;
      case 'map':
        return CupertinoIcons.map;
      case 'health':
        return CupertinoIcons.heart_fill;
      default:
        return CupertinoIcons.sun_max;
    }
  }

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<List<DuaCategory>>(
          load: () => const DuaService().categories(),
          loadingLabel: 'Loading du\'a',
          isEmpty: (data) => data.isEmpty,
          builder: (context, categories, refresh) => RefreshIndicator(
            color: AppColors.forest,
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Row(children: [
                  CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Text('Du\'a',
                        style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5)),
                  ),
                  IconButton(
                    tooltip: 'Saved du\'a',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LibraryPage()),
                    ),
                    icon: const Icon(CupertinoIcons.heart, color: AppColors.forest),
                  ),
                  IconButton(
                    tooltip: 'My collections',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const DuaCollectionsPage()),
                    ),
                    icon: const Icon(CupertinoIcons.folder, color: AppColors.forest),
                  ),
                ]),
                const SizedBox(height: 10),
                const Text('Sourced supplications for the moments that matter.',
                    style: TextStyle(color: AppColors.muted, fontSize: 14, height: 1.4)),
                const SizedBox(height: 20),
                ...categories.map((category) => Container(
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
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DuaCategoryPage(category: category),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.gold.withValues(alpha: .18),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child:
                                    Icon(iconFor(category.icon), color: AppColors.forest, size: 20),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(category.name,
                                          style: const TextStyle(
                                              color: AppColors.ink,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15)),
                                      if (category.description.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(category.description,
                                            style: const TextStyle(
                                                color: AppColors.muted,
                                                fontSize: 12,
                                                height: 1.35)),
                                      ],
                                    ]),
                              ),
                              const SizedBox(width: 8),
                              Text(category.arabicName,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                      color: AppColors.forest,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                            ]),
                          ),
                        ),
                      ),
                    )),
              ],
            ),
          ),
        ),
      );
}

class DuaCategoryPage extends StatefulWidget {
  const DuaCategoryPage({super.key, required this.category});

  final DuaCategory category;

  @override
  State<DuaCategoryPage> createState() => _DuaCategoryPageState();
}

class _DuaCategoryPageState extends State<DuaCategoryPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _share(Dua dua) async {
    final buffer = StringBuffer()
      ..writeln(dua.title)
      ..writeln()
      ..writeln(dua.arabicText)
      ..writeln();
    if (dua.transliteration != null && dua.transliteration!.trim().isNotEmpty) {
      buffer.writeln(dua.transliteration);
      buffer.writeln();
    }
    buffer
      ..writeln(dua.translation)
      ..writeln()
      ..write('Source: Hisnul Muslim, via Ilm Nafi');
    await shareText(buffer.toString(), subject: dua.title);
  }

  Future<void> _addToCollection(Dua dua) async {
    final collections = LocalData.instance.duaCollections.keys.toList();
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save to collection'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          if (collections.isNotEmpty)
            ...collections.map((item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(CupertinoIcons.folder, color: AppColors.forest),
                  title: Text(item),
                  onTap: () => Navigator.pop(context, item),
                )),
          TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'New collection name',
              hintText: 'For example: Morning du\'a',
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null) return;
    final existing = LocalData.instance.duaCollections[name] ?? [];
    final snapshot = duaSnapshot(dua);
    existing.removeWhere((item) => item['id'] == dua.id);
    existing.add(snapshot);
    LocalData.instance.saveDuaCollection(name, existing);
    if (mounted) showSnack(context, 'Saved to "$name".');
  }

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<List<Dua>>(
          load: () => const DuaService().duasForCategory(widget.category.id),
          loadingLabel: 'Loading du\'a',
          isEmpty: (data) => data.isEmpty,
          builder: (context, allDuas, refresh) {
            final query = _query.trim().toLowerCase();
            final duas = query.isEmpty
                ? allDuas
                : allDuas
                    .where((dua) =>
                        dua.title.toLowerCase().contains(query) ||
                        dua.translation.toLowerCase().contains(query) ||
                        dua.transliteration?.toLowerCase().contains(query) == true)
                    .toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Row(children: [
                  CircleIconButton(
                      icon: CupertinoIcons.chevron_left,
                      onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Text(widget.category.name,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.4)),
                  ),
                ]),
                if (widget.category.arabicName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(widget.category.arabicName,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(color: AppColors.forest, fontSize: 13)),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search in this category',
                    isDense: true,
                    prefixIcon: const Icon(CupertinoIcons.search, size: 18),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(CupertinoIcons.xmark_circle_fill, size: 18),
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                if (duas.isEmpty)
                  const EmptyHint(
                      message: 'No du\'a matches that search.',
                      icon: CupertinoIcons.search)
                else
                  ...duas.map((dua) {
                    final favourite = LocalData.instance.isDuaFavourite(dua.id);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        if (dua.title.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(dua.title,
                                style: const TextStyle(
                                    color: AppColors.forest,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800)),
                          ),
                        Text(
                          dua.arabicText,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                              color: AppColors.deepForest,
                              fontSize: 23,
                              height: 1.9,
                              fontWeight: FontWeight.w600),
                        ),
                        if (dua.transliteration != null &&
                            dua.transliteration!.trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(dua.transliteration!,
                              style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12.5,
                                  fontStyle: FontStyle.italic,
                                  height: 1.45)),
                        ],
                        const SizedBox(height: 10),
                        Text(dua.translation,
                            style: const TextStyle(
                                color: AppColors.ink, fontSize: 13.5, height: 1.5)),
                        const SizedBox(height: 8),
                        Row(children: [
                          if (dua.audioUrl != null && dua.audioUrl!.trim().isNotEmpty)
                            AudioClipButton(url: dua.audioUrl!, id: dua.id),
                          IconButton(
                            tooltip: favourite ? 'Remove from library' : 'Save to library',
                            onPressed: () {
                              LocalData.instance.toggleDuaFavourite(duaSnapshot(dua));
                              setState(() {});
                            },
                            icon: Icon(
                              favourite ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                              color: favourite ? AppColors.coral : AppColors.muted,
                              size: 18,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Add to collection',
                            onPressed: () => _addToCollection(dua),
                            icon: const Icon(CupertinoIcons.folder_badge_plus,
                                color: AppColors.muted, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Share du\'a',
                            onPressed: () => _share(dua),
                            icon: const Icon(CupertinoIcons.share,
                                color: AppColors.muted, size: 17),
                          ),
                          const Spacer(),
                          const Text('Hisnul Muslim',
                              style: TextStyle(color: AppColors.muted, fontSize: 9.5)),
                        ]),
                      ]),
                    );
                  }),
              ],
            );
          },
        ),
      );
}

/// Device-stored du'a collections created from the category pages.
class DuaCollectionsPage extends StatelessWidget {
  const DuaCollectionsPage({super.key});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          final collections = LocalData.instance.duaCollections;
          return Scaffold(
            backgroundColor: AppColors.cream,
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                children: [
                  Row(children: [
                    CircleIconButton(
                        icon: CupertinoIcons.chevron_left,
                        onTap: () => Navigator.pop(context)),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Text('Du\'a collections',
                          style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 24,
                              fontWeight: FontWeight.w800)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  const Text(
                      'Group the supplications you return to. Create a collection from any du\'a.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4)),
                  const SizedBox(height: 18),
                  if (collections.isEmpty)
                    const EmptyHint(
                      message:
                          'No collections yet. Open a du\'a and tap the folder icon to start one.',
                      icon: CupertinoIcons.folder,
                    )
                  else
                    ...collections.entries.map((entry) => Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    const Icon(CupertinoIcons.folder_fill,
                                        color: AppColors.forest, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(entry.key,
                                          style: const TextStyle(
                                              color: AppColors.ink,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800)),
                                    ),
                                    Text('${entry.value.length} du\'a',
                                        style: const TextStyle(
                                            color: AppColors.muted, fontSize: 10.5)),
                                    IconButton(
                                      tooltip: 'Delete collection',
                                      onPressed: () =>
                                          LocalData.instance.deleteDuaCollection(entry.key),
                                      icon: const Icon(CupertinoIcons.trash,
                                          color: AppColors.muted, size: 17),
                                    ),
                                  ]),
                                  ...entry.value.take(3).map((snapshot) {
                                    final dua = duaFromSnapshot(snapshot);
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        dua.title.isEmpty ? dua.translation : dua.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: AppColors.muted, fontSize: 11),
                                      ),
                                    );
                                  }),
                                ]),
                          ),
                        )),
                ],
              ),
            ),
          );
        },
      );
}
