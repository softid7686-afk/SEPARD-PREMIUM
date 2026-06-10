import 'dart:convert';
import 'package:http/http.dart' as http;

class XtreamClientService {
  static final RegExp adultCategoryRegex = RegExp(r'(xxx|\+18|18\+|adult|porno|erotic|onlyfans|uncensored)', caseSensitive: false);

  static bool isForbiddenCategory(String name) {
    if (adultCategoryRegex.hasMatch(name)) return true;
    final upper = name.toUpperCase().trim();
    return upper.contains('CANALES XXX+18') || 
           upper.contains('PELICULAS XXX +18') || 
           upper.contains('SERIES XXX +18');
  }

  static bool isForbiddenTitle(String name) {
    return name == 'I Fucked My Best Friends Dad 6' ||
           name == 'Girlfriends with Benefits 2';
  }

  static String buildStreamUrl({
    required String serverUrl,
    required String username,
    required String password,
    required String streamId,
    required String type,
    String? extension,
  }) {
    final server = serverUrl.endsWith('/') ? serverUrl.substring(0, serverUrl.length - 1) : serverUrl;
    if (type == 'live') {
      return '$server/$username/$password/$streamId'; // For Live: no type prefix, just id
    } else if (type == 'vod') {
      return '$server/movie/$username/$password/$streamId.${extension ?? 'mp4'}';
    } else if (type == 'series') {
      return '$server/series/$username/$password/$streamId.${extension ?? 'mp4'}';
    }
    return '$server/$username/$password/$streamId';
  }

  static Future<Map<String, List<dynamic>>> loginAndFetchAll(String serverUrl, String username, String password, {Function(double)? onProgress}) async {
    final baseUrl = Uri.parse('$serverUrl/player_api.php');
    final queryParams = 'username=${Uri.encodeComponent(username)}&password=${Uri.encodeComponent(password)}';

    // 1. Obtener categorías
    final futuresCats = <Future<http.Response>>[
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_live_categories')).timeout(const Duration(seconds: 30)),
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_vod_categories')).timeout(const Duration(seconds: 30)),
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_series_categories')).timeout(const Duration(seconds: 30))
    ];

    final responsesCats = await Future.wait(futuresCats);
    if (onProgress != null) onProgress(0.2);
    
    final Set<String> forbiddenCategoryIds = {};
    
    final Map<String, String> liveCatMap = {};
    final Map<String, String> vodCatMap = {};
    final Map<String, String> seriesCatMap = {};
    
    for (int i = 0; i < responsesCats.length; i++) {
      final res = responsesCats[i];
      if (res.statusCode == 200) {
        final List<dynamic> cats = _parseResponseSafely(res.bodyBytes);
        for (final cat in cats) {
          final catName = cat['category_name']?.toString() ?? '';
          final catId = cat['category_id']?.toString() ?? '';
          if (isForbiddenCategory(catName)) {
            forbiddenCategoryIds.add(catId);
          }
          if (i == 0) liveCatMap[catId] = catName;
          else if (i == 1) vodCatMap[catId] = catName;
          else if (i == 2) seriesCatMap[catId] = catName;
        }
      }
    }

    // 2. Obtener streams
    final futuresStreams = <Future<http.Response>>[
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_live_streams')).timeout(const Duration(seconds: 30)),
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_vod_streams')).timeout(const Duration(seconds: 30)),
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_series')).timeout(const Duration(seconds: 30))
    ];

    int completedStreams = 0;
    final responsesStreams = await Future.wait(futuresStreams.map((f) => f.then((res) {
      completedStreams++;
      if (onProgress != null) onProgress(0.2 + (completedStreams / 3) * 0.6);
      return res;
    })));

    List<dynamic> filterCleanContent(List<dynamic> source, Map<String, String> catMap) {
      return source.map((item) {
        if (item is Map<String, dynamic>) {
           var mutItem = Map<String, dynamic>.from(item);
           final catId = mutItem['category_id']?.toString() ?? '';
           if (catMap.containsKey(catId)) {
             mutItem['category_name'] = catMap[catId];
           }
           return mutItem;
        }
        return item;
      }).where((item) {
        final name = item['name']?.toString() ?? '';
        final catId = item['category_id']?.toString() ?? '';

        if (forbiddenCategoryIds.contains(catId)) return false;
        if (isForbiddenTitle(name)) return false;
        
        final lowerName = name.toLowerCase();
        if (lowerName.contains('página de inicio') ||
            lowerName.contains('pagina de inicio') ||
            lowerName.contains('inicio iptv')) {
           return false;
        }

        return true;
      }).toList();
    }

    final liveData = filterCleanContent(_parseResponseSafely(responsesStreams[0].bodyBytes), liveCatMap);
    final vodData = filterCleanContent(_parseResponseSafely(responsesStreams[1].bodyBytes), vodCatMap);
    final seriesData = filterCleanContent(_parseResponseSafely(responsesStreams[2].bodyBytes), seriesCatMap);

    return {
      'live': liveData,
      'vod': vodData,
      'series': seriesData,
    };
  }

