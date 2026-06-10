import 'dart:ui';
import 'package:flutter/services.dart';
import 'details_screen.dart';
import 'video_player_screen.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/theme/app_theme.dart';
import '../services/ai_curation_service.dart';
import '../services/xtream_auth_service.dart';
import '../services/xtream_client_service.dart';

Map<String, dynamic> _processLiveTvData(List<dynamic> sourceData) {
  List<Map<String, dynamic>> safeLive = [];
  Map<String, List<Map<String, dynamic>>> grouped = {};
  
  for (var rawItem in sourceData) {
    if (rawItem is! Map) continue;
    final item = Map<String, dynamic>.from(rawItem);
    
    final name = item['name']?.toString().toLowerCase() ?? '';
    if (name.contains('18+') || name.contains('xxx') || name.contains('adult') || 
        name.contains('porno') || name.contains('hot') || name.contains('playboy') || 
        name.contains('cam') || name.contains('onlyfans')) {
      continue;
    }
    
    safeLive.add(item);
    
    String cat = item['category_name']?.toString().trim() ?? '';
    if (cat.isEmpty) {
      cat = item['category_id']?.toString().trim() ?? 'Canales';
    }
    
    if (!grouped.containsKey(cat)) {
      grouped[cat] = [];
    }
    grouped[cat]!.add(item);
  }
  
  grouped.removeWhere((key, value) => value.isEmpty || key.toLowerCase() == 'null' || key.isEmpty);
  
  return {
    'grouped': grouped,
  };
}

class LiveTvTab extends StatefulWidget {
  final List<dynamic> liveData;

  const LiveTvTab({super.key, required this.liveData});

  @override
  State<LiveTvTab> createState() => _LiveTvTabState();
}

class _LiveTvTabState extends State<LiveTvTab> {
  bool _isLoading = true;
  Map<String, List<dynamic>> _groupedChannels = {};
  String _selectedCategory = '';
  late List<dynamic> _currentData;

  @override
  void initState() {
    super.initState();
    _currentData = widget.liveData;
    _loadData();
  }

