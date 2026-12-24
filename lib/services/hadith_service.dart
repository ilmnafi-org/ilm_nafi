import '../core/api_client.dart';
import '../models/models.dart';

/// Hadith from the local Sunnah.com cache served by the API.
class HadithService {
  const HadithService();

  ApiClient get _api => ApiClient.instance;

  Future<List<HadithCollection>> collections() async {
    final data = await _api.get('/hadith/collections', auth: false);
    return asList(data).map(HadithCollection.fromJson).toList();
  }

  Future<Paged<HadithBook>> books(
    String collection, {
    int page = 1,
    int limit = 50,
  }) async {
    final data = await _api.get(
      '/hadith/collections/$collection/books',
      query: {'page': page, 'limit': limit},
      auth: false,
    );
    return Paged<HadithBook>.fromJson(data, HadithBook.fromJson);
  }

  Future<Paged<Hadith>> hadiths(
    String collection,
    String bookNumber, {
    int page = 1,
    int limit = 20,
  }) async {
    final data = await _api.get(
      '/hadith/collections/$collection/books/$bookNumber/hadiths',
      query: {'page': page, 'limit': limit},
      auth: false,
    );
    return Paged<Hadith>.fromJson(data, Hadith.fromJson);
  }

  Future<Hadith> hadith(String collection, String hadithNumber) async {
    final data = await _api.get(
      '/hadith/$collection/$hadithNumber',
      auth: false,
    );
    final map = asMap(data);
    return Hadith.fromJson(map['hadith'] ?? data);
  }

  Future<List<Hadith>> search(String query, {String? collection, int limit = 20}) async {
    final data = await _api.get('/hadith/search', query: {
      'q': query,
      if (collection != null && collection.isNotEmpty) 'collection': collection,
      'limit': limit,
    }, auth: false);
    return asList(asMap(data)['data']).map(Hadith.fromJson).toList();
  }
}
