import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class XtreamAuthService {
  static const String _keyServer = 'xtream_server';
  static const String _keyUser = 'xtream_user';
  static const String _keyPass = 'xtream_pass';

  // Ocultar servidores con Failover Cíclico
  static const List<String> _servers = [
    'http://mtv.bo',
    'http://fultv.me',
    'http://1234.bo:25461',
    'http://vivetv.net'
  ];

  static Future<void> saveCredentials({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyServer, serverUrl);
    await prefs.setString(_keyUser, username.trim());
    await prefs.setString(_keyPass, password.trim());
  }

  static Future<Map<String, String>?> getStoredCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final serverUrl = prefs.getString(_keyServer);
    final username = prefs.getString(_keyUser);
    final password = prefs.getString(_keyPass);

    if (serverUrl != null && username != null && password != null &&
        serverUrl.isNotEmpty && username.isNotEmpty && password.isNotEmpty) {
      return {
        'serverUrl': serverUrl,
        'username': username,
        'password': password,
      };
    }
    return null;
  }

  static Future<void> clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyServer);
    await prefs.remove(_keyUser);
    await prefs.remove(_keyPass);
    // Eliminar también las cachés locales
    await prefs.remove('cached_live');
    await prefs.remove('cached_vod');
    await prefs.remove('cached_series');
  }

  static Future<String?> authenticate(String username, String password) async {
    String encodedUser = Uri.encodeComponent(username.trim());
    String encodedPass = Uri.encodeComponent(password.trim());

    for (String server in _servers) {
      try {
        final url = Uri.parse('$server/player_api.php?username=$encodedUser&password=$encodedPass');
        
        final response = await http.get(url).timeout(const Duration(seconds: 12));

        if (response.statusCode == 200) {
          // FIJACIÓN UTF-8 (Previene caracteres raros ñ/tildes en la auth)
          final bodyString = utf8.decode(response.bodyBytes, allowMalformed: true);
          final data = json.decode(bodyString);
          
          if (data != null && data['user_info'] != null) {
            final userInfo = data['user_info'];
            final status = userInfo['status'];

            if (status == 'Active') {
              // Si fue exitoso, guardamos con el serverUrl que si funcionó.
              await saveCredentials(serverUrl: server, username: username, password: password);
              return null; // OK
            } else {
              // Si la cuenta no está activa, detenemos (no vale la pena seguir probando en otros servers con credenciales malas)
              return 'Cuenta rechazada o expirada. Estado: $status';
            }
          }
        }
      } catch (e) {
        // En caso de Error/Timeout, ignorar y pasar al siguiente _server en la lista FAILOVER
        continue;
      }
    }
    return 'Ningún servidor disponible o Credenciales Incorrectas.';
  }
}