  Future<void> _loadData() async {
    final processed = await compute(_processLiveTvData, _currentData);
    final grouped = processed['grouped'] as Map<String, List<Map<String, dynamic>>>;

    String firstCat = grouped.keys.isNotEmpty ? grouped.keys.first : '';

    if (mounted) {
      setState(() {
        _groupedChannels = grouped;
        if (!grouped.containsKey(_selectedCategory)) {
          _selectedCategory = firstCat;
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _handleRefresh() async {
    final credentials = await XtreamAuthService.getStoredCredentials();
    if (credentials != null) {
      try {
        final newData = await XtreamClientService.fetchLiveTvData(
          credentials['serverUrl']!,
          credentials['username']!,
          credentials['password']!,
        );
        if (newData.isNotEmpty && mounted) {
           AICurationService.clearCache();
           _currentData = newData;
           
           final prefs = await SharedPreferences.getInstance();
           await prefs.setString('cached_live_v2', json.encode(newData));
           
           await _loadData();
        }
      } catch (e) {
        debugPrint('Error refreshing live tv: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
             filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
             child: Container(
               padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
               decoration: BoxDecoration(
                 color: Colors.white.withValues(alpha: 0.1),
                 borderRadius: BorderRadius.circular(16),
                 border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
               ),
               child: const Column(
                 mainAxisSize: MainAxisSize.min,
                 children: [
                   CupertinoActivityIndicator(radius: 20, color: Colors.white),
                   SizedBox(height: 16),
                   Text('Cargando Canales...', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.normal)),
                 ],
               ),
             ),
          ),
        ),
      );
    }

    final currentChannels = _groupedChannels[_selectedCategory] ?? [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Row(
          children: [
            // Left sidebar for categories (very Apple TV style)
            Container(
              width: 220,
              decoration: BoxDecoration(
                border: Border(right: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 1)),
              ),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
                itemCount: _groupedChannels.keys.length,
                itemBuilder: (context, index) {
                  final catTitle = _groupedChannels.keys.elementAt(index);
                  final isSelected = catTitle == _selectedCategory;
                  return _CategoryItem(
                    title: catTitle,
                    isSelected: isSelected,
                    onTap: () {
                      setState(() {
                        _selectedCategory = catTitle;
                      });
                    },
                  );
                },
              ),
            ),

            // Right side grids
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
                    child: Text(
                      _selectedCategory.toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                    ),
                  ),
                  Expanded(
                    child: currentChannels.isEmpty 
                      ? const Center(child: Text("No hay canales disponibles", style: TextStyle(color: Colors.white54)))
                      : RefreshIndicator(
                          onRefresh: _handleRefresh,
                          color: AppTheme.primaryColor,
                          backgroundColor: Colors.black,
                          child: GridView.builder(
                            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                            padding: const EdgeInsets.fromLTRB(32, 0, 32, 120),
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                               maxCrossAxisExtent: 220,
                               childAspectRatio: 1.0,
                               crossAxisSpacing: 16,
                               mainAxisSpacing: 16,
                            ),
                            itemCount: currentChannels.length,
                            itemBuilder: (context, index) {
                              final channel = currentChannels[index];
                              return _ChannelGlassCard(
                                item: channel,
                                title: channel['name'] ?? 'Canal Estándar',
                                imageUrl: channel['stream_icon'] ?? '',
                              );
                            },
                          ),
                      ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _CategoryItem extends StatefulWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;
  const _CategoryItem({required this.title, required this.isSelected, required this.onTap});

  @override
  State<_CategoryItem> createState() => _CategoryItemState();
}

class _CategoryItemState extends State<_CategoryItem> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isSelected || _isFocused;
    return Focus(
      onFocusChange: (f) {
        setState(() => _isFocused = f);
        if (f) {
          widget.onTap(); // Select automatically on focus (D-Pad navigation)
          Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 300));
        }
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: active ? Colors.white.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
               color: _isFocused ? Colors.white : Colors.transparent,
               width: 1.5,
            )
          ),
          child: Text(
            widget.title,
            style: TextStyle(
              color: active ? Colors.white : Colors.white70,
              fontSize: 16,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _ChannelGlassCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final String title;
  final String imageUrl;
  const _ChannelGlassCard({required this.item, required this.title, required this.imageUrl});

  @override
  State<_ChannelGlassCard> createState() => _ChannelGlassCardState();
}

class _ChannelGlassCardState extends State<_ChannelGlassCard> {
  bool _isFocused = false;

  void _onTap() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerScreen(item: widget.item, type: 'live')));
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
       onFocusChange: (f) {
         setState(() => _isFocused = f);
         if (f) Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 300));
       },
       onKeyEvent: (node, event) {
          if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.select || event.logicalKey == LogicalKeyboardKey.enter)) {
            _onTap();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
       },
       child: GestureDetector(
          onTap: _onTap,
          child: AnimatedContainer(
             duration: const Duration(milliseconds: 200),
             transform: Matrix4.diagonal3Values(_isFocused ? 1.05 : 1.0, _isFocused ? 1.05 : 1.0, 1.0),
             child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                   filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                   child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        border: Border.all(
                           color: _isFocused ? AppTheme.primaryColor : Colors.white.withValues(alpha: 0.2), 
                           width: _isFocused ? 3 : 1
                        ),
                        borderRadius: BorderRadius.circular(16)
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                             child: widget.imageUrl.isEmpty 
                               ? const Icon(Icons.live_tv, color: Colors.white54, size: 48)
                               : Padding(
                                   padding: const EdgeInsets.all(16.0),
                                   child: CachedNetworkImage(
                                     imageUrl: widget.imageUrl,
                                     fit: BoxFit.contain,
                                     errorWidget: (c,u,e) => const Icon(Icons.live_tv, color: Colors.white54, size: 48),
                                   ),
                                 ),
                          ),
                          Container(
                             width: double.infinity,
                             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                             color: Colors.black.withValues(alpha: 0.4),
                             child: Text(
                                widget.title,
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                             ),
                          )
                        ],
                      )
                   ),
                ),
             )
          )
       )
    );
  }
}
