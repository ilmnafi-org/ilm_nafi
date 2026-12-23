import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../i18n/app_language.dart';
import '../theme/app_colors.dart';
import '../widgets/brand_logo.dart';
import 'learn_page.dart';
import 'profile_page.dart';
import 'quran_reader_page.dart';
import 'opportunities_page.dart';
import 'salah_page.dart';
import 'notifications_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _HomePage(),
      const QuranBrowsePage(),
      const _PracticePage(),
      const LearnPage(),
      const ProfilePage(),
    ];
    final strings = context.strings;
    final destinations = [
      _Destination(strings.home, CupertinoIcons.house),
      _Destination(strings.quran, CupertinoIcons.book),
      _Destination(strings.practice, CupertinoIcons.bolt),
      _Destination(strings.learn, CupertinoIcons.book_circle),
      _Destination(strings.profile, CupertinoIcons.person),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(.045, 0), end: Offset.zero).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(_selectedIndex), child: pages[_selectedIndex]),
      ),
      bottomNavigationBar: _BottomNav(
        selectedIndex: _selectedIndex,
        destinations: destinations,
        onSelected: (index) => setState(() => _selectedIndex = index),
      ),
    );
  }
}

class _Destination {
  final String label;
  final IconData icon;
  const _Destination(this.label, this.icon);
}

class _BottomNav extends StatelessWidget {
  final int selectedIndex;
  final List<_Destination> destinations;
  final ValueChanged<int> onSelected;

  const _BottomNav({required this.selectedIndex, required this.destinations, required this.onSelected});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [BoxShadow(color: AppColors.deepForest.withOpacity(.08), blurRadius: 20, offset: const Offset(0, -5))],
            border: const Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(destinations.length, (index) {
              final destination = destinations[index];
              final selected = selectedIndex == index;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onSelected(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.mist : Colors.transparent,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(destination.icon, size: 22, color: selected ? AppColors.forest : AppColors.muted),
                        ),
                        const SizedBox(height: 3),
                        Text(destination.label, style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, color: selected ? AppColors.forest : AppColors.muted)),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      );
}

class _HomePage extends StatelessWidget {
  const _HomePage();

  @override
  Widget build(BuildContext context) => _PageScaffold(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const BrandLogo(compact: true),
              _RoundIconButton(icon: CupertinoIcons.bell, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage()))),
            ]),
            const SizedBox(height: 27),
            const Text('Assalamu alaikum, Amina', style: TextStyle(color: AppColors.muted, fontSize: 14)),
            const SizedBox(height: 5),
            const Text('Make today meaningful.', style: TextStyle(color: AppColors.ink, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.7)),
            const SizedBox(height: 20),
            _SalahCard(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalahPage()))),
            const SizedBox(height: 22),
            const _SectionHeader(title: "Today's practice", action: 'See all'),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _PracticeMiniCard(icon: CupertinoIcons.waveform, color: AppColors.gold, title: 'Muraja\'ah', subtitle: '12 min left', progress: .62)),
              const SizedBox(width: 12),
              Expanded(child: _PracticeMiniCard(icon: CupertinoIcons.check_mark_circled, color: AppColors.coral, title: 'Salah', subtitle: '3 of 5 done', progress: .6)),
            ]),
            const SizedBox(height: 24),
            const _SectionHeader(title: 'Continue reading', action: 'Open Qur\'an'),
            const SizedBox(height: 12),
            _QuranContinueCard(),
            const SizedBox(height: 24),
            _OpportunitiesPreviewCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const OpportunitiesPage()),
              ),
            ),
            const SizedBox(height: 24),
            const _SectionHeader(title: 'A moment of remembrance'),
            const SizedBox(height: 12),
            _DuaCard(),
          ],
        ),
      );
}

class _SalahCard extends StatelessWidget {
  final VoidCallback onTap;

  const _SalahCard({required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(children: [
                  Container(width: 38, height: 38, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFFFF0DC), borderRadius: BorderRadius.circular(13)), child: const Icon(CupertinoIcons.sun_max, color: AppColors.coral, size: 20)),
                  const SizedBox(width: 11),
                  const Text('Next salah', style: TextStyle(color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
                ]),
                const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 17),
              ]),
              const SizedBox(height: 18),
              const Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('Asr', style: TextStyle(color: AppColors.ink, fontSize: 28, fontWeight: FontWeight.w800)),
                SizedBox(width: 10),
                Padding(padding: EdgeInsets.only(bottom: 4), child: Text('in 01:42:18', style: TextStyle(color: AppColors.muted, fontSize: 13))),
              ]),
              const SizedBox(height: 15),
              ClipRRect(borderRadius: BorderRadius.circular(5), child: const LinearProgressIndicator(value: .55, minHeight: 5, backgroundColor: Color(0xFFF1E9DF), color: AppColors.coral)),
              const SizedBox(height: 8),
              const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Dhuhr 1:18 PM', style: TextStyle(color: AppColors.muted, fontSize: 12)), Text('Asr 4:32 PM', style: TextStyle(color: AppColors.muted, fontSize: 12))]),
            ]),
          ),
        ),
      );
}

