import 'dart:convert';
import 'package:http/http.dart' as http;

class TvMazeService {
  static final Map<String, String?> _actorImageCache = {};

  static Future<String?> getActorImage(String actorName) async {
    final query = actorName.trim();
    if (query.isEmpty) return null;

    if (_actorImageCache.containsKey(query)) {
      return _actorImageCache[query];
    }

    try {
      final url = Uri.parse('https://api.tvmaze.com/search/people?q=${Uri.encodeComponent(query)}');
      final response = await http.get(url).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (data.isNotEmpty) {
          final person = data[0]['person'];
          if (person != null && person['image'] != null) {
            final imageUrl = person['image']['medium'];
            if (imageUrl != null) {
              _actorImageCache[query] = imageUrl;
              return imageUrl;
            }
          }
        }
      }
    } catch (e) {
      // Retornar nulo en caso de error
    }

    _actorImageCache[query] = null;
    return null;
  }
}