  static Future<Map<String, List<dynamic>>> fetchAdultVaultContent(String serverUrl, String username, String password, {Function(double)? onProgress}) async {
    final baseUrl = Uri.parse('$serverUrl/player_api.php');
    final queryParams = 'username=${Uri.encodeComponent(username)}&password=${Uri.encodeComponent(password)}';

    // 1. Obtener categorías
    final futuresCats = <Future<http.Response>>[
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_live_categories')).timeout(const Duration(seconds: 30)),
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_vod_categories')).timeout(const Duration(seconds: 30)),
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_series_categories')).timeout(const Duration(seconds: 30))
    ];

    final responsesCats = await Future.wait(futuresCats);
    if (onProgress != null) onProgress(0.2);
    
    final Set<String> forbiddenCategoryIds = {};
    
    final Map<String, String> liveCatMap = {};
    final Map<String, String> vodCatMap = {};
    final Map<String, String> seriesCatMap = {};
    
    for (int i = 0; i < responsesCats.length; i++) {
        final res = responsesCats[i];
        if (res.statusCode == 200) {
            final List<dynamic> cats = _parseResponseSafely(res.bodyBytes);
            for (final cat in cats) {
              final catName = cat['category_name']?.toString() ?? '';
              final catId = cat['category_id']?.toString() ?? '';
              if (isForbiddenCategory(catName)) {
                forbiddenCategoryIds.add(catId);
              }
              if (i == 0) liveCatMap[catId] = catName;
              else if (i == 1) vodCatMap[catId] = catName;
              else if (i == 2) seriesCatMap[catId] = catName;
            }
        }
    }

    // 2. Obtener streams
    final futuresStreams = <Future<http.Response>>[
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_live_streams')).timeout(const Duration(seconds: 30)),
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_vod_streams')).timeout(const Duration(seconds: 30)),
      http.get(Uri.parse('$baseUrl?$queryParams&action=get_series')).timeout(const Duration(seconds: 30))
    ];

    int completedStreams = 0;
    final responsesStreams = await Future.wait(futuresStreams.map((f) => f.then((res) {
      completedStreams++;
      if (onProgress != null) onProgress(0.2 + (completedStreams / 3) * 0.6);
      return res;
    })));

    List<dynamic> filterAdultContent(List<dynamic> source, Map<String, String> catMap) {
      return source.map((item) {
        if (item is Map<String, dynamic>) {
           var mutItem = Map<String, dynamic>.from(item);
           final catId = mutItem['category_id']?.toString() ?? '';
           if (catMap.containsKey(catId)) {
             mutItem['category_name'] = catMap[catId];
           }
           return mutItem;
        }
        return item;
      }).where((item) {
        final name = item['name']?.toString() ?? '';
        final catId = item['category_id']?.toString() ?? '';

        if (forbiddenCategoryIds.contains(catId) || isForbiddenTitle(name)) {
          return true;
        }
        return false;
      }).toList();
    }

    final adultLive = filterAdultContent(_parseResponseSafely(responsesStreams[0].bodyBytes), liveCatMap);
    final adultVod = filterAdultContent(_parseResponseSafely(responsesStreams[1].bodyBytes), vodCatMap);
    final adultSeries = filterAdultContent(_parseResponseSafely(responsesStreams[2].bodyBytes), seriesCatMap);

    if (onProgress != null) onProgress(1.0);

    return {
      'live': adultLive,
      'vod': adultVod,
      'series': adultSeries,
    };
  }

