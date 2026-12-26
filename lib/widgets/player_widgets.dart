import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/quran_audio.dart';
import '../theme/app_colors.dart';
import 'async_view.dart';

String formatPlaybackTime(Duration value) {
  final hours = value.inHours;
  final minutes = value.inMinutes.remainder(60);
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (hours > 0) return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
  return '$minutes:$seconds';
}

/// Opens the full Qur'an player as a rounded bottom sheet.
Future<void> showQuranPlayer(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QuranExpandedPlayer(),
    );

/// Opens the reciter catalogue for the shared player.
Future<void> showReciterPicker(BuildContext context) async {
  final selected = await showModalBottomSheet<QuranReciter>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (_) => ReciterPickerSheet(
      reciters: QuranAudioController.shared.reciters,
      selectedId: QuranAudioController.shared.reciter.id,
    ),
  );
  if (selected != null) {
    await QuranAudioController.shared.selectReciter(selected);
  }
}

/// Slim, persistent player shown above the bottom navigation bar on every tab.
class QuranMiniBar extends StatelessWidget {
  const QuranMiniBar({super.key, this.margin = const EdgeInsets.fromLTRB(12, 0, 12, 8)});

  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: QuranAudioController.shared,
        builder: (context, _) {
          final audio = QuranAudioController.shared;
          if (!audio.hasCurrent && !audio.loading && audio.error == null) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: margin,
            child: Material(
              color: AppColors.deepForest,
              borderRadius: BorderRadius.circular(20),
              elevation: 6,
              shadowColor: AppColors.deepForest.withValues(alpha: .3),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => showQuranPlayer(context),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
                  child: Row(children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: .18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(CupertinoIcons.music_note_2,
                          color: AppColors.gold, size: 17),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Surah ${audio.surahName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(
                            audio.error ?? audio.reciter.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: audio.error != null
                                    ? const Color(0xFFFFB4A8)
                                    : AppColors.mint,
                                fontSize: 10.5),
                          ),
                          const SizedBox(height: 5),
                          _MiniProgress(audio: audio),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: audio.playing ? 'Pause' : 'Play',
                      onPressed: audio.toggle,
                      icon: audio.loading
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: AppColors.gold),
                            )
                          : Icon(
                              audio.playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                              color: AppColors.gold,
                              size: 22,
                            ),
                    ),
                    IconButton(
                      tooltip: 'Close player',
                      onPressed: audio.dismiss,
                      icon: const Icon(CupertinoIcons.xmark,
                          color: Colors.white54, size: 17),
                    ),
                  ]),
                ),
              ),
            ),
          );
        },
      );
}

class _MiniProgress extends StatelessWidget {
  const _MiniProgress({required this.audio});

  final QuranAudioController audio;

  @override
  Widget build(BuildContext context) => StreamBuilder<Duration?>(
        stream: audio.durationStream,
        builder: (context, durationSnapshot) {
          final duration = durationSnapshot.data ?? Duration.zero;
          return StreamBuilder<Duration>(
            stream: audio.positionStream,
            builder: (context, positionSnapshot) {
              final position = positionSnapshot.data ?? Duration.zero;
              final total = duration.inMilliseconds;
              final value = total > 0
                  ? (position.inMilliseconds / total).clamp(0.0, 1.0)
                  : 0.0;
              return ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value.toDouble(),
                  minHeight: 2.5,
                  backgroundColor: Colors.white.withValues(alpha: .16),
                  color: AppColors.gold,
                ),
              );
            },
          );
        },
      );
}

/// Full player with seek, transport, reciter, repeat, speed and sleep timer.
class QuranExpandedPlayer extends StatefulWidget {
  const QuranExpandedPlayer({super.key});

  @override
  State<QuranExpandedPlayer> createState() => _QuranExpandedPlayerState();
}

