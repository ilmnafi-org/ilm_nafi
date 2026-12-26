import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/local_data.dart';
import '../theme/app_colors.dart';
import 'player_widgets.dart';

const readerThemes = <String, String>{
  'paper': 'Warm paper',
  'cream': 'Soft cream',
  'night': 'Night',
};

class ReaderPalette {
  const ReaderPalette({
    required this.background,
    required this.ink,
    required this.muted,
    required this.divider,
    required this.highlight,
  });

  final Color background;
  final Color ink;
  final Color muted;
  final Color divider;
  final Color highlight;

  static ReaderPalette of(String theme) {
    switch (theme) {
      case 'night':
        return const ReaderPalette(
          background: Color(0xFF12211E),
          ink: Color(0xFFE8F0EC),
          muted: Color(0xFF9AB2AB),
          divider: Color(0xFF27403A),
          highlight: Color(0xFF1B332D),
        );
      case 'cream':
        return const ReaderPalette(
          background: Color(0xFFFFFCF4),
          ink: AppColors.ink,
          muted: AppColors.muted,
          divider: Color(0xFFE3D7BF),
          highlight: Color(0xFFF2EBD9),
        );
      default:
        return const ReaderPalette(
          background: Color(0xFFF7F0DF),
          ink: AppColors.ink,
          muted: AppColors.muted,
          divider: Color(0xFFE3D7BF),
          highlight: Color(0xFFECE5D1),
        );
    }
  }

  bool get isDark => background.computeLuminance() < .3;
}

/// Reader appearance sheet: Arabic/translation size and reading background.
class ReaderSettingsSheet extends StatefulWidget {
  const ReaderSettingsSheet({super.key});

  @override
  State<ReaderSettingsSheet> createState() => _ReaderSettingsSheetState();
}

class _ReaderSettingsSheetState extends State<ReaderSettingsSheet> {
  @override
  Widget build(BuildContext context) {
    final prefs = LocalData.instance;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 6, 22, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            const Expanded(
              child: Text('Reading appearance',
                  style: TextStyle(
                      color: AppColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(CupertinoIcons.xmark, color: AppColors.muted),
            ),
          ]),
          const SizedBox(height: 8),
          _Label('ARABIC SIZE · ${(prefs.arabicScale * 100).round()}%'),
          Slider(
            value: prefs.arabicScale,
            min: .8,
            max: 1.6,
            divisions: 8,
            activeColor: AppColors.forest,
            onChanged: (value) => setState(() => prefs.arabicScale = value),
          ),
          _Label('TRANSLATION SIZE · ${(prefs.translationScale * 100).round()}%'),
          Slider(
            value: prefs.translationScale,
            min: .8,
            max: 1.4,
            divisions: 6,
            activeColor: AppColors.forest,
            onChanged: (value) => setState(() => prefs.translationScale = value),
          ),
          const SizedBox(height: 8),
          _Label('BACKGROUND'),
          const SizedBox(height: 8),
          Row(children: [
            for (final entry in readerThemes.entries)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => prefs.readerTheme = entry.key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      decoration: BoxDecoration(
                        color: ReaderPalette.of(entry.key).background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: prefs.readerTheme == entry.key
                              ? AppColors.forest
                              : AppColors.line,
                          width: prefs.readerTheme == entry.key ? 2 : 1,
                        ),
                      ),
                      child: Column(children: [
                        Icon(CupertinoIcons.text_alignleft,
                            size: 18, color: ReaderPalette.of(entry.key).ink),
                        const SizedBox(height: 6),
                        Text(entry.value,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: ReaderPalette.of(entry.key).ink,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => showReciterPicker(context),
            icon: const Icon(CupertinoIcons.mic, size: 17),
            label: const Text('Choose default reciter'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.forest,
              side: const BorderSide(color: AppColors.line),
              minimumSize: const Size.fromHeight(46),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Text(text,
            style: const TextStyle(
                color: AppColors.forest,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1)),
      );
}

Future<void> showReaderSettings(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => const ReaderSettingsSheet(),
    );