class _LegacySalahCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.deepForest, AppColors.forest], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: AppColors.forest.withOpacity(.2), blurRadius: 18, offset: const Offset(0, 9))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('NEXT SALAH', style: TextStyle(color: AppColors.mint, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(20)), child: const Text('Lagos · Today', style: TextStyle(color: Colors.white, fontSize: 11))),
          ]),
          const SizedBox(height: 18),
          const Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('Asr', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
            SizedBox(width: 10),
            Padding(padding: EdgeInsets.only(bottom: 3), child: Text('in 01:42:18', style: TextStyle(color: AppColors.mint, fontSize: 14))),
          ]),
          const SizedBox(height: 15),
          ClipRRect(borderRadius: BorderRadius.circular(5), child: const LinearProgressIndicator(value: .55, minHeight: 6, backgroundColor: Color(0x335B9D87), color: AppColors.gold)),
          const SizedBox(height: 8),
          const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Dhuhr 1:18 PM', style: TextStyle(color: Colors.white70, fontSize: 12)), Text('Asr 4:32 PM', style: TextStyle(color: Colors.white70, fontSize: 12))]),
        ]),
      );
}

class _QuranContinueCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
        child: Row(children: [
          Container(width: 48, height: 58, decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(12)), child: const Icon(CupertinoIcons.book, color: AppColors.forest, size: 27)),
          const SizedBox(width: 14),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Surah Al-Kahf', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)), SizedBox(height: 4), Text('Ayah 12 · 18% complete', style: TextStyle(fontSize: 13, color: AppColors.muted))])),
          const Icon(CupertinoIcons.play_circle_fill, color: AppColors.forest, size: 30),
        ]),
      );
}

class _DuaCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(19, 17, 19, 18),
        decoration: BoxDecoration(color: const Color(0xFFFFF5E4), borderRadius: BorderRadius.circular(20)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('رَبِّ زِدْنِي عِلْمًا', textDirection: TextDirection.rtl, style: TextStyle(color: AppColors.deepForest, fontSize: 24, fontWeight: FontWeight.w700)),
          SizedBox(height: 7),
          Text('“My Lord, increase me in knowledge.”', style: TextStyle(color: AppColors.ink, fontSize: 13, fontStyle: FontStyle.italic)),
        ]),
      );
}

class _OpportunitiesPreviewCard extends StatelessWidget {
  final VoidCallback onTap;
  const _OpportunitiesPreviewCard({required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withOpacity(.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(CupertinoIcons.briefcase, color: AppColors.forest, size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('EXPLORE OPPORTUNITIES', style: TextStyle(color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      SizedBox(height: 6),
                      Text('Scholarships, programs and more', style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
                    ],
                  ),
                ),
                const Icon(CupertinoIcons.arrow_up_right, color: AppColors.forest, size: 19),
              ],
            ),
          ),
        ),
      );
}

class _PracticeMiniCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final double progress;
  const _PracticeMiniCard({required this.icon, required this.color, required this.title, required this.subtitle, required this.progress});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withOpacity(.12), shape: BoxShape.circle), child: Icon(icon, size: 19, color: color)),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: progress, minHeight: 5, backgroundColor: color.withOpacity(.12), color: color)),
        ]),
      );
}

class _QuranPage extends StatelessWidget {
  const _QuranPage();

  @override
  Widget build(BuildContext context) => _PageScaffold(child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 28), children: [
        const _PageTitle(eyebrow: 'YOUR RECITATION', title: "Qur'an"),
        const SizedBox(height: 21),
        TextField(decoration: InputDecoration(hintText: 'Search a surah or ayah', prefixIcon: const Icon(CupertinoIcons.search), suffixIcon: IconButton(onPressed: () {}, icon: const Icon(CupertinoIcons.slider_horizontal_3)))),
        const SizedBox(height: 20),
        _QuranHero(),
        const SizedBox(height: 25),
        const _SectionHeader(title: 'Surahs', action: 'See all'),
        const SizedBox(height: 10),
        ...['Al-Fatihah', 'Al-Baqarah', 'Aal-E-Imran', 'An-Nisa'].asMap().entries.map((entry) => _SurahRow(number: entry.key + 1, name: entry.value, arabic: ['الفاتحة', 'البقرة', 'آل عمران', 'النساء'][entry.key], verses: [7, 286, 200, 176][entry.key])),
      ]));
}

