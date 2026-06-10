import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/xtream_auth_service.dart';
import '../services/xtream_client_service.dart';
import '../services/favorites_service.dart';
import '../widgets/pin_dialog.dart';
import 'login_screen.dart';
import 'adult_vault_screen.dart';
import 'details_screen.dart';

class ProfileTab extends StatefulWidget {
  final List<dynamic> liveData;
  final List<dynamic> vodData;
  final List<dynamic> seriesData;

  const ProfileTab({
    super.key,
    required this.liveData,
    required this.vodData,
    required this.seriesData,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  Map<String, dynamic>? _userInfo;
  bool _isLoadingUserInfo = true;
  List<Map<String, dynamic>> _favorites = [];

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favs = await FavoritesService.getFavorites();
    if (mounted) {
      setState(() {
        _favorites = favs;
      });
    }
  }

  Future<void> _loadUserInfo() async {
    final creds = await XtreamAuthService.getStoredCredentials();
    if (creds != null) {
      final info = await XtreamClientService.fetchUserInfo(
        creds['serverUrl']!,
        creds['username']!,
        creds['password']!
      );
      if (mounted) {
        setState(() {
          _userInfo = info;
          _isLoadingUserInfo = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
           _isLoadingUserInfo = false;
        });
      }
    }
  }

  Future<void> _handleVaultAccess(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final savedPin = prefs.getString('vault_pin');

    if (!context.mounted) return;

    if (savedPin == null) {
      final newPin = await showDialog<String>(
        context: context,
        builder: (context) => const PinDialog(
          title: 'Configurar nuevo PIN para la Bóveda',
          isSettingPin: true,
        ),
      );

      if (newPin != null && newPin.length == 4) {
        await prefs.setString('vault_pin', newPin);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN configurado exitosamente.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green),
        );
        _navigateToVault(context);
      }
    } else {
      final inputPin = await showDialog<String>(
        context: context,
        builder: (context) => const PinDialog(
          title: 'Ingrese PIN para acceder',
          isSettingPin: false,
        ),
      );

      if (inputPin == savedPin) {
        if (!context.mounted) return;
        _navigateToVault(context);
      } else if (inputPin != null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN incorrecto.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _navigateToVault(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AdultVaultScreen(),
      ),
    );
  }

