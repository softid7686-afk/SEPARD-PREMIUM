import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/theme/app_theme.dart';
import 'details_screen.dart';
import 'video_player_screen.dart';

List<dynamic> _processSearchData(List<dynamic> sourceData) {
  return sourceData.where((item) {
    if (item is! Map) return false;
    final name = (item['name'] ?? '').toString().toLowerCase();
    if (name.contains('18+') || name.contains('xxx') || name.contains('adult') || 
        name.contains('porno') || name.contains('hot') || name.contains('playboy') || 
        name.contains('cam') || name.contains('onlyfans')) {
      return false;
    }
    return true;
  }).toList();
}

class SearchTab extends StatefulWidget {
  final List<dynamic> vodData;
  final List<dynamic> seriesData;

  const SearchTab({super.key, required this.vodData, required this.seriesData});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _allData = [];
  List<dynamic> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _prepareData();
  }

  Future<void> _prepareData() async {
    final combined = [...widget.vodData, ...widget.seriesData];
    final safe = await compute(_processSearchData, combined);
    if (mounted) {
      setState(() {
        _allData = safe;
      });
    }
  }

  void _onSearchChanged(String query) {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    
    final lowerQuery = query.toLowerCase();
    setState(() {
      _searchResults = _allData.where((item) {
        final name = (item['name'] ?? '').toString().toLowerCase();
        return name.contains(lowerQuery);
      }).take(50).toList(); // Limitar a 50 resultados para rendimiento
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48.0, vertical: 24.0),
        child: Column(
          children: [
            _FocusableSearchField(
              controller: _searchController,
              onChanged: _onSearchChanged,
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _searchResults.isEmpty && _searchController.text.isNotEmpty
                  ? const Center(child: Text('No se encontraron resultados.', style: TextStyle(color: Colors.grey, fontSize: 18)))
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        int crossAxisCount = constraints.maxWidth > 800 ? 6 : (constraints.maxWidth > 600 ? 4 : 3);
                        return GridView.builder(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount, 
                            childAspectRatio: 0.66,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                          ),
                          itemCount: _searchResults.length,
                          itemBuilder: (context, index) {
                            final item = _searchResults[index];
                            final name = item['name'] ?? 'Unknown';
                            final icon = item['stream_icon'] ?? item['cover'] ?? '';
                            final type = item.containsKey('stream_type') ? 'live' : (item.containsKey('episode') ? 'series' : 'vod');

                            return _SearchPosterCard(item: item, type: type, title: name, imageUrl: icon);
                          },
                        );
                      }
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusableSearchField extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _FocusableSearchField({required this.controller, required this.onChanged});

  @override
  State<_FocusableSearchField> createState() => _FocusableSearchFieldState();
}

class _FocusableSearchFieldState extends State<_FocusableSearchField> {
  bool _isFocused = false;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 60,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _isFocused ? Colors.white : Colors.white.withValues(alpha: 0.1), width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: TextField(
            focusNode: _focusNode,
              controller: widget.controller,
              onChanged: widget.onChanged,
              style: const TextStyle(color: Colors.white, fontSize: 18),
              cursorColor: Colors.white,
              decoration: const InputDecoration(
                hintText: 'Títulos, películas o series...',
                hintStyle: TextStyle(color: Colors.grey),
                prefixIcon: Icon(Icons.search, color: Colors.grey, size: 28),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              ),
            ),
          ),
        ),
    );
  }
}

class _SearchPosterCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final String type;
  final String title;
  final String imageUrl;

  const _SearchPosterCard({required this.item, required this.type, required this.title, required this.imageUrl});

  @override
  State<_SearchPosterCard> createState() => _SearchPosterCardState();
}

class _SearchPosterCardState extends State<_SearchPosterCard> {
  bool _isFocused = false;

  void _onTap() {
    if (widget.type == 'live') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerScreen(item: widget.item, type: widget.type)));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsScreen(item: widget.item, type: widget.type, similarItems: const [])));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) {
        setState(() => _isFocused = focused);
        if (focused) Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 300));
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
          decoration: BoxDecoration(
            color: AppTheme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _isFocused ? Colors.white : Colors.transparent, width: 3),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CachedNetworkImage(
                    imageUrl: widget.imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: (context, url, err) => const Center(child: Icon(Icons.movie, color: Colors.grey)),
                    placeholder: (context, url) => Container(color: Colors.grey[900]),
                  ),
                ),
                if (_isFocused)
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      color: Colors.black87,
                      child: Text(
                        widget.title,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