class _QuranHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppColors.deepForest, borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          Container(width: 56, height: 64, decoration: BoxDecoration(color: AppColors.gold.withOpacity(.18), borderRadius: BorderRadius.circular(15)), child: const Icon(CupertinoIcons.book, color: AppColors.gold, size: 30)),
          const SizedBox(width: 15),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Continue where you left off', style: TextStyle(color: AppColors.mint, fontSize: 12)), SizedBox(height: 6), Text('Surah Al-Kahf · Ayah 12', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)), SizedBox(height: 4), Text('Read with Abdul Basit', style: TextStyle(color: Colors.white60, fontSize: 12))])),
          const Icon(CupertinoIcons.chevron_right, color: Colors.white70, size: 17),
        ]),
      );
}

class _SurahRow extends StatelessWidget {
  final int number;
  final String name;
  final String arabic;
  final int verses;
  const _SurahRow({required this.number, required this.name, required this.arabic, required this.verses});

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: [
        Container(width: 38, height: 38, alignment: Alignment.center, decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(12)), child: Text('$number', style: const TextStyle(color: AppColors.forest, fontWeight: FontWeight.w800))),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800)), const SizedBox(height: 3), Text('$verses verses', style: const TextStyle(color: AppColors.muted, fontSize: 12))])),
        Text(arabic, textDirection: TextDirection.rtl, style: const TextStyle(color: AppColors.forest, fontSize: 17, fontWeight: FontWeight.w700)),
      ]));
}

class _PracticePage extends StatelessWidget {
  const _PracticePage();

  @override
  Widget build(BuildContext context) => _PageScaffold(child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 28), children: [
        const _PageTitle(eyebrow: 'BUILD THE HABIT', title: 'Practice'),
        const SizedBox(height: 10),
        const Text('Small, consistent steps that stay with you.', style: TextStyle(color: AppColors.muted, fontSize: 15)),
        const SizedBox(height: 23),
        _GhostMurajaahCard(),
        const SizedBox(height: 15),
        _AccountabilityCard(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalahPage()))),
        const SizedBox(height: 26),
        const _SectionHeader(title: 'Your rhythm'),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)), child: Row(children: [
          _Stat(value: '7', label: 'day streak'), const _VerticalDivider(), _Stat(value: '42', label: 'minutes'), const _VerticalDivider(), _Stat(value: '86%', label: 'this week'),
        ])),
      ]));
}

class _GhostMurajaahCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: const Color(0xFFEFF4EC), borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: AppColors.forest.withOpacity(.1), borderRadius: BorderRadius.circular(20)), child: const Text('FEATURED PRACTICE', style: TextStyle(color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1))), const Icon(CupertinoIcons.waveform, color: AppColors.coral, size: 27)]),
        const SizedBox(height: 17),
        const Text("Ghost Muraja'ah", style: TextStyle(color: AppColors.deepForest, fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -.5)),
        const SizedBox(height: 7),
        const Text('Recite from memory. Get a gentle, private check-in without seeing the page.', style: TextStyle(color: AppColors.muted, height: 1.35, fontSize: 14)),
        const SizedBox(height: 17),
        Row(children: [Expanded(child: _ActionButton(label: 'Start session', icon: CupertinoIcons.mic, filled: true)), const SizedBox(width: 9), _RoundIconButton(icon: CupertinoIcons.ellipsis, onTap: () {})]),
      ]));
}

class _AccountabilityCard extends StatelessWidget {
  final VoidCallback onTap;

  const _AccountabilityCard({required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
            child: Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFFFF0DC), shape: BoxShape.circle), child: const Icon(CupertinoIcons.check_mark_circled, color: AppColors.coral)),
              const SizedBox(width: 14),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Salah Accountability', style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800)), SizedBox(height: 4), Text('Keep your five prayers visible and yours.', style: TextStyle(color: AppColors.muted, fontSize: 12))])),
              const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 16),
            ]),
          ),
        ),
      );
}

class _LearnPage extends StatelessWidget {
  const _LearnPage();