  Widget _buildUserInfoCard() {
    if (_isLoadingUserInfo) {
      return const SizedBox(
        width: 400,
        height: 100,
        child: Center(child: CupertinoActivityIndicator(color: Colors.white)),
      );
    }

    if (_userInfo == null) {
      return const SizedBox.shrink();
    }

    final username = _userInfo?['username'] ?? 'Usuario';
    final maxConnections = _userInfo?['max_connections'] ?? '1';
    final activeCons = _userInfo?['active_cons'] ?? '0';
    
    final expDateStr = _userInfo?['exp_date'];
    String remainingDays = 'N/A';
    
    if (expDateStr != null && expDateStr.toString() != 'null') {
      try {
        final expDate = DateTime.fromMillisecondsSinceEpoch(int.parse(expDateStr.toString()) * 1000);
        final diff = expDate.difference(DateTime.now());
        if (diff.isNegative) {
          remainingDays = 'Expirada';
        } else {
          remainingDays = '${diff.inDays} días';
        }
      } catch (_) {}
    }

    return Container(
      width: 400,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person, color: Colors.blueAccent, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  username,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoRow(label: 'Estado:', value: _userInfo?['status'] ?? 'Active'),
          const SizedBox(height: 8),
          _InfoRow(label: 'Max Dispositivos:', value: maxConnections.toString()),
          const SizedBox(height: 8),
          _InfoRow(label: 'Dispositivos Activos:', value: activeCons.toString()),
          const SizedBox(height: 8),
          _InfoRow(label: 'Tiempo Restante:', value: remainingDays, highlight: true),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          physics: const BouncingScrollPhysics(),
          children: [
            const Icon(Icons.settings, size: 80, color: Colors.white54),
            const SizedBox(height: 24),
            const Text(
              'Ajustes del Sistema',
              style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Center(child: _buildUserInfoCard()),
            
            if (_favorites.isNotEmpty) ...[
              const SizedBox(height: 48),
              const Text(
                'Mis Favoritos',
                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 180,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _favorites.length,
                  itemBuilder: (context, index) {
                    final item = _favorites[index];
                    final imageUrl = item['stream_icon'] ?? item['cover'] ?? '';
                    final title = item['name'] ?? 'Destacado';
                    final type = item['type'] ?? 'vod';
                    
                    return GestureDetector(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DetailsScreen(
                              item: item,
                              type: type,
                              similarItems: type == 'vod' ? widget.vodData : widget.seriesData,
                            ),
                          ),
                        );
                        _loadFavorites();
                      },
                      child: Container(
                        width: 120,
                        margin: const EdgeInsets.only(right: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  errorWidget: (context, url, err) => Container(color: Colors.grey[900]),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              title,
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 48),
            Center(
              child: Column(
                children: [
                  _SettingButton(
                    icon: Icons.lock_outline,
                    label: 'Bóveda +18',
                    isWarning: true,
                    onTap: () => _handleVaultAccess(context),
                  ),
                  const SizedBox(height: 16),
                  _SettingButton(
                    icon: Icons.cleaning_services,
                    label: 'Limpiar Caché del Reproductor',
                    onTap: () async {
                      showCupertinoDialog(
                        context: context, 
                        barrierDismissible: false,
                        builder: (context) => const Center(
                          child: CupertinoPopupSurface(
                            child: Padding(
                              padding: EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CupertinoActivityIndicator(radius: 20, color: Colors.red),
                                  SizedBox(height: 16),
                                  Text('Limpiando caché...', style: TextStyle(color: Colors.white, fontSize: 16, decoration: TextDecoration.none, fontWeight: FontWeight.normal)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.remove('cached_live_v2');
                      await prefs.remove('cached_vod_v2');
                      await prefs.remove('cached_series_v2');
                      await Future.delayed(const Duration(milliseconds: 1500));
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Caché limpiada. Reinicie la app para recargar los canales.'))
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _SettingButton(
                    icon: Icons.exit_to_app,
                    label: 'Cerrar Sesión / Cambiar Cuenta IPTV',
                    onTap: () async {
                      showCupertinoDialog(
                        context: context, 
                        barrierDismissible: false,
                        builder: (context) => const Center(
                          child: CupertinoPopupSurface(
                            child: Padding(
                              padding: EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CupertinoActivityIndicator(radius: 20, color: Colors.white),
                                  SizedBox(height: 16),
                                  Text('Cerrando sesión...', style: TextStyle(color: Colors.white, fontSize: 16, decoration: TextDecoration.none, fontWeight: FontWeight.normal)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                      await Future.delayed(const Duration(milliseconds: 1500));
                      await XtreamAuthService.clearCredentials();
                      if (!context.mounted) return;
                      Navigator.of(context).pushReplacement(MainPageRouteBuilder());
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _InfoRow({required this.label, required this.value, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        Text(value, style: TextStyle(color: highlight ? Colors.green : Colors.white, fontSize: 14, fontWeight: highlight ? FontWeight.bold : FontWeight.normal)),
      ],
    );
  }
}


class MainPageRouteBuilder extends PageRouteBuilder {
  MainPageRouteBuilder()
      : super(
          pageBuilder: (_, __, ___) => const LoginScreen(),
          transitionDuration: const Duration(milliseconds: 500),
          transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
        );
}

class _SettingButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isWarning;

  const _SettingButton({required this.icon, required this.label, required this.onTap, this.isWarning = false});

  @override
  State<_SettingButton> createState() => _SettingButtonState();
}

class _SettingButtonState extends State<_SettingButton> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (f) {
        setState(() => _isFocused = f);
        if (f) Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 300));
      },
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.select || event.logicalKey == LogicalKeyboardKey.enter)) {
          widget.onTap();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 400,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: _isFocused 
              ? (widget.isWarning ? Colors.red : Colors.white) 
              : const Color(0xFF222222),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              Icon(widget.icon, color: _isFocused ? (widget.isWarning ? Colors.white : Colors.black) : (widget.isWarning ? Colors.red : Colors.white)),
              const SizedBox(width: 16),
              Text(
                widget.label,
                style: TextStyle(
                  color: _isFocused ? (widget.isWarning ? Colors.white : Colors.black) : (widget.isWarning ? Colors.red : Colors.white), 
                  fontSize: 16, 
                  fontWeight: FontWeight.w600
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
