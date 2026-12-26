import '../models/models.dart';

/// Converts API models into small JSON snapshots so favourites, recent reads
/// and saved items keep working offline.
Map<String, dynamic> hadithSnapshot(Hadith hadith) => {
      'id': hadith.id,
      'collection': hadith.collection,
      'bookNumber': hadith.bookNumber,
      'hadithNumber': hadith.hadithNumber,
      'reference': hadith.reference,
      'chapterTitle': hadith.chapterTitle,
      'chapterNumber': hadith.chapterNumber,
      'arabic': hadith.arabic,
      'english': hadith.english,
      'grades': hadith.grades,
    };

Hadith hadithFromSnapshot(Map<String, dynamic> snapshot) => Hadith.fromJson(snapshot);

Map<String, dynamic> duaSnapshot(Dua dua) => {
      'id': dua.id,
      'category_id': dua.categoryId,
      'title': dua.title,
      'arabic_text': dua.arabicText,
      'transliteration': dua.transliteration,
      'translation': dua.translation,
      'audio_url': dua.audioUrl,
    };

Dua duaFromSnapshot(Map<String, dynamic> snapshot) => Dua.fromJson(snapshot);

Map<String, dynamic> dhikrSnapshot(Dhikr dhikr) => {
      'id': dhikr.id,
      'category_id': dhikr.categoryId,
      'title': dhikr.title,
      'arabic_text': dhikr.arabicText,
      'transliteration': dhikr.transliteration,
      'translation': dhikr.translation,
      'repeat_count': dhikr.repeatCount,
      'audio_url': dhikr.audioUrl,
    };

Dhikr dhikrFromSnapshot(Map<String, dynamic> snapshot) => Dhikr.fromJson(snapshot);

Map<String, dynamic> scholarshipSnapshot(Scholarship item) => {
      'id': item.id,
      'slug': item.slug,
      'title': item.title,
      'provider': item.provider,
      'host_country': item.hostCountry,
      'study_levels': item.studyLevels,
      'funding_summary': item.fundingSummary,
      'description': item.description,
      'eligibility_summary': item.eligibilitySummary,
      'deadline_text': item.deadlineText,
      'status': item.status,
      'days_left': item.daysLeft,
      'official_url': item.officialUrl,
      'source_name': item.sourceName,
      'source_url': item.sourceUrl,
      'verified_at': item.verifiedAt,
      'language': item.language,
      'is_featured': item.isFeatured,
      'deadline_date': item.deadlineDate,
    };

Scholarship scholarshipFromSnapshot(Map<String, dynamic> snapshot) =>
    Scholarship.fromJson(snapshot);
