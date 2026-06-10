import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_theme.dart';
import '../services/xtream_auth_service.dart';
import '../services/xtream_client_service.dart';
import 'login_screen.dart';
import 'main_navigation_shell.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  double _progress = 0.0;
  String _currentText = 'Iniciando conexión segura...';
  Timer? _textTimer;
  String? _error;

  final List<String> _loadingTexts = [
    'Sincronizando canales de TV en vivo...',
    'Descargando biblioteca VOD de mtv.bo...',
    'Ordenando categorías de series...',
    'Optimizando base de datos interna...',
    'Aplicando decodificación UTF-8...'
  ];

  @override
  void initState() {
    super.initState();
    _startLoadingProcess();
    _startTextRotation();
  }

  void _startTextRotation() {
    final random = Random();
    _textTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) return;
      setState(() {
        _currentText = _loadingTexts[random.nextInt(_loadingTexts.length)];
      });
    });
  }

  Future<void> _startLoadingProcess() async {
    try {
      final creds = await XtreamAuthService.getStoredCredentials();
      if (creds == null) throw Exception('Credentials lost');

      final serverUrl = creds['serverUrl']!;
      final username = creds['username']!;
      final password = creds['password']!;

      final prefs = await SharedPreferences.getInstance();
      final hasCachedData = prefs.getString('cached_live_v2') != null &&
                            prefs.getString('cached_vod_v2') != null &&
                            prefs.getString('cached_series_v2') != null;

      List<dynamic> liveData, vodData, seriesData;

      if (hasCachedData) {
        if (mounted) {
          setState(() {
            _currentText = 'Restaurando biblioteca desde almacenamiento local...';
            _progress = 0.5;
          });
        }
        
        await Future.delayed(const Duration(milliseconds: 500));
        
        liveData = _applyGlobalFilter(_parseStingSafely(prefs.getString('cached_live_v2')!));
        vodData = _applyGlobalFilter(_parseStingSafely(prefs.getString('cached_vod_v2')!));
        seriesData = _applyGlobalFilter(_parseStingSafely(prefs.getString('cached_series_v2')!));
        
        if (mounted) setState(() => _progress = 1.0);
      } else {
        final data = await XtreamClientService.loginAndFetchAll(serverUrl, username, password, onProgress: (p) {
          if (mounted) setState(() => _progress = p * 0.8);
        });

        if (mounted) setState(() => _currentText = 'Guardando datos en el almacenamiento...');
        
        liveData = _applyGlobalFilter(data['live'] ?? []);
        vodData = _applyGlobalFilter(data['vod'] ?? []);
        seriesData = _applyGlobalFilter(data['series'] ?? []);
        
        await prefs.setString('cached_live_v2', json.encode(liveData));
        await prefs.setString('cached_vod_v2', json.encode(vodData));
        await prefs.setString('cached_series_v2', json.encode(seriesData));
        
        // Clear old stale cache data as well to free up device storage
        await prefs.remove('cached_live');
        await prefs.remove('cached_vod');
        await prefs.remove('cached_series');
        
        if (mounted) setState(() => _progress = 1.0);
      }
      
      debugPrint('Loaded ${liveData.length} live channels, ${vodData.length} movies, ${seriesData.length} series.');

      _textTimer?.cancel();

      if (mounted) {
        setState(() {
          _currentText = '¡Completado! Saltando a Inicio...';
        });
        
        await Future.delayed(const Duration(milliseconds: 600));
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => MainNavigationShell(
              liveData: liveData,
              vodData: vodData,
              seriesData: seriesData,
            )
          )
        );
      }

    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error crítico al descargar configuración.';
          _textTimer?.cancel();
        });
      }
    }
  }

  List<dynamic> _applyGlobalFilter(List<dynamic> source) {
    return source.where((item) {
      final name = item['name']?.toString().toLowerCase() ?? '';
      
      // SOLO Bloquear página de inicio o banners spam
      if (name.contains('página de inicio') ||
          name.contains('pagina de inicio') ||
          name.contains('inicio iptv')) {
         return false;
      }
      
      return true;
    }).toList();
  }

  List<dynamic> _parseStingSafely(String jsonString) {
    try {
      final decoded = json.decode(jsonString);
      if (decoded is List) return decoded;
      return [];
    } catch (_) {
      return [];
    }
  }

  List<dynamic> _parseResponseSafely(List<int> bodyBytes) {
    try {
      // utf8.decode corrige Ñ y tildes corruptas del servidor IPTV. allowMalformed salva de crashes x fallas de encoding
      final bodyString = utf8.decode(bodyBytes, allowMalformed: true);
      final decoded = json.decode(bodyString);
      if (decoded is List) return decoded;
      return [];
    } catch (_) {
      return [];
    }
  }

  @override
  void dispose() {
    _textTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: _error != null ? _buildErrorView() : _buildLoadingView(),
      ),
    );
  }

  Widget _buildErrorView() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: AppTheme.primaryColor, size: 64),
          const SizedBox(height: 24),
          Text('Error de Carga', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 28, color: Colors.white)),
          const SizedBox(height: 16),
          Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.subtitleColor, fontSize: 16)),
          const SizedBox(height: 32),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
            onPressed: () async {
               await XtreamAuthService.clearCredentials();
               if (!mounted) return;
               Navigator.of(context).pushReplacement(
                 MaterialPageRoute(builder: (_) => const LoginScreen())
               );
            },
            child: const Text('CERRAR SESIÓN Y REINTENTAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildLoadingView() {
    return SizedBox(
      width: 400,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'SEPARD',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: AppTheme.primaryColor,
                  fontSize: 56,
                  letterSpacing: 2.0,
                ),
          ),
          const SizedBox(height: 64),
          
          const CupertinoActivityIndicator(
            radius: 24,
            color: AppTheme.primaryColor,
          ),
          
          const SizedBox(height: 24),
          
          // Estilo Barra iOS ultra delgada roja
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: _progress,
              backgroundColor: const Color(0xFF222222),
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
              minHeight: 2,
            ),
          ),
          
          const SizedBox(height: 24),
          
          Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                child: Text(
                  _currentText,
                  key: ValueKey<String>(_currentText),
                  style: const TextStyle(color: AppTheme.subtitleColor, fontSize: 16),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${(_progress * 100).toInt()}%',
                style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
