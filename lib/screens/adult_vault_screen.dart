import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/xtream_auth_service.dart';
import '../services/xtream_client_service.dart';

class AdultVaultScreen extends StatefulWidget {
  const AdultVaultScreen({super.key});

  @override
  State<AdultVaultScreen> createState() => _AdultVaultScreenState();
}

class _AdultVaultScreenState extends State<AdultVaultScreen> {
  List<dynamic>? _adultLive;
  List<dynamic>? _adultVod;
  List<dynamic>? _adultSeries;
  bool _isLoading = true;
  double _progress = 0.0;
  String _loadingText = 'Iniciando conexión segura...';
  String? _error;

  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  bool _searchIsFocused = false;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      if (mounted) {
        setState(() {
          _searchIsFocused = _searchFocus.hasFocus;
        });
      }
    });
    _loadAdultContent();
  }

  Future<void> _loadAdultContent() async {
    try {
      final creds = await XtreamAuthService.getStoredCredentials();
      if (creds == null) {
        throw Exception('Credenciales perdidas');
      }
      
      final adultItems = await XtreamClientService.fetchAdultVaultContent(
        creds['serverUrl']!,
        creds['username']!,
        creds['password']!,
        onProgress: (p) {
          if (mounted) {
            setState(() {
              _progress = p;
              if (p < 0.3) {
                _loadingText = 'Descifrando categorías restringidas...';
              } else if (p < 0.6) {
                _loadingText = 'Extrayendo streams en vivo y películas...';
              } else if (p < 0.9) {
                _loadingText = 'Procesando series exclusivas...';
              } else {
                _loadingText = 'Finalizando desencriptación...';
              }
            });
          }
        }
      );

      if (mounted) {
        setState(() {
          _adultLive = adultItems['live'];
          _adultVod = adultItems['vod'];
          _adultSeries = adultItems['series'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error al conectar con la Bóveda Secreta. Verifique su conexión.';
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    // PROTECCIÓN DE MEMORIA (GARBAGE COLLECTION)
    // Borramos todas las referencias al contenido adulto al salir para limpiar la RAM
    _adultLive = null;
    _adultVod = null;
    _adultSeries = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050000), // Negro muy oscuro con tono rojo
      appBar: AppBar(
        title: const Text(
          'ZONA RESTRINGIDA - CONTENIDO EXPLÍCITO',
          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, letterSpacing: 2),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.red),
        centerTitle: true,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CupertinoActivityIndicator(radius: 24, color: Colors.red),
            const SizedBox(height: 24),
            
            SizedBox(
              width: 300,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: const Color(0xFF222222),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
                  minHeight: 2,
                ),
              ),
            ),
            const SizedBox(height: 24),

            Text(
              _loadingText,
              style: const TextStyle(color: Colors.redAccent, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              '${(_progress * 100).toInt()}%',
              style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    
    if (_error != null) {
      return Center(
        child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 18)),
      );
    }

    final filteredLive = _adultLive?.where((item) {
      final name = item['name']?.toString().toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase());
    }).toList() ?? [];

    final filteredVod = _adultVod?.where((item) {
      final name = item['name']?.toString().toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase());
    }).toList() ?? [];

    final filteredSeries = _adultSeries?.where((item) {
      final name = item['name']?.toString().toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase());
    }).toList() ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchField(),
          const SizedBox(height: 32),
          _AdultSection(title: 'Canales en Vivo (+18)', items: filteredLive),
          const SizedBox(height: 32),
          _AdultSection(title: 'Películas (+18)', items: filteredVod),
          const SizedBox(height: 32),
          _AdultSection(title: 'Series (+18)', items: filteredSeries),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _searchIsFocused ? Colors.red : Colors.white.withValues(alpha: 0.1),
          width: _searchIsFocused ? 2.0 : 1.0,
        ),
        boxShadow: _searchIsFocused 
          ? [BoxShadow(color: Colors.red.withValues(alpha: 0.5), blurRadius: 10)] 
          : [],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: TextField(
            controller: _searchCtrl,
            focusNode: _searchFocus,
            cursorColor: Colors.red,
            style: const TextStyle(color: Colors.white, fontSize: 18),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar en la Bóveda...',
              hintStyle: TextStyle(color: Colors.grey[500]),
              prefixIcon: Icon(Icons.search, color: _searchIsFocused ? Colors.red : Colors.grey),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
              });
            },
          ),
        ),
      ),
    );
  }
}


class _AdultSection extends StatelessWidget {
  final String title;
  final List<dynamic> items;

  const _AdultSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 240,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _VaultPosterCard(item: item);
            },
          ),
        ),
      ],
    );
  }
}

class _VaultPosterCard extends StatefulWidget {
  final dynamic item;

  const _VaultPosterCard({required this.item});

  @override
  State<_VaultPosterCard> createState() => _VaultPosterCardState();
}

class _VaultPosterCardState extends State<_VaultPosterCard> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final String name = widget.item['name'] ?? 'Desconocido';
    final String iconUrl = widget.item['stream_icon'] ?? widget.item['cover'] ?? '';

    return Focus(
      onFocusChange: (f) => setState(() => _isFocused = f),
      child: GestureDetector(
        onTap: () {
          // Play action...
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          transform: Matrix4.diagonal3Values(_isFocused ? 1.1 : 1.0, _isFocused ? 1.1 : 1.0, 1.0),
          margin: const EdgeInsets.only(right: 16, top: 16, bottom: 16),
          width: 140,
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isFocused ? Colors.red : Colors.transparent,
              width: _isFocused ? 3.0 : 0.0,
            ),
            boxShadow: _isFocused 
              ? [BoxShadow(color: Colors.red.withValues(alpha: 0.6), blurRadius: 20, spreadRadius: 5)] 
              : [const BoxShadow(color: Colors.black45, blurRadius: 5)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (iconUrl.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: iconUrl,
                    fit: BoxFit.cover,
                    errorWidget: (context, url, err) => const Center(child: Icon(Icons.warning, color: Colors.red, size: 48)),
                    placeholder: (context, url) => Container(color: Colors.black),
                  )
                else
                  const Center(child: Icon(Icons.warning, color: Colors.red, size: 48)),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.9),
                        Colors.black.withValues(alpha: 0.1),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.4, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      name,
                      style: TextStyle(
                        color: _isFocused ? Colors.red : Colors.white, 
                        fontSize: 12, 
                        fontWeight: FontWeight.bold
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (_isFocused)
                  const Center(
                    child: Icon(Icons.play_circle_fill, color: Colors.red, size: 48),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
