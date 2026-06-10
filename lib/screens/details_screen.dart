import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/theme/app_theme.dart';
import '../services/xtream_client_service.dart';
import '../services/xtream_auth_service.dart';
import '../services/favorites_service.dart';
import '../services/tvmaze_service.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'video_player_screen.dart';

class DetailsScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final String type; // 'vod' or 'series'
  final List<dynamic> similarItems;

  const DetailsScreen({
    super.key,
    required this.item,
    required this.type,
    this.similarItems = const [],
  });

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _info;
  bool _isFavorite = false;
  String? _selectedSeason;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final credentials = await XtreamAuthService.getStoredCredentials();
    if (credentials != null) {
      final idStr = widget.item['stream_id']?.toString() ?? widget.item['series_id']?.toString() ?? '0';
      final id = int.tryParse(idStr) ?? 0;
      
      try {
        Map<String, dynamic> info;
        if (widget.type == 'vod') {
           info = await XtreamClientService.fetchVodInfo(credentials['serverUrl']!, credentials['username']!, credentials['password']!, id);
        } else {
           info = await XtreamClientService.fetchSeriesInfo(credentials['serverUrl']!, credentials['username']!, credentials['password']!, id);
        }
        
        final isFav = await FavoritesService.isFavorite(id);
        
        if (mounted) {
          setState(() {
            _info = info;
            _isFavorite = isFav;
            
            if (widget.type == 'series' && info['episodes'] != null && info['episodes'] is Map) {
                final seasons = (info['episodes'] as Map).keys.toList()..sort((a, b) => (int.tryParse(a.toString()) ?? 0).compareTo(int.tryParse(b.toString()) ?? 0));
                if (seasons.isNotEmpty) {
                    _selectedSeason = seasons.first.toString();
                }
            }

            _isLoading = false;
          });
        }
      } catch (e) {
        debugPrint('Error fetch info: $e');
        if (mounted) setState(() => _isLoading = false);
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite() async {
    await FavoritesService.toggleFavorite({
      'stream_id': widget.item['stream_id'],
      'series_id': widget.item['series_id'],
      'name': widget.item['name'],
      'stream_icon': widget.item['stream_icon'] ?? widget.item['cover'],
      'type': widget.type,
    });
    
    final id = widget.item['stream_id'] ?? widget.item['series_id'];
    final isFav = await FavoritesService.isFavorite(id);
    if (mounted) {
      setState(() {
        _isFavorite = isFav;
      });
    }
  }

  List<dynamic> _getSimilar() {
    final allSimilar = widget.similarItems.where((i) {
      final id1 = i['stream_id'] ?? i['series_id'];
      final id2 = widget.item['stream_id'] ?? widget.item['series_id'];
      if (id1 == id2) return false;
      return true;
    }).toList();
    
    allSimilar.shuffle();
    return allSimilar.take(15).toList();
  }

  Widget _buildCastList(String castString) {
    if (castString.isEmpty) return const SizedBox.shrink();
    
    final actors = castString.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Elenco', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        SizedBox(
          height: 130, // Increased height for rectangles
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: actors.length,
            itemBuilder: (context, index) {
              return _ActorCard(actorName: actors[index]);
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final infoData = _info?['info'] ?? {};
    final cover = infoData['cover_big'] ?? infoData['cover'] ?? widget.item['stream_icon'] ?? widget.item['cover'] ?? '';
    final name = widget.item['name'] ?? infoData['name'] ?? 'Detalles';
    final plot = infoData['plot'] ?? 'Sin sinopsis disponible.';
    final cast = infoData['cast'] ?? '';
    final genre = infoData['genre'] ?? '';
    final director = infoData['director'] ?? '';
    final rating = infoData['rating']?.toString() ?? '';

    return Scaffold(
      backgroundColor: Colors.black,
      body: _isLoading 
      ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
      : CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 400.0,
            pinned: true,
            backgroundColor: Colors.black,
            leading: IconButton(
              icon: const Icon(CupertinoIcons.back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: cover,
                    fit: BoxFit.cover,
                    errorWidget: (c, u, e) => Container(color: Colors.grey[900]),
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87, Colors.black],
                        stops: [0.0, 0.6, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 20,
                    left: 20,
                    right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (rating.isNotEmpty && rating != '0')
                              Row(
                                children: [
                                  const Icon(Icons.star, color: Colors.amber, size: 16),
                                  const SizedBox(width: 4),
                                  Text(rating, style: const TextStyle(color: Colors.white70)),
                                  const SizedBox(width: 16),
                                ],
                              ),
                            if (genre.isNotEmpty)
                              Expanded(
                                child: Text(
                                  genre,
                                  style: const TextStyle(color: Colors.white70),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _FocusableActionBtn(
                                icon: CupertinoIcons.play_arrow_solid,
                                label: 'Reproducir',
                                isPrimary: true,
                                onTap: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerScreen(item: widget.item, type: widget.type)));
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            _FocusableActionBtn(
                              icon: _isFavorite ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                              iconColor: _isFavorite ? AppTheme.primaryColor : Colors.white,
                              label: '',
                              isPrimary: false,
                              onTap: _toggleFavorite,
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sinopsis', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(plot, style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.5)),
                  
                  const SizedBox(height: 24),
                  _buildCastList(cast),
                  if (director.isNotEmpty) ...[
                    const Text('Director', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(director, style: const TextStyle(color: Colors.white54, fontSize: 14)),
                  ],
                  
                  if (widget.type == 'series' && _info?['episodes'] != null)
                   _buildEpisodesSection(_info!['episodes']),

                  const SizedBox(height: 32),
                  const Text('Similares', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 200,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: _getSimilar().map((s) {
                        final title = s['name'] ?? '';
                        final sCover = s['stream_icon'] ?? s['cover'] ?? '';
                        return _FocusableThumbnail(
                          imageUrl: sCover,
                          title: title,
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => DetailsScreen(item: s, type: widget.type, similarItems: widget.similarItems))
                            );
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEpisodesSection(dynamic episodesData) {
    if (episodesData is! Map) return const SizedBox.shrink();
    
    final seasons = episodesData.keys.toList()..sort((a, b) => (int.tryParse(a.toString()) ?? 0).compareTo(int.tryParse(b.toString()) ?? 0));
    if (seasons.isEmpty) return const SizedBox.shrink();
    
    _selectedSeason ??= seasons.first.toString();
    final eps = episodesData[_selectedSeason] as List<dynamic>? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Episodios', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedSeason,
                  dropdownColor: Colors.grey[900],
                  icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedSeason = v);
                  },
                  items: seasons.map((season) {
                    return DropdownMenuItem<String>(
                      value: season.toString(),
                      child: Text('Temporada $season'),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: eps.length,
          itemBuilder: (context, idx) {
            final ep = eps[idx];
            final epTitle = ep['title'] ?? 'Episodio ${idx + 1}';
            final epImg = ep['info']?['movie_image'] ?? '';
            final epPlot = ep['info']?['plot'] ?? '';
            final epDuration = ep['info']?['duration'] ?? '';

            return Padding(
              padding: const EdgeInsets.only(bottom: 24.0),
              child: Focus(
                onKeyEvent: (node, event) {
                  if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.select || event.logicalKey == LogicalKeyboardKey.enter)) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerScreen(item: widget.item, type: widget.type)));
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: Builder(
                  builder: (context) {
                    final isFocused = Focus.of(context).hasFocus;
                    return GestureDetector(
                      onTap: () {},
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isFocused ? Colors.white12 : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isFocused ? Colors.white54 : Colors.transparent),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 140,
                              height: 80,
                              margin: const EdgeInsets.only(right: 16),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: CachedNetworkImage(
                                      imageUrl: epImg,
                                      fit: BoxFit.cover,
                                      errorWidget: (context, url, err) => Container(color: Colors.grey[800], child: const Icon(Icons.tv, color: Colors.white54)),
                                    ),
                                  ),
                                  Center(
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                      child: const Icon(Icons.play_arrow, color: Colors.white, size: 24),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(child: Text('${idx + 1}. $epTitle', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                      if (epDuration.isNotEmpty)
                                        Text(epDuration, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (epPlot.isNotEmpty)
                                    Text(epPlot, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4), maxLines: 3, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _FocusableThumbnail extends StatefulWidget {
  final String imageUrl;
  final String title;
  final VoidCallback onTap;

  const _FocusableThumbnail({
    required this.imageUrl, 
    required this.title, 
    required this.onTap,
  });

  @override
  State<_FocusableThumbnail> createState() => _FocusableThumbnailState();
}

class _FocusableThumbnailState extends State<_FocusableThumbnail> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Focus(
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 130,
          margin: const EdgeInsets.only(right: 16),
          transform: Matrix4.diagonal3Values(_isFocused ? 1.05 : 1.0, _isFocused ? 1.05 : 1.0, 1.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _isFocused ? Colors.white : Colors.transparent, width: 2),
            boxShadow: _isFocused ? [const BoxShadow(color: Colors.white24, blurRadius: 10)] : [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: CachedNetworkImage(
                    imageUrl: widget.imageUrl, 
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorWidget: (c,u,e) => Container(color: Colors.grey[800], child: const Icon(Icons.movie, color: Colors.grey)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_isFocused) 
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.ellipsis),
              )
              else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Text(widget.title, style: const TextStyle(color: Colors.white70, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _FocusableActionBtn extends StatefulWidget {
  final IconData icon;
  final Color? iconColor;
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _FocusableActionBtn({
    required this.icon,
    this.iconColor,
    required this.label,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  State<_FocusableActionBtn> createState() => _FocusableActionBtnState();
}

class _FocusableActionBtnState extends State<_FocusableActionBtn> {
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
          transform: Matrix4.diagonal3Values(_isFocused ? 1.05 : 1.0, _isFocused ? 1.05 : 1.0, 1.0),
          transformAlignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: widget.isPrimary 
              ? (_isFocused ? AppTheme.primaryColor : Colors.white)
              : (_isFocused ? Colors.white24 : Colors.white10),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _isFocused ? Colors.white : Colors.transparent, width: 2),
            boxShadow: _isFocused ? [const BoxShadow(color: AppTheme.primaryColor, blurRadius: 10)] : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: widget.iconColor ?? (widget.isPrimary ? (_isFocused ? Colors.white : Colors.black) : Colors.white)),
              if (widget.label.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  widget.label,
                  style: TextStyle(
                    color: widget.isPrimary ? (_isFocused ? Colors.white : Colors.black) : Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}

class _ActorCard extends StatefulWidget {
  final String actorName;

  const _ActorCard({required this.actorName});

  @override
  State<_ActorCard> createState() => _ActorCardState();
}

class _ActorCardState extends State<_ActorCard> {
  String? _imageUrl;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final url = await TvMazeService.getActorImage(widget.actorName);
    if (mounted) {
      setState(() {
        _imageUrl = url;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _isLoading
                ? Container(color: Colors.grey[800], child: const Center(child: CupertinoActivityIndicator()))
                : (_imageUrl != null 
                    ? CachedNetworkImage(
                        imageUrl: _imageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorWidget: (c, u, e) => _buildFallback(),
                      )
                    : _buildFallback()),
            ),
          ),
          const SizedBox(height: 8),
          Text(widget.actorName, style: const TextStyle(color: Colors.white70, fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildFallback() {
    final initials = widget.actorName.isNotEmpty ? widget.actorName.substring(0, 1).toUpperCase() : '?';
    return Container(
      color: Colors.grey[800],
      width: double.infinity,
      child: Center(
        child: Text(initials, style: const TextStyle(color: Colors.white54, fontSize: 32, fontWeight: FontWeight.bold)),
      )
    );
  }
}