  @override
  Widget build(BuildContext context) => _PageScaffold(child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 28), children: [
        const _PageTitle(eyebrow: 'GROW WITH INTENTION', title: 'Learn'),
        const SizedBox(height: 10),
        const Text('A focused library for the things you are ready to learn next.', style: TextStyle(color: AppColors.muted, fontSize: 15, height: 1.35)),
        const SizedBox(height: 23),
        _LearnCard(icon: CupertinoIcons.textformat, color: AppColors.forest, title: 'Everyday Arabic', subtitle: 'Build a living vocabulary in 10 minutes a day.', action: 'Continue · 32%'),
        const SizedBox(height: 12),
        _LearnCard(icon: CupertinoIcons.waveform, color: AppColors.coral, title: 'Tajweed essentials', subtitle: 'Learn the sounds that make recitation beautiful.', action: '4 lessons'),
        const SizedBox(height: 12),
        _LearnCard(icon: CupertinoIcons.book, color: AppColors.gold, title: 'Hadith reflections', subtitle: 'One clear, relevant lesson for your week.', action: 'Start reading'),
      ]));
}

class _LearnCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String action;
  const _LearnCard({required this.icon, required this.color, required this.title, required this.subtitle, required this.action});

  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(21), border: Border.all(color: AppColors.line)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Container(width: 42, height: 42, decoration: BoxDecoration(color: color.withOpacity(.13), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: color)), const Spacer(), const Icon(CupertinoIcons.arrow_up_right, color: AppColors.muted, size: 19)]),
        const SizedBox(height: 17),
        Text(title, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 17)),
        const SizedBox(height: 5), Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.3)),
        const SizedBox(height: 14), Text(action, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12)),
      ]));
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage();

  @override
  Widget build(BuildContext context) => _PageScaffold(child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 28), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const _PageTitle(eyebrow: 'YOUR JOURNEY', title: 'Profile'), _RoundIconButton(icon: CupertinoIcons.gear, onTap: () {})]),
        const SizedBox(height: 23),
        Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: AppColors.deepForest, borderRadius: BorderRadius.circular(24)), child: Row(children: [
          Container(width: 58, height: 58, alignment: Alignment.center, decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle), child: const Text('A', style: TextStyle(color: AppColors.deepForest, fontSize: 24, fontWeight: FontWeight.w800))),
          const SizedBox(width: 14), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Amina Yusuf', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)), SizedBox(height: 4), Text('Learning with consistency', style: TextStyle(color: AppColors.mint, fontSize: 12))])),
          const Icon(CupertinoIcons.pencil, color: Colors.white70, size: 19),
        ])),
        const SizedBox(height: 24), const _SectionHeader(title: 'Your progress'), const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)), child: Row(children: [_Stat(value: '7', label: 'day streak'), const _VerticalDivider(), _Stat(value: '18%', label: 'Qur\'an'), const _VerticalDivider(), _Stat(value: '12', label: 'sessions')])),
        const SizedBox(height: 25), const _SectionHeader(title: 'Saved & settings'), const SizedBox(height: 8),
        ...[('Bookmarks', CupertinoIcons.bookmark), ('Audio & reciters', CupertinoIcons.headphones), ('Notifications', CupertinoIcons.bell)].map((item) => ListTile(contentPadding: EdgeInsets.zero, leading: Icon(item.$2, color: AppColors.forest), title: Text(item.$1, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)), trailing: const Icon(CupertinoIcons.chevron_right, color: AppColors.muted))),
      ]));
}

class _PageScaffold extends StatelessWidget {
  final Widget child;
  const _PageScaffold({required this.child});
  @override
  Widget build(BuildContext context) => SafeArea(child: child);
}

class _PageTitle extends StatelessWidget {
  final String eyebrow;
  final String title;
  const _PageTitle({required this.eyebrow, required this.title});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(eyebrow, style: const TextStyle(color: AppColors.forest, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4)), const SizedBox(height: 7), Text(title, style: const TextStyle(color: AppColors.ink, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.8))]);
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  const _SectionHeader({required this.title, this.action});
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: const TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)), if (action != null) Text(action!, style: const TextStyle(color: AppColors.forest, fontSize: 12, fontWeight: FontWeight.w800))]);
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: AppColors.ink, size: 20),
          ),
        ),
      );
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;
  const _ActionButton({required this.label, required this.icon, this.filled = false});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 45,
        child: FilledButton.icon(
          onPressed: () {},
          icon: Icon(icon, size: 18),
          label: Text(label),
          style: FilledButton.styleFrom(
            backgroundColor: filled ? AppColors.forest : Colors.transparent,
            foregroundColor: filled ? Colors.white : AppColors.forest,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          ),
        ),
      );
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [Text(value, style: const TextStyle(color: AppColors.forest, fontWeight: FontWeight.w800, fontSize: 20)), const SizedBox(height: 3), Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11))]));
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();
  @override
  Widget build(BuildContext context) => Container(width: 1, height: 30, color: AppColors.line);
}
