import 'dart:math';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class AICurationService {
  static const _apiKey = '';
  
  static List<Map<String, dynamic>>? _cachedHeroAll;
  static List<Map<String, dynamic>>? _cachedHeroVod;
  static List<Map<String, dynamic>>? _cachedHeroSeries;
  static List<Map<String, dynamic>>? _cachedCategories;

  static void clearCache() {
    _cachedHeroAll = null;
    _cachedHeroVod = null;
    _cachedHeroSeries = null;
    _cachedCategories = null;
    debugPrint('AICurationService: Cache limpiado de forzada por Pull-To-Refresh');
  }

  static Future<List<Map<String, dynamic>>> getHeroCarouselItems(List<dynamic> vodData, List<dynamic> seriesData, {String type = 'all'}) async {
    if (type == 'all' && _cachedHeroAll != null) return _cachedHeroAll!;
    if (type == 'vod' && _cachedHeroVod != null) return _cachedHeroVod!;
    if (type == 'series' && _cachedHeroSeries != null) return _cachedHeroSeries!;

    List<Map<String, dynamic>> curatedTargets = [
      {'title': 'Inception', 'director': 'Christopher Nolan', 'cast': ['Leonardo DiCaprio']},
      {'title': 'The Dark Knight', 'director': 'Christopher Nolan', 'cast': ['Christian Bale']},
      {'title': 'Interstellar', 'director': 'Christopher Nolan', 'cast': ['Matthew McConaughey']},
      {'title': 'Stranger Things', 'director': 'Duffer', 'cast': ['Millie Bobby Brown']},
      {'title': 'Breaking Bad', 'director': 'Vince Gilligan', 'cast': ['Bryan Cranston']},
      {'title': 'Succession', 'director': 'Jesse Armstrong', 'cast': ['Brian Cox']},
      {'title': 'Avatar', 'director': 'James Cameron', 'cast': ['Sam Worthington']},
      {'title': 'Dune', 'director': 'Denis Villeneuve', 'cast': ['Timothée Chalamet']},
      {'title': 'Oppenheimer', 'director': 'Christopher Nolan', 'cast': ['Cillian Murphy']},
      {'title': 'Spider-Man', 'director': 'Sam Raimi', 'cast': ['Tobey Maguire', 'Tom Holland']},
      {'title': 'Deadpool', 'director': 'Tim Miller', 'cast': ['Ryan Reynolds']},
      {'title': 'Wolverine', 'director': 'James Mangold', 'cast': ['Hugh Jackman']},
      {'title': 'Avengers', 'director': 'Joss Whedon', 'cast': ['Robert Downey']},
      {'title': 'Gladiator', 'director': 'Ridley Scott', 'cast': ['Russell Crowe']},
      {'title': 'The Last of Us', 'director': 'Craig Mazin', 'cast': ['Pedro Pascal']},
      {'title': 'House of the Dragon', 'director': 'Ryan Condal', 'cast': ['Paddy Considine']},
      {'title': 'Game of Thrones', 'director': 'David Benioff', 'cast': ['Emilia Clarke']},
      {'title': 'The Boys', 'director': 'Eric Kripke', 'cast': ['Karl Urban']},
    ];

    try {
      final model = GenerativeModel(
        model: 'gemini-1.5-pro',
        apiKey: _apiKey,
      );

      final prompt = '''
      Eres el Curador IA (v2.5) de una plataforma premium de streaming en español.
      Devuelve un array JSON con 35 películas o series aclamadas por la crítica para la cabecera principal.
      IMPORTANTE: Para asegurar exactitud en la base de datos y evitar clones, además del título, incluye el director y al menos 2 actores.
      Ejemplo de salida exacta: 
      [
        {"title": "Breaking Bad", "director": "Vince Gilligan", "cast": ["Bryan Cranston", "Aaron Paul"]},
        {"title": "Interstellar", "director": "Christopher Nolan", "cast": ["Matthew McConaughey", "Anne Hathaway"]}
      ]
      Devuelve SOLO el array JSON crudo, sin bloques de código markdown ni texto adicional.
      ''';

      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text?.replaceAll('```json', '').replaceAll('```', '').trim();
      
      if (responseText != null && responseText.isNotEmpty) {
        final decoded = json.decode(responseText);
        if (decoded is List) {
          curatedTargets = List<Map<String,dynamic>>.from(decoded);
          debugPrint('Gemini IA Carousel generó: \${curatedTargets.length} items');
        }
      }
    } catch (e) {
      debugPrint('Gemini API Carousel Error (Usando Fallback): \$e');
    }

    List<Map<String, dynamic>> results = [];
    final random = Random();
    
    // Filter out unsafe/live content upfront
    List<dynamic> combined = [];
    if (type == 'all' || type == 'vod') {
      final safeVod = await _getFilteredDataList(vodData);
      combined.addAll(safeVod);
    }
    if (type == 'all' || type == 'series') {
      final safeSeries = await _getFilteredDataList(seriesData);
      combined.addAll(safeSeries);
    }
    
    combined.shuffle(random);
    
    Set<String> usedExactNames = {};

    for (var item in combined) {
      if (results.length >= 6) break; // Limit to 6 items in carousel
      
      final name = item['name']?.toString() ?? '';
      final nameLower = name.toLowerCase();
      final icon = item['stream_icon'] ?? item['cover'];
      
      // Filter out empty icons or generic ones
      if (icon == null || icon.toString().isEmpty) continue;

      bool matchesCurated = curatedTargets.any((target) => _isTargetMatch(item, target));

      if (matchesCurated) {
        // Prevent duplicates
        if (!usedExactNames.contains(nameLower)) {
          results.add(item);
          usedExactNames.add(nameLower);
        }
      }
    }
    
    // Fallback fill
    if (results.length < 4) {
      for (var item in combined) {
        if (results.length >= 6) break;
        final name = item['name']?.toString() ?? '';
        final nameLower = name.toLowerCase();
        final icon = item['stream_icon'] ?? item['cover'];
        if (icon != null && icon.toString().isNotEmpty) {
           if (!usedExactNames.contains(nameLower)) {
             results.add(item);
             usedExactNames.add(nameLower);
           }
        }
      }
    }

    if (type == 'all') _cachedHeroAll = results;
    else if (type == 'vod') _cachedHeroVod = results;
    else if (type == 'series') _cachedHeroSeries = results;

    return results;
  }

  static Future<List<Map<String, dynamic>>> getPersonalizedCategories(List<dynamic> vodData, List<dynamic> seriesData) async {
    if (_cachedCategories != null) {
       debugPrint('AICurationService: Retornando Categorías desde caché.');
       return _cachedCategories!;
    }

    final random = Random();
    List<Map<String, dynamic>> categories = [];

    // Filter out unsafe/live content upfront
    List<dynamic> safeVod = await _getFilteredDataList(vodData);
    List<dynamic> safeSeries = await _getFilteredDataList(seriesData);
    Set<String> globalUsedNames = {};

    // 🏆 1. LO MEJOR DEL AÑO Y ESTRENOS RECIENTES (2024 / 2025)
    final estrenosTargets = ['Dune Part Two', 'Duna', 'Deadpool', 'Wolverine', 'Inside Out 2', 'Intensa Mente 2', 'Furiosa', 'Oppenheimer', 'Poor Things', 'Pobres Criaturas', 'Gladiator II', 'Gladiador 2', 'Kingdom of the Planet of the Apes', 'Planeta de los Simios', 'Civil War', 'Guerra Civil', 'Fall Guy', 'Profesión Peligro', 'Godzilla x Kong'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Lo Mejor del Año y Estrenos','isSpecial': false,'items': _matchItems([...safeVod, ...safeSeries], estrenosTargets, 25, random, globalUsedNames)});

    // 😂 2. MEJORES PELÍCULAS DE COMEDIA (Reír a carcajadas)
    final comediaMovies = ['Superbad', 'The Hangover', 'Resacón', '¿Qué pasó ayer?', 'Step Brothers', 'Hermanastros', 'Grown Ups', 'Son como niños', 'Dumb and Dumber', 'Tontos y más tontos', 'White Chicks', 'Y dónde están las rubias', 'Tropic Thunder', 'Project X', '21 Jump Street', 'Comando Especial', 'American Pie', 'Mean Girls', 'Chicas Pesadas'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Comedias para Llorar de Risa','isSpecial': false,'items': _matchItems(safeVod, comediaMovies, 25, random, globalUsedNames)});

    // 📺 3. MEJORES SERIES DE COMEDIA
    final comediaSeries = ['The Office', 'Friends', 'Brooklyn Nine-Nine', 'Parks and Recreation', 'Seinfeld', 'The Big Bang Theory', 'How I Met Your Mother', 'Ted Lasso', 'Malcolm', 'Two and a Half Men', 'Modern Family', 'The Simpsons', 'South Park', 'Family Guy'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Series de Comedia','isSpecial': false,'items': _matchItems(safeSeries, comediaSeries, 25, random, globalUsedNames)});

    // 💥 4. MEJORES SERIES DE ACCIÓN Y ADRENALINA
    final accionSeries = ['The Boys', 'The Last of Us', 'Reacher', 'Peacemaker', 'Banshee', '24', 'Daredevil', 'The Mandalorian', 'Fallout', 'Band of Brothers', 'Spartacus', 'Punisher', 'Arrow', 'Vikings', 'Vikingos', 'Warrior'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Acción y Adrenalina (Series)','isSpecial': false,'items': _matchItems(safeSeries, accionSeries, 25, random, globalUsedNames)});

    // 🕵️♂️ 5. MEJORES SERIES DE SUSPENSO Y MISTERIO
    final suspensoSeries = ['Dark', 'Severance', 'Mindhunter', 'True Detective', 'Black Mirror', 'Stranger Things', 'Fargo', 'The Fall', 'Chernobyl', 'Mr. Robot', 'Ozark', 'The Sinner', 'Money Heist', 'La Casa de Papel', 'Squid Game', 'El Juego del Calamar'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Suspenso y Misterio (Series)','isSpecial': false,'items': _matchItems(safeSeries, suspensoSeries, 25, random, globalUsedNames)});

    // 👻 6. MEJORES PELÍCULAS DE TERROR (Miedo Puro)
    final terrorMovies = ['The Conjuring', 'El Conjuro', 'Hereditary', 'El Legado del Diablo', 'Get Out', '¡Huye!', 'A Quiet Place', 'Un Lugar en Silencio', 'IT', 'Eso', 'Sinister', 'Siniestro', 'Insidious', 'La Noche del Demonio', 'Halloween', 'Scream', 'The Ring', 'El Aro', 'Midsommar', 'The Exorcist', 'El Exorcista', 'Smile', 'Sonríe'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Terror y Pesadillas','isSpecial': false,'items': _matchItems(safeVod, terrorMovies, 25, random, globalUsedNames)});

    // 🔪 7. MEJORES PELÍCULAS DE SUSPENSO / THRILLER
    final thrillerMovies = ['Se7en', 'Seven', 'Prisoners', 'Intriga', 'Shutter Island', 'La Isla Siniestra', 'Zodiac', 'Zodiaco', 'Gone Girl', 'Perdida', 'The Silence of the Lambs', 'El Silencio de los Inocentes', 'Nightcrawler', 'Primicia Mortal', 'Memento', 'Split', 'Fragmentado', 'Fight Club', 'El Club de la Pelea', 'Joker', 'Guasón'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Thrillers Psicológicos','isSpecial': false,'items': _matchItems(safeVod, thrillerMovies, 25, random, globalUsedNames)});

    // 🛸 8. MEJORES PELÍCULAS DE CIENCIA FICCIÓN
    final sciFiMovies = ['Interstellar', 'Interestelar', 'Inception', 'El Origen', 'The Matrix', 'Matrix', 'Blade Runner 2049', 'Arrival', 'La Llegada', 'Avatar', 'Star Wars', 'Guerra de las Galaxias', 'Jurassic Park', 'Parque Jurásico', 'Terminator', 'Alien', 'El Octavo Pasajero', 'Dune', 'Gravity', 'Gravedad', 'Martian', 'Tenet'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Ciencia Ficción y Épica','isSpecial': false,'items': _matchItems(safeVod, sciFiMovies, 25, random, globalUsedNames)});

    // 👑 9. MEJORES PELÍCULAS DE TODOS LOS TIEMPOS (Masterpieces)
    final masterpiecesMovies = ['The Godfather', 'El Padrino', 'The Shawshank Redemption', 'Sueños de Fuga', 'Pulp Fiction', 'Tiempos Violentos', 'The Dark Knight', 'El Caballero de la Noche', 'Forrest Gump', 'Schindler', 'La Lista de Schindler', 'Goodfellas', 'Buenos Muchachos', 'Lord of the Rings', 'Señor de los Anillos', 'Scarface', 'Caracortada'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Masterpieces del Cine','isSpecial': false,'items': _matchItems(safeVod, masterpiecesMovies, 25, random, globalUsedNames)});

    // 🐐 10. MEJORES SERIES DE TODOS LOS TIEMPOS
    final goatedSeries = ['Breaking Bad', 'The Wire', 'The Sopranos', 'Los Soprano', 'Game of Thrones', 'Juego de Tronos', 'Succession', 'Mad Men', 'Better Call Saul', 'Peaky Blinders', 'The Crown', 'Boardwalk Empire', 'The Leftovers', 'House of Cards'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Series Legendarias (GOATs)','isSpecial': false,'items': _matchItems(safeSeries, goatedSeries, 25, random, globalUsedNames)});

    // 🎭 11. PELÍCULAS GANADORAS DE LOS PREMIOS ÓSCAR
    final oscarMovies = ['Titanic', 'Gladiator', 'Gladiador', 'Braveheart', 'Corazón Valiente', 'Parasite', 'Parásitos', 'Everything Everywhere All at Once', 'Todo en todas partes', '1917', 'Green Book', 'Slumdog Millionaire', 'Quisiera Ser Millonario', 'No Country for Old Men', 'Sin Lugar Para los Débiles', 'The Departed', 'Los Infiltrados', 'Nomadland'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Galardonadas del Óscar','isSpecial': true,'items': _matchItems(safeVod, oscarMovies, 25, random, globalUsedNames)});

    // 🏆 12. SERIES GANADORAS DEL EMMY Y GOLDEN GLOBES
    final emmySeries = ['The Bear', 'El Oso', 'Shogun', 'Beef', 'Bronca', 'Veep', 'Fleabag', 'Watchmen', 'The White Lotus', 'Abbott Elementary', 'The Marvelous Mrs. Maisel', 'Barry', 'Euphoria', 'Atlanta', 'Homeland'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Premiadas en los Emmys','isSpecial': false,'items': _matchItems(safeSeries, emmySeries, 25, random, globalUsedNames)});

    // 🎸 13. MÚSICA, CONCIERTOS Y DOCUMENTALES Aclamados
    final musicAndDocs = ['Bohemian Rhapsody', 'Rocketman', 'A Star is Born', 'Nace una Estrella', 'Elvis', 'Taylor Swift', 'The Eras Tour', 'The Beatles', 'Michael Jackson', 'Hans Zimmer', 'Woodstock', 'The Last Dance', 'El Último Baile', 'Planet Earth', 'Planeta Tierra', 'Cosmos'].map((t) => {'title': t}).toList();
    categories.add({'title': 'Música y Documentales','isSpecial': false,'items': _matchItems([...safeVod, ...safeSeries], musicAndDocs, 25, random, globalUsedNames)});

    // Limpiamos vacías antes de iniciar el request de la IA para complementar
    categories.removeWhere((cat) => (cat['items'] as List).isEmpty);

    try {
      final model = GenerativeModel(
        model: 'gemini-1.5-pro',
        apiKey: _apiKey,
      );

      final prompt = '''
      Eres el motor de IA de personalización (v2.5) para un servicio premium de streaming.
      Genera 5 categorías adicionales, originales y diferentes a los géneros clásicos (ej. "Cyberpunk y Distopía", "Basadas en Hechos Reales", "Animación Para Adultos", "Cine Asiático", "Deportes y Superación").
      Para cada categoría incluye 25 títulos exactos correspondientes.
      IMPORTANTE PARA EVITAR CLONES:
      - Para asegurar exactitud, provee un array de objetos "items" con el título, director, y cast de cada película.
      - NO incluyas contenido para adultos (+18) o géneros explícitos.
      - NO incluyas canales de televisión en vivo.
      Devuelve SOLO un array JSON crudo. Ejemplo:
      [
        {
          "title": "Aventuras en el Espacio", 
          "isSpecial": false, 
          "items": [
            {"title": "Apollo 13", "director": "Ron Howard", "cast": ["Tom Hanks"]},
            {"title": "The Martian", "director": "Ridley Scott", "cast": ["Matt Damon"]}
          ]
        }
      ]
      ''';

      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text?.replaceAll('```json', '').replaceAll('```', '').trim();

      if (responseText != null && responseText.isNotEmpty) {
        final decoded = json.decode(responseText);
        if (decoded is List) {
          for (var cat in decoded) {
            bool isSpecial = cat['isSpecial'] == true;
            List<Map<String, dynamic>> targets = [];
            if (cat['items'] is List) {
               for (var t in cat['items']) {
                 if (t is Map) targets.add(Map<String,dynamic>.from(t));
               }
            } else if (cat['titles'] is List) {
               targets = (cat['titles'] as List).map((t) => {'title': t.toString()}).toList();
            }
            categories.add({
              'title': cat['title'],
              'isSpecial': isSpecial,
              'items': _matchItems([...safeVod, ...safeSeries], targets, 25, random, globalUsedNames)
            });
          }
          debugPrint('Gemini IA: Categorías Extra cargadas exitosamente.');
        }
      }
    } catch (e) {
      debugPrint('Gemini API Extra Categories Error: \$e');
    }

    // Aseguramos no tener ramas vacías ni nulas
    categories.removeWhere((cat) => (cat['items'] as List).isEmpty);

    // Gemas Ocultas Inteligentes siempre de último
    categories.add({
      'title': 'Recomendado para ti (Gemas Ocultas)',
      'isSpecial': false,
      'items': _getRandomItems([...safeVod, ...safeSeries], 25, random, globalUsedNames)
    });

    _cachedCategories = categories;
    return categories;
  }

  static bool _isTargetMatch(Map<String, dynamic> item, Map<String, dynamic> target) {
    final nameLower = (item['name']?.toString() ?? '').toLowerCase();
    final targetTitle = target['title']?.toString().toLowerCase() ?? '';
    if (targetTitle.isEmpty) return false;

    bool titleMatch = nameLower == targetTitle || 
                      nameLower == '\$targetTitle (es)' || 
                      nameLower == '\$targetTitle (en)' || 
                      nameLower.startsWith('\$targetTitle (');
    bool isExactTitle = titleMatch;
                      
    final RegExp wordRegex = RegExp(r'\b' + RegExp.escape(targetTitle) + r'\b');
    if (!titleMatch && wordRegex.hasMatch(nameLower)) {
       // Permisividad limitada para secuelas
       if (nameLower.length <= targetTitle.length + 15) titleMatch = true;
       if (nameLower.startsWith('la \$targetTitle') || nameLower.startsWith('el \$targetTitle') || nameLower.startsWith('the \$targetTitle')) {
          if (nameLower.length <= targetTitle.length + 20) titleMatch = true;
       }
       if (nameLower.startsWith('\$targetTitle:') || nameLower.startsWith('\$targetTitle -')) {
          if (nameLower.length <= targetTitle.length + 20) titleMatch = true;
       }
    }

    if (!titleMatch) return false;

    // Verificar Cast y Director en cualquier parte de la metadata
    String itemDataStr = item.toString().toLowerCase();
    String targetDir = target['director']?.toString().toLowerCase() ?? '';
    List<dynamic> targetCast = target['cast'] ?? [];
    
    bool castOrDirMatch = false;

    if (targetDir.isNotEmpty) {
        List<String> dirParts = targetDir.split(' ');
        String dirLast = dirParts.isNotEmpty ? dirParts.last : '';
        if (dirLast.length > 2 && itemDataStr.contains(dirLast)) castOrDirMatch = true;
    }
    for (var actor in targetCast) {
        List<String> actParts = actor.toString().toLowerCase().split(' ');
        String actLast = actParts.isNotEmpty ? actParts.last : '';
        if (actLast.length > 2 && itemDataStr.contains(actLast)) castOrDirMatch = true;
    }

    // EL NÚCLEO DE LA PROTECCIÓN CONTRA CLONES
    if (!isExactTitle) {
      // Si el título no es exacto (Ej: Target "Titanic", Item "Titanic 2")
      // SOLO lo aceptamos si el cast/director coincide (Requiriendo al menos 1 match de los provistos)
      if ((targetDir.isNotEmpty || targetCast.isNotEmpty) && !castOrDirMatch) {
         return false; // Falla el fuzzy (rechazado por no tener los actores)
      }
    } else {
      // Si el título ES EXACTO (Ej: Target "Barbie", Item "Barbie" o "Barbie (2023)")
      // Verificamos si el IPTV nos dio info extensible de casting/director/plot
      bool hasMetadata = itemDataStr.contains('cast') || itemDataStr.contains('director') || itemDataStr.contains('plot');
      
      if (hasMetadata && (targetDir.isNotEmpty || targetCast.isNotEmpty)) {
        // Tiene metadatos detallados, el request tiene requisitos, pero NO matcheó ninguno
        if (!castOrDirMatch) {
          return false; // Es un clon animado que usurpó el nombre exacto
        }
      }
    }

    return true;
  }

  static List<dynamic> _filterSafeContentStatic(List<dynamic> source) {
    return source.where((item) {
      if (item is! Map) return false;
      final name = item['name']?.toString().toLowerCase() ?? '';
      
      // Filtros estrictos (+18, canales en vivo, basura)
      if (name.contains('18+') || 
          name.contains('xxx') || 
          name.contains('amateur') || 
          name.contains('adult') || 
          name.contains('porno') || 
          name.contains('hot') || 
          name.contains('playboy') || 
          name.contains('24/7') || 
          name.contains('live tv') || 
          name.contains('canal ') || 
          name.contains('noticias') || 
          name.contains('cam') ||
          name.contains('onlyfans') ||
          name.contains('fuck') ||
          name.contains('fucked')) {
        return false;
      }
      return true;
    }).toList();
  }

  static Future<List<dynamic>> _getFilteredDataList(List<dynamic> source) async {
      return compute(_filterSafeContentStatic, source);
  }

  static List<dynamic> _matchItems(List<dynamic> source, List<Map<String, dynamic>> targets, int limit, Random random, Set<String> globalUsedNames) {
    List<dynamic> matched = [];
    var shuffledSource = List<dynamic>.from(source)..shuffle(random);

    for (var item in shuffledSource) {
      if (matched.length >= limit) break;
      final nameLower = (item['name']?.toString() ?? '').toLowerCase();
      final icon = item['stream_icon'] ?? item['cover'];
      if (icon == null || icon.toString().isEmpty) continue;

      if (globalUsedNames.contains(nameLower)) continue;

      bool isMatch = targets.any((target) => _isTargetMatch(item, target));

      if (isMatch) {
         matched.add(item);
         globalUsedNames.add(nameLower);
      }
    }
    
    // Fill up if not enough matches
    if (matched.isEmpty) {
       return _getRandomItems(source, limit, random, globalUsedNames);
    }
    
    return matched;
  }

  static List<dynamic> _getRandomItems(List<dynamic> source, int limit, Random random, Set<String> globalUsedNames) {
    List<dynamic> result = [];
    var shuffledSource = List<dynamic>.from(source)..shuffle(random);
    for (var item in shuffledSource) {
      if (result.length >= limit) break;
      final name = item['name']?.toString() ?? '';
      final nameLower = name.toLowerCase();
      final icon = item['stream_icon'] ?? item['cover'];
      if (icon == null || icon.toString().isEmpty) continue;
      
      if (!globalUsedNames.contains(nameLower)) {
        result.add(item);
        globalUsedNames.add(nameLower);
      }
    }
    return result;
  }
}
