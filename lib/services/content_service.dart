import '../core/api_client.dart';
import '../models/models.dart';

class ScholarshipService {
  const ScholarshipService();

  ApiClient get _api => ApiClient.instance;

  Future<Paged<Scholarship>> list({
    String? search,
    String? country,
    String? level,
    String? status,
    bool? featured,
    int page = 1,
    int limit = 20,
  }) async {
    final data = await _api.get('/scholarships', query: {
      'search': search,
      'country': country,
      'level': level,
      'status': status,
      'featured': featured == null ? null : (featured ? 'true' : 'false'),
      'page': page,
      'limit': limit,
    }, auth: false);
    final map = asMap(data);
    return Paged<Scholarship>(
      items: asList(map['items']).map(Scholarship.fromJson).toList(),
      total: asInt(map['total'] ?? map['count'] ?? asList(map['items']).length),
      page: asInt(map['page'], page),
      limit: asInt(map['limit'], limit),
    );
  }

  Future<ScholarshipMeta> meta() async {
    final data = await _api.get('/scholarships/meta', auth: false);
    return ScholarshipMeta.fromJson(data);
  }

  Future<Scholarship> detail(String slug) async {
    final data = await _api.get('/scholarships/$slug', auth: false);
    return Scholarship.fromJson(data);
  }
}

class NotificationService {
  const NotificationService();

  ApiClient get _api => ApiClient.instance;

  Future<NotificationFeed> inbox({int limit = 50}) async {
    final data = await _api.get('/notifications', query: {'limit': limit});
    return NotificationFeed.fromJson(data);
  }

  Future<void> markRead(int id) async {
    await _api.post('/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _api.post('/notifications/read-all');
  }
}

class ModerationService {
  const ModerationService();

  /// Preflight a piece of user-generated text. The backend remains
  /// authoritative; this lets the UI block obvious violations early.
  Future<ModerationResult> check(String text, {String surface = 'profile'}) async {
    final data = await ApiClient.instance.post('/moderation/check', body: {
      'text': text,
      'surface': surface,
    });
    return ModerationResult.fromJson(data);
  }
}
