import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/adhkar_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';
import '../widgets/content_widgets.dart';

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
                  const Text('Du\'a',
                      style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5)),
                ]),
                const SizedBox(height: 10),
                const Text('Sourced supplications for the moments that matter.',
                    style: TextStyle(color: AppColors.muted, fontSize: 14, height: 1.4)),
                const SizedBox(height: 22),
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
                                child: Icon(iconFor(category.icon), color: AppColors.forest, size: 20),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(category.name,
                                      style: const TextStyle(
                                          color: AppColors.ink,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15)),
                                  if (category.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(category.description,
                                        style: const TextStyle(
                                            color: AppColors.muted, fontSize: 12, height: 1.35)),
                                  ],
                                ]),
                              ),
                              const SizedBox(width: 8),
                              Text(category.arabicName,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                      color: AppColors.forest, fontSize: 15, fontWeight: FontWeight.w700)),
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

class DuaCategoryPage extends StatelessWidget {
  const DuaCategoryPage({super.key, required this.category});

  final DuaCategory category;

  @override
  Widget build(BuildContext context) => ContentScaffold(
        child: AsyncView<List<Dua>>(
          load: () => const DuaService().duasForCategory(category.id),
          loadingLabel: 'Loading du\'a',
          isEmpty: (data) => data.isEmpty,
          builder: (context, duas, refresh) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
            children: [
              Row(children: [
                CircleIconButton(icon: CupertinoIcons.chevron_left, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(category.name,
                      style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.4)),
                ),
              ]),
              if (category.arabicName.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(category.arabicName,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(color: AppColors.forest, fontSize: 13)),
              ],
              const SizedBox(height: 18),
              ...duas.map((dua) => Container(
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
                      if (dua.transliteration != null && dua.transliteration!.trim().isNotEmpty) ...[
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
                          style: const TextStyle(color: AppColors.ink, fontSize: 13.5, height: 1.5)),
                    ]),
                  )),
            ],
          ),
        ),
      );
}
