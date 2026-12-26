import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/local_data.dart';
import '../models/models.dart';
import '../services/quran_audio.dart';
import '../services/quran_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';

/// Saved Qur'an playlists (surah queues) stored on the device.
class QuranPlaylistsPage extends StatefulWidget {
  const QuranPlaylistsPage({super.key});

  @override
  State<QuranPlaylistsPage> createState() => _QuranPlaylistsPageState();
}

class _QuranPlaylistsPageState extends State<QuranPlaylistsPage> {
  final _quran = const QuranService();

  Future<void> _create() async {
    final name = await _askName();
    if (name == null || !mounted) return;
    List<Surah> surahs;
    try {
      surahs = await _quran.surahs();
    } catch (_) {
      if (mounted) showSnack(context, 'Could not load the surah list.');
      return;
    }
    if (!mounted) return;
    final selected = await showModalBottomSheet<List<Surah>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (_) => _SurahMultiPicker(surahs: surahs),
    );
    if (selected == null || selected.isEmpty) return;
    final items = selected
        .map((surah) => {
              'number': surah.number,
              'name': surah.name,
              'arabic_name': surah.arabicName,
            })
        .toList();
    LocalData.instance.savePlaylist(name, items);
    if (mounted) {
      setState(() {});
      showSnack(context, 'Playlist saved with ${items.length} surahs.');
    }
  }

  Future<String?> _askName() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Playlist name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Next'),
          ),
        ],
      ),
    );
    controller.dispose();
    return name == null || name.isEmpty ? null : name;
  }

  Future<void> _play(List<Map<String, dynamic>> items) async {
    final numbers = items
        .map((item) => int.tryParse('${item['number']}') ?? 0)
        .where((value) => value > 0)
        .toList();
    if (numbers.isEmpty) return;
    await QuranAudioController.shared.playQueue(numbers);
    if (!mounted) return;
    showSnack(context, 'Playing ${numbers.length} surahs.');
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: LocalData.instance,
        builder: (context, _) {
          final playlists = LocalData.instance.playlists;
          final audio = QuranAudioController.shared;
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
                      child: Text('Playlists',
                          style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5)),
                    ),
                    IconButton(
                      tooltip: 'New playlist',
                      onPressed: _create,
                      icon: const Icon(CupertinoIcons.add_circled, color: AppColors.forest),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  const Text(
                    'Build a surah queue and let recitation continue automatically from one surah to the next.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4),
                  ),
                  const SizedBox(height: 18),
                  if (audio.surahNumber > 0)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.deepForest,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(children: [
                        const Icon(CupertinoIcons.music_note_2, color: AppColors.gold),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Now: ${audio.surahName} · ${audio.reciter.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ),
                        TextButton(
                          onPressed: audio.playing ? audio.toggle : audio.toggle,
                          child: Text(audio.playing ? 'Pause' : 'Play',
                              style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    ),
                  if (playlists.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Column(children: [
                        Icon(CupertinoIcons.music_albums, color: AppColors.muted, size: 44),
                        SizedBox(height: 12),
                        Text('No playlists yet',
                            style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 6),
                        Text('Create one and choose the surahs you want to hear.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                      ]),
                    )
                  else
                    ...playlists.map((playlist) {
                      final items = (playlist['items'] as List? ?? const [])
                          .whereType<Map>()
                          .map((item) => Map<String, dynamic>.from(item))
                          .toList();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Container(
                                width: 42,
                                height: 42,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.mist,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(CupertinoIcons.music_albums,
                                    color: AppColors.forest, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${playlist['name']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: AppColors.ink,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 3),
                                  Text('${items.length} surahs',
                                      style: const TextStyle(
                                          color: AppColors.muted, fontSize: 11.5)),
                                ]),
                              ),
                              IconButton(
                                tooltip: 'Play playlist',
                                onPressed: () => _play(items),
                                icon: const Icon(CupertinoIcons.play_circle_fill,
                                    color: AppColors.forest, size: 30),
                              ),
                              IconButton(
                                tooltip: 'Delete playlist',
                                onPressed: () {
                                  LocalData.instance.deletePlaylist('${playlist['name']}');
                                  setState(() {});
                                },
                                icon: const Icon(CupertinoIcons.trash,
                                    color: AppColors.muted, size: 18),
                              ),
                            ]),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: items
                                  .take(8)
                                  .map((item) => Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.cream,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.line),
                                        ),
                                        child: Text('${item['number']}. ${item['name']}',
                                            style: const TextStyle(
                                                color: AppColors.ink, fontSize: 9.5)),
                                      ))
                                  .toList(),
                            ),
                          ]),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _create,
                    icon: const Icon(CupertinoIcons.add, size: 18),
                    label: const Text('Create playlist'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.forest,
                      side: const BorderSide(color: AppColors.line),
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _SurahMultiPicker extends StatefulWidget {
  const _SurahMultiPicker({required this.surahs});

  final List<Surah> surahs;

  @override
  State<_SurahMultiPicker> createState() => _SurahMultiPickerState();
}

class _SurahMultiPickerState extends State<_SurahMultiPicker> {
  final _search = TextEditingController();
  final _selected = <int>{};
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Surah> get _filtered {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.surahs;
    return widget.surahs
        .where((surah) =>
            surah.name.toLowerCase().contains(query) ||
            surah.englishName.toLowerCase().contains(query) ||
            '${surah.number}' == query)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .9,
      maxChildSize: .95,
      builder: (context, controller) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text('Choose surahs (${_selected.length})',
                    style: const TextStyle(
                        color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              FilledButton(
                onPressed: _selected.isEmpty
                    ? null
                    : () => Navigator.pop(
                        context,
                        widget.surahs
                            .where((surah) => _selected.contains(surah.number))
                            .toList()),
                child: const Text('Save'),
              ),
            ]),
            const SizedBox(height: 10),
            TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search surah',
                prefixIcon: Icon(CupertinoIcons.search),
              ),
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            controller: controller,
            itemCount: items.length,
            itemBuilder: (context, index) {
              final surah = items[index];
              final selected = _selected.contains(surah.number);
              return CheckboxListTile(
                value: selected,
                onChanged: (_) => setState(() {
                  if (selected) {
                    _selected.remove(surah.number);
                  } else {
                    _selected.add(surah.number);
                  }
                }),
                activeColor: AppColors.forest,
                title: Text('${surah.number}. ${surah.name}',
                    style: const TextStyle(color: AppColors.ink, fontSize: 14)),
                subtitle: Text('${surah.ayahCount} verses',
                    style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                secondary: Text(surah.arabicName,
                    style: const TextStyle(color: AppColors.forest, fontSize: 15)),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
      ]),
    );
  }
}
