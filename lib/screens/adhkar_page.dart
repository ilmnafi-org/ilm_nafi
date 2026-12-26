import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/adhkar_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';
import '../widgets/topic_art.dart';
import 'adhkar_category_page.dart';
import 'library_page.dart';
import 'reminders_page.dart';

/// Adhkar hub: today's progress plus the API's themed groups. Each group opens
/// the list of categories inside it, and each category the remembrance itself.
class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

/// Groups come from `GET /adhkar/groups`; if that route is unavailable the page
/// still works by listing the flat categories instead.
class _AdhkarHome {
  const _AdhkarHome({required this.groups, required this.categories});

  final List<AdhkarGroup> groups;
  final List<AdhkarCategory> categories;

  bool get isGrouped => groups.isNotEmpty;
}

class _AdhkarPageState extends State<AdhkarPage> {
  final _adhkar = const AdhkarService();
  late final Future<_AdhkarHome> _future = _load();
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_AdhkarHome> _load() async {
    try {
      final groups = await _adhkar.groups();
      if (groups.isNotEmpty) {
        return _AdhkarHome(groups: groups, categories: const []);
      }
    } catch (_) {
      // Fall through to the flat category list.
    }
    return _AdhkarHome(groups: const [], categories: await _adhkar.categories());
  }

  void _openGroup(AdhkarGroup group) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AdhkarGroupPage(group: group)),
    );
  }

  void _openCategory(AdhkarCategory category) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AdhkarCategoryPage(category: category)),
    );
  }

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<_AdhkarHome>(
          key: ValueKey(_future),
          load: () => _future,
          loadingLabel: 'Loading adhkar',
          isEmpty: (data) => !data.isGrouped && data.categories.isEmpty,
          builder: (context, data, refresh) {
            final query = _query.trim().toLowerCase();
            final groups = query.isEmpty
                ? data.groups
                : data.groups
                    .where((group) =>
                        group.name.toLowerCase().contains(query) ||
                        group.arabicName.contains(query))
                    .toList();
            final categories = query.isEmpty
                ? data.categories
                : data.categories
                    .where((category) =>
                        category.name.toLowerCase().contains(query) ||
                        category.arabicName.contains(query))
                    .toList();
            return RefreshIndicator(
            color: AppColors.forest,
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Row(children: [
                  CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Text('Adhkar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5)),
                  ),
                  IconButton(
                    tooltip: 'Saved adhkar',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LibraryPage()),
                    ),
                    icon: const Icon(CupertinoIcons.heart, color: AppColors.forest),
                  ),
                  IconButton(
                    tooltip: 'Reminders',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RemindersPage()),
                    ),
                    icon: const Icon(CupertinoIcons.bell, color: AppColors.forest),
                  ),
                ]),
                const SizedBox(height: 10),
                const Text('Daily remembrance, counted as you go.',
                    style: TextStyle(color: AppColors.muted, fontSize: 14, height: 1.4)),
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search adhkar topics',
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
                const SizedBox(height: 16),
                const AdhkarTodayCard(),
                const SizedBox(height: 24),
                const ContentSectionHeader(title: 'Topics'),
                const SizedBox(height: 4),
                Text(
                  data.isGrouped
                      ? 'Choose a theme and open the remembrance inside.'
                      : 'Tap a topic to read and count its remembrance.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 14),
                if ((data.isGrouped ? groups : categories).isEmpty && query.isNotEmpty)
                  const EmptyHint(
                      message: 'No adhkar topic matches that search.',
                      icon: CupertinoIcons.search)
                else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 560 ? 3 : 2;
                    const spacing = 12.0;
                    final cardWidth = (constraints.maxWidth - spacing * (columns - 1)) / columns;
                    final artworkHeight = (cardWidth * .62).clamp(78.0, 128.0);
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: data.isGrouped ? groups.length : categories.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: spacing,
                        mainAxisSpacing: spacing,
                        mainAxisExtent: artworkHeight + 86,
                      ),
                      itemBuilder: (context, index) {
                        if (data.isGrouped) {
                          final group = groups[index];
                          return _AdhkarTopicCard(
                            title: group.name,
                            arabic: group.arabicName,
                            visual: topicVisualFor(name: group.name, icon: group.icon, index: index),
                            index: index,
                            badge: group.adhkarCount > 0 ? '${group.adhkarCount} adhkar' : null,
                            onTap: () => _openGroup(group),
                          );
                        }
                        final category = categories[index];
                        return _AdhkarTopicCard(
                          title: Formats.titleCase(category.name),
                          arabic: category.arabicName,
                          visual: topicVisualFor(name: category.name, icon: category.icon, index: index),
                          index: index,
                          onTap: () => _openCategory(category),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          );
          },
        ),
      );
}