  static Future<Map<String, dynamic>> fetchVodInfo(String serverUrl, String username, String password, int vodId) async {
    final baseUrl = Uri.parse('$serverUrl/player_api.php');
    final queryParams = 'username=${Uri.encodeComponent(username)}&password=${Uri.encodeComponent(password)}';
    
    final response = await http.get(Uri.parse('$baseUrl?$queryParams&action=get_vod_info&vod_id=$vodId')).timeout(const Duration(seconds: 30));
    
    if (response.statusCode == 200) {
      final decoded = utf8.decode(response.bodyBytes, allowMalformed: true);
      return json.decode(decoded);
    }
    throw Exception('Failed to fetch VOD Info');
  }

  static Future<Map<String, dynamic>> fetchSeriesInfo(String serverUrl, String username, String password, int seriesId) async {
    final baseUrl = Uri.parse('$serverUrl/player_api.php');
    final queryParams = 'username=${Uri.encodeComponent(username)}&password=${Uri.encodeComponent(password)}';
    
    final response = await http.get(Uri.parse('$baseUrl?$queryParams&action=get_series_info&series_id=$seriesId')).timeout(const Duration(seconds: 30));
    
    if (response.statusCode == 200) {
      final decoded = utf8.decode(response.bodyBytes, allowMalformed: true);
      return json.decode(decoded);
    }
    throw Exception('Failed to fetch Series Info');
  }

  static Future<List<dynamic>> fetchVodData(String serverUrl, String username, String password) async {
    final baseUrl = Uri.parse('$serverUrl/player_api.php');
    final queryParams = 'username=${Uri.encodeComponent(username)}&password=${Uri.encodeComponent(password)}';
    
    final catRes = await http.get(Uri.parse('$baseUrl?$queryParams&action=get_vod_categories')).timeout(const Duration(seconds: 30));
    final streamRes = await http.get(Uri.parse('$baseUrl?$queryParams&action=get_vod_streams')).timeout(const Duration(seconds: 30));
    
    final Map<String, String> catMap = {};
    if (catRes.statusCode == 200) {
      for (final cat in _parseResponseSafely(catRes.bodyBytes)) {
        catMap[cat['category_id']?.toString() ?? ''] = cat['category_name']?.toString() ?? '';
      }
    }
    
    List<dynamic> filterCleanContent(List<dynamic> source) {
      return source.map((item) {
        if (item is Map<String, dynamic>) {
           var mutItem = Map<String, dynamic>.from(item);
           final catId = mutItem['category_id']?.toString() ?? '';
           if (catMap.containsKey(catId)) {
             mutItem['category_name'] = catMap[catId];
           }
           return mutItem;
        }
        return item;
      }).where((item) {
        final name = item['name']?.toString() ?? '';
        if (isForbiddenCategory(catMap[item['category_id']?.toString() ?? ''] ?? '')) return false;
        if (isForbiddenTitle(name)) return false;
        return true;
      }).toList();
    }
    
    return filterCleanContent(_parseResponseSafely(streamRes.bodyBytes));
  }