class _QuranExpandedPlayerState extends State<QuranExpandedPlayer> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final audio = QuranAudioController.shared;
    final maxHeight = MediaQuery.sizeOf(context).height * .9;
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: const BoxDecoration(
          color: Color(0xFFFFFCF4),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListenableBuilder(
          listenable: audio,
          builder: (context, _) {
            final canStep = audio.hasCurrent && !audio.loading;
            return Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD8CCB4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 12, 0),
                child: Row(children: [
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
                ]),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(22, 2, 22, 22),
                  children: [
                    Center(
                      child: Container(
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
                        child: const Icon(CupertinoIcons.music_note_2,
                            color: AppColors.gold, size: 36),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Surah ${audio.surahName}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(
                      audio.isChapter ? audio.reciter.name : audio.statusLabel,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: audio.error != null
                            ? const Color(0xFFB3261E)
                            : AppColors.muted,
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
                            final positionMs = position.inMilliseconds
                                .clamp(0, totalMs > 0 ? totalMs : 0);
                            final rawValue =
                                totalMs > 0 ? (positionMs / totalMs).clamp(0.0, 1.0) : 0.0;
                            final value = (_dragValue ?? rawValue).toDouble();
                            return Column(children: [
                              SizedBox(
                                height: 32,
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 7),
                                    overlayShape: const RoundSliderOverlayShape(
                                        overlayRadius: 14),
                                    activeTrackColor: AppColors.forest,
                                    inactiveTrackColor: AppColors.mist,
                                    thumbColor: AppColors.forest,
                                  ),
                                  child: Slider(
                                    value: value,
                                    onChanged: canStep && totalMs > 0
                                        ? (next) => setState(() => _dragValue = next)
                                        : null,
                                    onChangeEnd: canStep && totalMs > 0
                                        ? (next) {
                                            setState(() => _dragValue = null);
                                            audio.seek(Duration(
                                                milliseconds: (next * totalMs).round()));
                                          }
                                        : null,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Row(children: [
                                  Text(formatPlaybackTime(position),
                                      style: const TextStyle(
                                          color: AppColors.muted, fontSize: 10.5)),
                                  const Spacer(),
                                  Text(formatPlaybackTime(duration),
                                      style: const TextStyle(
                                          color: AppColors.muted, fontSize: 10.5)),
                                ]),
                              ),
                            ]);
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      _BigControlButton(
                        tooltip: 'Previous surah',
                        icon: CupertinoIcons.backward_end_fill,
                        size: 44,
                        enabled: audio.surahNumber > 0,
                        onTap: audio.skipToPreviousSurah,
                      ),
                      const SizedBox(width: 12),
                      _BigControlButton(
                        tooltip: audio.isChapter ? 'Rewind 10 seconds' : 'Previous ayah',
                        icon: CupertinoIcons.chevron_back,
                        size: 44,
                        enabled: canStep,
                        onTap: audio.skipPrevious,
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 62,
                        height: 62,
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
                                      size: 27,
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _BigControlButton(
                        tooltip: audio.isChapter ? 'Forward 10 seconds' : 'Next ayah',
                        icon: CupertinoIcons.chevron_forward,
                        size: 44,
                        enabled: canStep,
                        onTap: audio.skipNext,
                      ),
                      const SizedBox(width: 12),
                      _BigControlButton(
                        tooltip: 'Next surah',
                        icon: CupertinoIcons.forward_end_fill,
                        size: 44,
                        enabled: audio.surahNumber > 0,
                        onTap: audio.skipToNextSurah,
                      ),
                    ]),
                    const SizedBox(height: 16),
                    Material(
                      color: AppColors.mist,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => showReciterPicker(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                          child: Row(children: [
                            const Icon(CupertinoIcons.mic_fill,
                                color: AppColors.forest, size: 17),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(audio.reciter.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: AppColors.ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800)),
                            ),
                            const Text('Change',
                                style: TextStyle(
                                    color: AppColors.forest,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800)),
                            const Icon(CupertinoIcons.chevron_right,
                                color: AppColors.forest, size: 14),
                          ]),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _PlayerGroupLabel('PLAYBACK SPEED'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final speed in const [0.75, 1.0, 1.25, 1.5, 1.75, 2.0])
                          _ChoicePill(
                            label: speed == 1 ? '1x' : '${speed}x',
                            selected: (audio.speed - speed).abs() < .01,
                            onTap: () => audio.setSpeed(speed),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _PlayerGroupLabel('REPEAT'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final entry in const {
                          'off': 'Off',
                          'ayah': 'Ayah',
                          'surah': 'Surah',
                          'all': 'Continue',
                        }.entries)
                          _ChoicePill(
                            label: entry.value,
                            selected: audio.repeatMode == entry.key,
                            onTap: () => audio.setRepeatMode(entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _PlayerGroupLabel('SLEEP TIMER'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        _ChoicePill(
                          label: audio.sleepTimerActive ? 'Off' : 'Off',
                          selected: !audio.sleepTimerActive,
                          onTap: () => audio.setSleepTimer(null),
                        ),
                        for (final minutes in const [15, 30, 45, 60])
                          _ChoicePill(
                            label: '${minutes}m',
                            selected: audio.sleepTimerActive &&
                                audio.sleepRemaining.inMinutes <= minutes &&
                                audio.sleepRemaining.inMinutes > minutes - 16,
                            onTap: () =>
                                audio.setSleepTimer(Duration(minutes: minutes)),
                          ),
                      ],
                    ),
                    if (audio.sleepTimerActive) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Pausing in ${formatPlaybackTime(audio.sleepRemaining)}',
                        style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
                      ),
                    ],
                  ],
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class _PlayerGroupLabel extends StatelessWidget {
  const _PlayerGroupLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(label,
      style: const TextStyle(
          color: AppColors.forest,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2));
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.forest : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? AppColors.forest : AppColors.line),
          ),
          child: Text(label,
              style: TextStyle(
                  color: selected ? Colors.white : AppColors.ink,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700)),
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
                size: 20,
                color: enabled ? AppColors.forest : AppColors.muted.withValues(alpha: .4),
              ),
            ),
          ),
        ),
      );
}

/// Searchable catalogue of chapter and ayah reciters.
class ReciterPickerSheet extends StatefulWidget {
  const ReciterPickerSheet({
    super.key,
    required this.reciters,
    required this.selectedId,
  });

  final List<QuranReciter> reciters;
  final String selectedId;

  @override
  State<ReciterPickerSheet> createState() => _ReciterPickerSheetState();
}

class _ReciterPickerSheetState extends State<ReciterPickerSheet> {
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
        builder: (context, controller) => Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Reciter',
                  style: TextStyle(
                      color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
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
                  prefixIcon:
                      const Icon(CupertinoIcons.search, size: 18, color: AppColors.forest),
                  filled: true,
                  fillColor: AppColors.mist,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ]),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: EmptyHint(message: 'No reciter matches that search.'),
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
                              size: 17,
                              color: selected ? Colors.white : AppColors.forest),
                        ),
                        title: Text(reciter.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w700,
                                fontSize: 14)),
                        subtitle: details.isEmpty
                            ? null
                            : Text(details,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 11.5,
                                    height: 1.35)),
                        trailing: selected
                            ? const Icon(CupertinoIcons.check_mark_circled_solid,
                                color: AppColors.forest)
                            : null,
                      );
                    },
                  ),
          ),
          const SizedBox(height: 6),
        ]),
      ),
    );
  }
}
