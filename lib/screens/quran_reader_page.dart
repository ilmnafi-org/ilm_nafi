import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class QuranBrowsePage extends StatelessWidget {
  const QuranBrowsePage({super.key});

  void _openFilters(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 180),
        reverseDuration: Duration(milliseconds: 140),
      ),
      builder: (_) => const _QuranFilterPanel(),
    );
  }

  void _openReader(BuildContext context, String name, String arabic, int ayah) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuranReaderPage(
          surahName: name,
          arabicName: arabic,
          initialAyah: ayah,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const surahs = [
      ('Al-Fatihah', 'الفاتحة', 7),
      ('Al-Baqarah', 'البقرة', 286),
      ('Aal-E-Imran', 'آل عمران', 200),
      ('An-Nisa', 'النساء', 176),
      ('Al-Kahf', 'الكهف', 110),
    ];

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          children: [
            const _QuranPageTitle(),
            const SizedBox(height: 21),
            TextField(
              decoration: InputDecoration(
                hintText: 'Search a surah or ayah',
                prefixIcon: const Icon(CupertinoIcons.search),
                suffixIcon: IconButton(
                  tooltip: 'Open filters',
                  onPressed: () => _openFilters(context),
                  icon: const Icon(CupertinoIcons.slider_horizontal_3),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _QuranContinueCard(onTap: () => _openReader(context, 'Al-Kahf', 'الكهف', 12)),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Surahs', style: TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
                Text('114 total', style: const TextStyle(color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 10),
            ...surahs.map(
              (surah) => QuranSurahTile(
                number: surahs.indexOf(surah) + 1,
                name: surah.$1,
                arabic: surah.$2,
                verses: surah.$3,
                onTap: () => _openReader(context, surah.$1, surah.$2, 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuranPageTitle extends StatelessWidget {
  const _QuranPageTitle();

  @override
  Widget build(BuildContext context) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('YOUR RECITATION', style: TextStyle(color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
          SizedBox(height: 7),
          Text("Qur'an", style: TextStyle(color: AppColors.ink, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.8)),
        ],
      );
}

class _QuranContinueCard extends StatelessWidget {
  final VoidCallback onTap;
  const _QuranContinueCard({required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.deepForest,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
            child: const Row(
              children: [
                SizedBox(width: 56, height: 64, child: DecoratedBox(decoration: BoxDecoration(color: Color(0x2EE7B967), borderRadius: BorderRadius.all(Radius.circular(15))), child: Icon(CupertinoIcons.book, color: AppColors.gold, size: 30))),
                SizedBox(width: 15),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('CONTINUE READING', style: TextStyle(color: AppColors.mint, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)), SizedBox(height: 6), Text('Surah Al-Kahf · Ayah 12', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)), SizedBox(height: 4), Text('Read with Abdul Basit', style: TextStyle(color: Colors.white60, fontSize: 12))])),
                Icon(CupertinoIcons.chevron_right, color: Colors.white70, size: 17),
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

  const QuranSurahTile({required this.number, required this.name, required this.arabic, required this.verses, required this.onTap});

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
                Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(12)), child: Text('$number', style: const TextStyle(color: AppColors.forest, fontWeight: FontWeight.w800))),
                const SizedBox(width: 15),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)), const SizedBox(height: 5), Text('$verses verses', style: const TextStyle(color: AppColors.muted, fontSize: 12))])),
                Text(arabic, textDirection: TextDirection.rtl, style: const TextStyle(color: AppColors.forest, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(width: 9),
                const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 16),
              ],
            ),
          ),
        ),
      );
}

class _QuranFilterPanel extends StatefulWidget {
  const _QuranFilterPanel();

  @override
  State<_QuranFilterPanel> createState() => _QuranFilterPanelState();
}

class _QuranFilterPanelState extends State<_QuranFilterPanel> {
  String _view = 'Surahs';
  String _sort = 'Alphabetical';
  bool _bookmarksOnly = false;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Qur’an filters', style: TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 20),
              const Text('Browse by', style: TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: ['Surahs', 'Juz', 'Bookmarks'].map((item) => ChoiceChip(label: Text(item), selected: _view == item, onSelected: (_) => setState(() => _view = item), selectedColor: AppColors.mist)).toList()),
              const SizedBox(height: 16),
              const Text('Sort by', style: TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: ['Alphabetical', 'Progress'].map((item) => ChoiceChip(label: Text(item), selected: _sort == item, onSelected: (_) => setState(() => _sort = item), selectedColor: AppColors.mist)).toList()),
              SwitchListTile.adaptive(contentPadding: EdgeInsets.zero, title: const Text('Only show bookmarked', style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)), value: _bookmarksOnly, onChanged: (value) => setState(() => _bookmarksOnly = value), activeColor: AppColors.forest),
              const SizedBox(height: 4),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Apply filters'))),
            ],
          ),
        ),
      );
}