  static Future<List<dynamic>> fetchSeriesData(String serverUrl, String username, String password) async {
    final baseUrl = Uri.parse('$serverUrl/player_api.php');
    final queryParams = 'username=${Uri.encodeComponent(username)}&password=${Uri.encodeComponent(password)}';
    
    final catRes = await http.get(Uri.parse('$baseUrl?$queryParams&action=get_series_categories')).timeout(const Duration(seconds: 30));
    final streamRes = await http.get(Uri.parse('$baseUrl?$queryParams&action=get_series')).timeout(const Duration(seconds: 30));
    
    final Map<String, String> catMap = {};
    if (catRes.statusCode == 200) {
      for (final cat in _parseResponseSafely(catRes.bodyBytes)) {
        catMap[cat['category_id']?.toString() ?? ''] = cat['category_name']?.toString() ?? '';
      }
    }
    
    List<dynamic> filterCleanContent(List<dynamic> source) {
      return source.map((item) {
        if (item is Map<String, dynamic>) {
           var mutItem = Map<String, dynamic>.from(item);
           final catId = mutItem['category_id']?.toString() ?? '';
           if (catMap.containsKey(catId)) {
             mutItem['category_name'] = catMap[catId];
           }
           return mutItem;
        }
        return item;
      }).where((item) {
        final name = item['name']?.toString() ?? '';
        if (isForbiddenCategory(catMap[item['category_id']?.toString() ?? ''] ?? '')) return false;
        if (isForbiddenTitle(name)) return false;
        return true;
      }).toList();
    }
    
    return filterCleanContent(_parseResponseSafely(streamRes.bodyBytes));
  }

  static Future<List<dynamic>> fetchLiveTvData(String serverUrl, String username, String password) async {
    final baseUrl = Uri.parse('$serverUrl/player_api.php');
    final queryParams = 'username=${Uri.encodeComponent(username)}&password=${Uri.encodeComponent(password)}';
    
    final catRes = await http.get(Uri.parse('$baseUrl?$queryParams&action=get_live_categories')).timeout(const Duration(seconds: 30));
    final streamRes = await http.get(Uri.parse('$baseUrl?$queryParams&action=get_live_streams')).timeout(const Duration(seconds: 30));
    
    final Map<String, String> catMap = {};
    if (catRes.statusCode == 200) {
      for (final cat in _parseResponseSafely(catRes.bodyBytes)) {
        catMap[cat['category_id']?.toString() ?? ''] = cat['category_name']?.toString() ?? '';
      }
    }
    
    List<dynamic> filterCleanContent(List<dynamic> source) {
      return source.map((item) {
        if (item is Map<String, dynamic>) {
           var mutItem = Map<String, dynamic>.from(item);
           final catId = mutItem['category_id']?.toString() ?? '';
           if (catMap.containsKey(catId)) {
             mutItem['category_name'] = catMap[catId];
           }
           return mutItem;
        }
        return item;
      }).where((item) {
        final name = item['name']?.toString() ?? '';
        if (isForbiddenCategory(catMap[item['category_id']?.toString() ?? ''] ?? '')) return false;
        if (isForbiddenTitle(name)) return false;
        return true;
      }).toList();
    }
    
    return filterCleanContent(_parseResponseSafely(streamRes.bodyBytes));
  }

  static Future<Map<String, dynamic>?> fetchUserInfo(String serverUrl, String username, String password) async {
    try {
      final baseUrl = Uri.parse('$serverUrl/player_api.php');
      final queryParams = 'username=${Uri.encodeComponent(username)}&password=${Uri.encodeComponent(password)}';
      final res = await http.get(Uri.parse('$baseUrl?$queryParams')).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final bodyString = utf8.decode(res.bodyBytes, allowMalformed: true);
        final decoded = json.decode(bodyString);
        if (decoded is Map<String, dynamic> && decoded.containsKey('user_info')) {
          return decoded['user_info'];
        }
      }
    } catch (_) {}
    return null;
  }

  static List<dynamic> _parseResponseSafely(List<int> bodyBytes) {
    try {
      final bodyString = utf8.decode(bodyBytes, allowMalformed: true);
      final decoded = json.decode(bodyString);
      if (decoded is List) return decoded;
      return [];
    } catch (_) {
      return [];
    }
  }
}