/// One illustrated topic card used for both groups and (fallback) categories.
class _AdhkarTopicCard extends StatelessWidget {
  const _AdhkarTopicCard({
    required this.title,
    required this.arabic,
    required this.visual,
    required this.index,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String arabic;
  final TopicVisual visual;
  final int index;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line),
          ),
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: TopicArtwork(
                    visual: visual,
                    label: title,
                    number: index + 1,
                    badge: badge,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Formats.titleCase(title),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              arabic,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                fontFamily: 'Amiri',
                                color: AppColors.muted,
                                fontSize: 13.5,
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(CupertinoIcons.chevron_right, color: visual.color, size: 13),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// A group's hero panel and the categories inside it.
class AdhkarGroupPage extends StatefulWidget {
  const AdhkarGroupPage({super.key, required this.group});

  final AdhkarGroup group;

  @override
  State<AdhkarGroupPage> createState() => _AdhkarGroupPageState();
}

class _AdhkarGroupPageState extends State<AdhkarGroupPage> {
  final _adhkar = const AdhkarService();
  late final Future<AdhkarGroup> _future = _load();

  Future<AdhkarGroup> _load() async {
    if (widget.group.categories.isNotEmpty) return widget.group;
    return _adhkar.group(widget.group.slug.isEmpty ? '${widget.group.id}' : widget.group.slug);
  }

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<AdhkarGroup>(
          key: ValueKey(_future),
          load: () => _future,
          loadingLabel: 'Loading ${widget.group.name}',
          builder: (context, group, refresh) => RefreshIndicator(
            color: AppColors.forest,
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Row(children: [
                  CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Text(group.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5)),
                  ),
                ]),
                const SizedBox(height: 16),
                _GroupHero(group: group),
                const SizedBox(height: 22),
                ContentSectionHeader(
                  title: group.categories.length == 1 ? 'The remembrance' : 'Choose a topic',
                ),
                const SizedBox(height: 10),
                if (group.categories.isEmpty)
                  const EmptyHint(
                    message: 'This group has no published remembrance yet.',
                    icon: CupertinoIcons.check_mark_circled,
                  )
                else
                  ...group.categories.map(
                    (category) => _CategoryRow(
                      category: category,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => AdhkarCategoryPage(category: category)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _GroupHero extends StatelessWidget {
  const _GroupHero({required this.group});

  final AdhkarGroup group;

  @override
  Widget build(BuildContext context) {
    final visual = topicVisualFor(name: group.name, icon: group.icon);
    final deep = Color.lerp(visual.color, const Color(0xFF0A2622), .60)!;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [visual.color, deep],
        ),
        boxShadow: [
          BoxShadow(
            color: deep.withValues(alpha: .25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            const Positioned.fill(child: IgnorePointer(child: _HeroPattern())),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: .25)),
                      ),
                      child: Icon(visual.icon, color: Colors.white, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        group.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ]),
                  if (group.arabicName.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        group.arabicName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Amiri',
                          color: Colors.white,
                          fontSize: 24,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  if (group.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      group.description,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .78),
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HeroPill(icon: CupertinoIcons.square_list, label: '${group.categoryCount} topics'),
                      _HeroPill(icon: CupertinoIcons.text_quote, label: '${group.adhkarCount} adhkar'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroPattern extends StatelessWidget {
  const _HeroPattern();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: TopicArtPainter(motif: TopicMotif.lattice));
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: .22)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white.withValues(alpha: .85), size: 12),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
        ]),
      );
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.onTap});

  final AdhkarCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = topicVisualFor(name: category.name, icon: category.icon);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: visual.color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(visual.icon, color: visual.color, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    Formats.titleCase(category.name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.ink, fontSize: 14, fontWeight: FontWeight.w700, height: 1.25),
                  ),
                  if (category.arabicName.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      category.arabicName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontFamily: 'Amiri',
                        color: AppColors.muted,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ]),
              ),
              const SizedBox(width: 8),
              const Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 16),
            ]),
          ),
        ),
      ),
    );
  }
}

class AdhkarTodayCard extends StatelessWidget {
  const AdhkarTodayCard({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<AdhkarToday>(
        future: const AdhkarService().today(),
        builder: (context, snapshot) {
          final today = snapshot.data;
          if (snapshot.connectionState == ConnectionState.waiting && today == null) {
            return const SizedBox(
              height: 96,
              child: Center(child: CircularProgressIndicator(color: AppColors.forest)),
            );
          }
          if (today == null) {
            return const EmptyHint(
              message: 'Sign in to track your daily adhkar completion.',
              icon: CupertinoIcons.check_mark_circled,
            );
          }
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Text("TODAY'S ADHKAR",
                    style: TextStyle(
                        color: AppColors.forest,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1)),
                const Spacer(),
                Text('${today.overallPercent}%',
                    style: const TextStyle(
                        color: AppColors.forest, fontSize: 13, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (today.overallPercent / 100).clamp(0, 1).toDouble(),
                  minHeight: 7,
                  color: AppColors.forest,
                  backgroundColor: AppColors.mist,
                ),
              ),
              const SizedBox(height: 14),
              Row(children: [
                _Chase(label: 'Morning', done: today.morningCompleted),
                _Chase(label: 'Evening', done: today.eveningCompleted),
                _Chase(label: 'Post-salah', done: today.postSalahCompleted),
              ]),
            ]),
          );
        },
      );
}

class _Chase extends StatelessWidget {
  const _Chase({required this.label, required this.done});
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Row(children: [
          Icon(done ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.circle,
              color: done ? AppColors.forest : AppColors.line, size: 16),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label,
                style: TextStyle(
                    color: done ? AppColors.ink : AppColors.muted,
                    fontSize: 11.5,
                    fontWeight: done ? FontWeight.w700 : FontWeight.w500)),
          ),
        ]),
      );
}