class QuranReaderPage extends StatefulWidget {
  final String surahName;
  final String arabicName;
  final int initialAyah;

  const QuranReaderPage({
    super.key,
    required this.surahName,
    required this.arabicName,
    this.initialAyah = 1,
  });

  @override
  State<QuranReaderPage> createState() => _QuranReaderPageState();
}

class _QuranReaderPageState extends State<QuranReaderPage> {
  bool _showTranslation = true;
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F0DF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F0DF),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink),
        ),
        title: Column(
          children: [
            Text(widget.surahName, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
            Text(widget.arabicName, style: const TextStyle(color: AppColors.forest, fontSize: 12)),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(CupertinoIcons.bookmark, color: AppColors.ink),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('JUZ 15', style: TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                Text('PAGE 293', style: const TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              ],
            ),
          ),
          Container(height: 1, color: const Color(0xFFE3D7BF)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 130),
              children: [
                const Text(
                  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.deepForest, fontSize: 23, height: 1.7, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 27),
                _AyahBlock(
                  number: widget.initialAyah,
                  arabic: 'الْحَمْدُ لِلَّهِ الَّذِي أَنْزَلَ عَلَىٰ عَبْدِهِ الْكِتَابَ وَلَمْ يَجْعَلْ لَهُ عِوَجًا',
                  translation: 'All praise is for Allah Who has revealed the Book to His servant, allowing no crookedness in it.',
                  highlighted: true,
                  showTranslation: _showTranslation,
                ),
                _AyahBlock(
                  number: widget.initialAyah + 1,
                  arabic: 'قَيِّمًا لِيُنْذِرَ بَأْسًا شَدِيدًا مِنْ لَدُنْهُ وَيُبَشِّرَ الْمُؤْمِنِينَ',
                  translation: 'A perfectly straight Book to warn of severe punishment from Him and give good news to the believers.',
                  showTranslation: _showTranslation,
                ),
                _AyahBlock(
                  number: widget.initialAyah + 2,
                  arabic: 'الَّذِينَ يَعْمَلُونَ الصَّالِحَاتِ أَنَّ لَهُمْ أَجْرًا حَسَنًا',
                  translation: 'Those who do good deeds will have an excellent reward.',
                  showTranslation: _showTranslation,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomSheet: _ReaderControls(
        playing: _playing,
        showTranslation: _showTranslation,
        onPlay: () => setState(() => _playing = !_playing),
        onTranslation: () => setState(() => _showTranslation = !_showTranslation),
      ),
    );
  }
}

class _AyahBlock extends StatelessWidget {
  final int number;
  final String arabic;
  final String translation;
  final bool highlighted;
  final bool showTranslation;

  const _AyahBlock({
    required this.number,
    required this.arabic,
    required this.translation,
    this.highlighted = false,
    required this.showTranslation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 16),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFFECE5D1) : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        border: highlighted ? Border.all(color: const Color(0xFFD8CBAE)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            arabic,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.deepForest, fontSize: 26, height: 1.9, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.forest, shape: BoxShape.circle),
                child: Text('$number', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              ),
              const Spacer(),
              const Icon(CupertinoIcons.bookmark, color: AppColors.muted, size: 17),
              const SizedBox(width: 15),
              const Icon(CupertinoIcons.speaker_2, color: AppColors.muted, size: 18),
            ],
          ),
          if (showTranslation) ...[
            const SizedBox(height: 13),
            Text(translation, style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.45)),
          ],
        ],
      ),
    );
  }
}

class _ReaderControls extends StatelessWidget {
  final bool playing;
  final bool showTranslation;
  final VoidCallback onPlay;
  final VoidCallback onTranslation;

  const _ReaderControls({
    required this.playing,
    required this.showTranslation,
    required this.onPlay,
    required this.onTranslation,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFFCF4),
      elevation: 12,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
          child: Row(
            children: [
              IconButton(
                onPressed: onTranslation,
                icon: Icon(showTranslation ? CupertinoIcons.text_bubble : CupertinoIcons.text_bubble_fill, color: AppColors.forest),
                tooltip: 'Toggle translation',
              ),
              const SizedBox(width: 5),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: const LinearProgressIndicator(value: .28, minHeight: 5, color: AppColors.gold, backgroundColor: AppColors.mist),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: onPlay,
                icon: Icon(playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill, color: AppColors.forest),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
