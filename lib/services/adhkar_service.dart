import '../core/api_client.dart';
import '../models/models.dart';

class AdhkarService {
  const AdhkarService();

  ApiClient get _api => ApiClient.instance;

  Future<List<AdhkarCategory>> categories() async {
    final data = await _api.get('/adhkar/categories', auth: false);
    return asList(data).map(AdhkarCategory.fromJson).toList();
  }

  /// Themed groups (e.g. "Prayer", "Travel") that organise every category.
  Future<List<AdhkarGroup>> groups() async {
    final data = await _api.get('/adhkar/groups', auth: false);
    return asList(data).map(AdhkarGroup.fromJson).toList();
  }

  /// A single group, including its categories.
  Future<AdhkarGroup> group(String slugOrId) async {
    final data = await _api.get('/adhkar/groups/$slugOrId', auth: false);
    return AdhkarGroup.fromJson(data);
  }

  Future<List<Dhikr>> adhkarForCategory(int categoryId) async {
    final data = await _api.get('/adhkar/categories/$categoryId/adhkar', auth: false);
    return asList(data).map(Dhikr.fromJson).toList();
  }

  /// Records one recitation. Returns the updated completion counters.
  Future<Map<String, dynamic>> complete(int dhikrId, {int increment = 1}) async {
    final data = await _api.post('/adhkar/$dhikrId/complete', body: {
      'increment': increment,
    });
    return asMap(data);
  }

  Future<AdhkarToday> today() async {
    final data = await _api.get('/adhkar/progress/today');
    return AdhkarToday.fromJson(data);
  }

  Future<List<Map<String, dynamic>>> history({int days = 7}) async {
    final data = await _api.get('/adhkar/progress/history', query: {'days': days});
    return asList(data).map(asMap).toList();
  }

  /// Category-slug helper: the API maps slugs such as `morning` to a category.
  Future<List<Dhikr>> adhkarBySlug(String slug) async {
    final data = await _api.get('/adhkar/$slug', auth: false);
    return asList(data).map(Dhikr.fromJson).toList();
  }
}

class DuaService {
  const DuaService();

  ApiClient get _api => ApiClient.instance;

  Future<List<DuaCategory>> categories() async {
    final data = await _api.get('/dua/categories', auth: false);
    return asList(data).map(DuaCategory.fromJson).toList();
  }

  Future<List<Dua>> duasForCategory(int categoryId) async {
    final data = await _api.get('/dua/categories/$categoryId/duas', auth: false);
    return asList(data).map(Dua.fromJson).toList();
  }

  Future<List<Dua>> duasBySlug(String slug) async {
    final data = await _api.get('/dua/slug/$slug', auth: false);
    return asList(data).map(Dua.fromJson).toList();
  }
}
