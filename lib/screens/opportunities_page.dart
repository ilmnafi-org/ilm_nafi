import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/formatters.dart';
import '../core/local_data.dart';
import '../core/reminders.dart';
import '../core/share_utils.dart';
import '../core/snapshots.dart';
import '../models/models.dart';
import '../services/content_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';

class OpportunitiesPage extends StatefulWidget {
  const OpportunitiesPage({super.key});

  @override
  State<OpportunitiesPage> createState() => _OpportunitiesPageState();
}

class _OpportunitiesPageState extends State<OpportunitiesPage> {
  final _service = const ScholarshipService();
  final _search = TextEditingController();
  Future<Paged<Scholarship>>? _future;
  String? _level;
  String? _country;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<Paged<Scholarship>> _load() => _service.list(
        search: _query.isEmpty ? null : _query,
        level: _level,
        country: _country,
        limit: 50,
      );

  void _reload() => setState(() {
        _future = _load();
      });

  void _submitSearch(String value) {
    _query = value.trim();
    _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(children: [
                _BackButton(onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                const Expanded(
                  child: Text('Opportunities',
                      style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Verified scholarships from official provider pages.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4)),
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _submitSearch,
                  decoration: InputDecoration(
                    hintText: 'Search scholarships',
                    prefixIcon: const Icon(CupertinoIcons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Search',
                      onPressed: () => _submitSearch(_search.text),
                      icon: const Icon(CupertinoIcons.arrow_right_circle),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _FilterChip(
                      label: 'All levels',
                      selected: _level == null,
                      onTap: () {
                        _level = null;
                        _reload();
                      },
                    ),
                    for (final level in const ['bachelor', 'master', 'phd', 'postdoc'])
                      _FilterChip(
                        label: Formats.titleCase(level),
                        selected: _level == level,
                        onTap: () {
                          _level = _level == level ? null : level;
                          _reload();
                        },
                      ),
                    if (_country != null)
                      _FilterChip(
                        label: _country!,
                        selected: true,
                        onTap: () {
                          _country = null;
                          _reload();
                        },
                      ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: AsyncView<Paged<Scholarship>>(
                key: ValueKey('$_level|$_country|$_query'),
                load: () => _future ?? _load(),
                loadingLabel: 'Loading scholarships',
                isEmpty: (data) => data.items.isEmpty,
                emptyBuilder: (context) => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Text(
                      'No scholarship matches those filters. Try clearing the search or level.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.5),
                    ),
                  ),
                ),
                builder: (context, paged, refresh) => RefreshIndicator(
                  color: AppColors.forest,
                  onRefresh: () async {
                    _reload();
                    await refresh();
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                    children: [
                      Text('${paged.items.length} opportunities',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      const SizedBox(height: 10),
                      ...paged.items.map((item) => _ScholarshipTile(
                            scholarship: item,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ScholarshipDetailPage(scholarship: item),
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          selectedColor: AppColors.mist,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.line),
          labelStyle: TextStyle(
            color: selected ? AppColors.forest : AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class _ScholarshipTile extends StatelessWidget {
  const _ScholarshipTile({required this.scholarship, required this.onTap});

  final Scholarship scholarship;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final daysLeft = scholarship.daysLeft;
    return Container(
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
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.mist,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            scholarship.hostCountry.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.forest, fontSize: 9, fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (daysLeft != null)
                          Text(
                            daysLeft <= 7 ? '$daysLeft days left' : 'Closes ${scholarship.deadlineText}',
                            style: TextStyle(
                                color: daysLeft <= 7 ? AppColors.coral : AppColors.muted,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(CupertinoIcons.chevron_right, color: AppColors.muted, size: 16),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(scholarship.title,
                  style: const TextStyle(
                      color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15.5, height: 1.3)),
              const SizedBox(height: 5),
              Text(scholarship.provider,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 8),
              Text(scholarship.fundingSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.ink, fontSize: 12.5, height: 1.4)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: scholarship.studyLevels
                    .map((level) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(Formats.titleCase(level),
                              style: const TextStyle(
                                  color: AppColors.forest,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800)),
                        ))
                    .toList(),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class ScholarshipDetailPage extends StatefulWidget {
  const ScholarshipDetailPage({super.key, required this.scholarship});

  final Scholarship scholarship;

  @override
  State<ScholarshipDetailPage> createState() => _ScholarshipDetailPageState();
}

class _ScholarshipDetailPageState extends State<ScholarshipDetailPage> {
  Scholarship get scholarship => widget.scholarship;

  Future<void> _toggleSave() async {
    LocalData.instance.toggleScholarship(scholarshipSnapshot(scholarship));
    await RemindersService.instance.syncFromPrefs();
    if (mounted) setState(() {});
  }

  Future<void> _share() async {
    final buffer = StringBuffer()
      ..writeln(scholarship.title)
      ..writeln('${scholarship.provider} · ${scholarship.hostCountry}')
      ..writeln()
      ..writeln(scholarship.fundingSummary)
      ..writeln()
      ..writeln('Deadline: ${scholarship.deadlineText}')
      ..writeln()
      ..write('Source: ${scholarship.sourceName}\n${scholarship.officialUrl}');
    await shareText(buffer.toString(), subject: scholarship.title);
  }

  @override
  Widget build(BuildContext context) {
    final saved = LocalData.instance.isScholarshipSaved(scholarship.id);
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink),
        ),
        title: const Text('Scholarship',
            style: TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: saved ? 'Remove from saved' : 'Save scholarship',
            onPressed: _toggleSave,
            icon: Icon(
              saved ? CupertinoIcons.bookmark_solid : CupertinoIcons.bookmark,
              color: saved ? AppColors.gold : AppColors.ink,
            ),
          ),
          IconButton(
            tooltip: 'Share',
            onPressed: _share,
            icon: const Icon(CupertinoIcons.share, color: AppColors.ink),
          ),
        ],
      ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 34),
          children: [
            Text(scholarship.title,
                style: const TextStyle(
                    color: AppColors.ink, fontSize: 24, fontWeight: FontWeight.w800, height: 1.2)),
            const SizedBox(height: 8),
            Text('${scholarship.provider} · ${scholarship.hostCountry}',
                style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4)),
            const SizedBox(height: 18),
            _Section(title: 'Funding', body: scholarship.fundingSummary),
            _Section(title: 'About', body: scholarship.description),
            _Section(title: 'Eligibility', body: scholarship.eligibilitySummary),
            _Section(title: 'Deadline', body: scholarship.deadlineText),
            if (scholarship.studyLevels.isNotEmpty)
              _Section(
                title: 'Study levels',
                body: scholarship.studyLevels.map(Formats.titleCase).join(' · '),
              ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: scholarship.officialUrl.isEmpty
                  ? null
                  : () => launchUrl(Uri.parse(scholarship.officialUrl)),
              icon: const Icon(CupertinoIcons.arrow_up_right, size: 18),
              label: const Text('Open the official page'),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Source: ${scholarship.sourceName}',
                    style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.45)),
                const SizedBox(height: 4),
                Text('Verified ${scholarship.verifiedAt}',
                    style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                if (scholarship.officialUrl.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => launchUrl(Uri.parse(scholarship.officialUrl)),
                    child: Text(scholarship.officialUrl,
                        softWrap: true,
                        style: const TextStyle(
                            color: AppColors.forest,
                            fontSize: 11.5,
                            height: 1.4,
                            decoration: TextDecoration.underline)),
                  ),
                ],
                if (scholarship.sourceUrl.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => launchUrl(Uri.parse(scholarship.sourceUrl)),
                    child: Text(scholarship.sourceUrl,
                        softWrap: true,
                        style: const TextStyle(
                            color: AppColors.forest,
                            fontSize: 11.5,
                            height: 1.4,
                            decoration: TextDecoration.underline)),
                  ),
                ],
              ]),
            ),
          ],
        ),
      );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    if (body.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title.toUpperCase(),
            style: const TextStyle(
                color: AppColors.forest,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1)),
        const SizedBox(height: 7),
        Text(body, style: const TextStyle(color: AppColors.ink, fontSize: 13.5, height: 1.5)),
      ]),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.all(10),
            child: Icon(CupertinoIcons.chevron_left, color: AppColors.ink, size: 19),
          ),
        ),
      );
}
