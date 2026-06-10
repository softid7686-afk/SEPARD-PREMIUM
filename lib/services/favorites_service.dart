import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static const String _favoritesKey = 'separd_favorites';

  static Future<List<Map<String, dynamic>>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final String? favoritesJson = prefs.getString(_favoritesKey);
    if (favoritesJson == null) return [];
    
    try {
      final List<dynamic> decoded = json.decode(favoritesJson);
      return decoded.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  static Future<void> toggleFavorite(Map<String, dynamic> item) async {
    final favorites = await getFavorites();
    final itemsId = item['stream_id'] ?? item['series_id'];
    
    final index = favorites.indexWhere((fav) => (fav['stream_id'] ?? fav['series_id']) == itemsId);
    
    if (index >= 0) {
      favorites.removeAt(index);
    } else {
      favorites.add(item);
    }
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_favoritesKey, json.encode(favorites));
  }

  static Future<bool> isFavorite(dynamic id) async {
    if (id == null) return false;
    final favorites = await getFavorites();
    return favorites.any((fav) => (fav['stream_id']?.toString() ?? fav['series_id']?.toString()) == id.toString());
  }
}
