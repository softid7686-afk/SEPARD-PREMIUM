import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/theme/app_theme.dart';
import '../services/ai_curation_service.dart';
import '../services/xtream_auth_service.dart';
import '../services/xtream_client_service.dart';
import '../widgets/tv_hero_arrow.dart';
import 'details_screen.dart';
import 'dart:ui';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';

Map<String, dynamic> _processSeriesData(List<dynamic> sourceData) {
  List<Map<String, dynamic>> safeSeries = [];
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
    
    safeSeries.add(item);
    
    String cat = item['category_name']?.toString().trim() ?? '';
    if (cat.isEmpty) {
      cat = item['category_id']?.toString().trim() ?? 'Series';
    }
    
    if (!grouped.containsKey(cat)) {
      grouped[cat] = [];
    }
    grouped[cat]!.add(item);
  }
  
  grouped.removeWhere((key, value) => value.length < 3 || key.toLowerCase() == 'null' || key.isEmpty);
  
  return {
    'safeSeries': safeSeries,
    'grouped': grouped,
  };
}

class SeriesTab extends StatefulWidget {
  final List<dynamic> seriesData;

  const SeriesTab({super.key, required this.seriesData});

  @override
  State<SeriesTab> createState() => _SeriesTabState();
}

class _SeriesTabState extends State<SeriesTab> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _heroItems = [];
  Map<String, List<dynamic>> _groupedSeries = {};
  late List<dynamic> _currentData;

  @override
  void initState() {
    super.initState();
    _currentData = widget.seriesData;
    _loadData();
  }

  Future<void> _loadData() async {
    final processed = await compute(_processSeriesData, _currentData);
    final safeSeries = processed['safeSeries'] as List<Map<String, dynamic>>;
    final grouped = processed['grouped'] as Map<String, List<Map<String, dynamic>>>;

    final hero = await AICurationService.getHeroCarouselItems([], safeSeries, type: 'series');

    if (mounted) {
      setState(() {
        _heroItems = hero;
        _groupedSeries = grouped;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleRefresh() async {
    final credentials = await XtreamAuthService.getStoredCredentials();
    if (credentials != null) {
      try {
        final newData = await XtreamClientService.fetchSeriesData(
          credentials['serverUrl']!,
          credentials['username']!,
          credentials['password']!,
        );
        if (newData.isNotEmpty && mounted) {
           AICurationService.clearCache();
           _currentData = newData;
           
           final prefs = await SharedPreferences.getInstance();
           await prefs.setString('cached_series_v2', json.encode(newData));
           
           await _loadData();
        }
      } catch (e) {
        debugPrint('Error refreshing series: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CupertinoActivityIndicator(radius: 20, color: Colors.white));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: AppTheme.primaryColor,
        backgroundColor: Colors.black,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
          SliverAppBar(
            backgroundColor: Colors.black.withValues(alpha: 0.5),
            flexibleSpace: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Container(color: Colors.transparent),
              ),
            ),
            pinned: true,
            title: const Text('Series', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            centerTitle: true,
            elevation: 0,
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_heroItems.isNotEmpty) _SeriesHeroCarousel(items: _heroItems),
                const SizedBox(height: 32),
                ..._groupedSeries.entries.map((entry) {
                  return _SeriesHorizontalScroller(
                    title: entry.key,
                    items: entry.value,
                  );
                }),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _SeriesHeroCarousel extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  const _SeriesHeroCarousel({required this.items});

  @override
  State<_SeriesHeroCarousel> createState() => _SeriesHeroCarouselState();
}

class _SeriesHeroCarouselState extends State<_SeriesHeroCarousel> {
  late PageController _pageController;
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }
  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 8), (timer) {
      if (widget.items.isNotEmpty) {
        int next = (_currentPage + 1) % widget.items.length;
        if (_pageController.hasClients) {
          _pageController.animateToPage(next, duration: const Duration(milliseconds: 800), curve: Curves.easeInOut);
        }
      }
    });
  }
  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _goToPrevious() {
    if (_currentPage > 0) {
      _pageController.previousPage(duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      _startTimer();
    } else {
      _pageController.animateToPage(widget.items.length - 1, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    }
  }

  void _goToNext() {
    if (_currentPage < widget.items.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      _startTimer();
    } else {
      _pageController.animateToPage(0, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.6,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemCount: widget.items.length,
            itemBuilder: (context, index) {
              final item = widget.items[index];
              final img = item['stream_icon'] ?? item['cover'] ?? '';
              final title = item['name'] ?? 'Serie';
              return _SeriesHeroItem(imageUrl: img, title: title, item: item, allItems: widget.items);
            },
          ),
          Positioned(
            left: 20,
            top: 0,
            bottom: 0,
            child: Center(
              child: TvHeroArrow(
                icon: Icons.arrow_back_ios_new,
                onTap: _goToPrevious,
              ),
            ),
          ),
          Positioned(
            right: 20,
            top: 0,
            bottom: 0,
            child: Center(
              child: TvHeroArrow(
                icon: Icons.arrow_forward_ios,
                onTap: _goToNext,
              ),
            ),
          ),
          Positioned(
             bottom: 16, left: 0, right: 0,
             child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.items.length,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 6,
                    width: _currentPage == index ? 20 : 6,
                    decoration: BoxDecoration(
                      color: _currentPage == index ? AppTheme.primaryColor : Colors.white54,
                      borderRadius: BorderRadius.circular(3),
                    )
                  )
                )
             ),
          )
        ],
      )
    );
  }
}

class _SeriesHeroItem extends StatelessWidget {
  final String imageUrl;
  final String title;
  final Map<String, dynamic> item;
  final List<dynamic> allItems;
  
  const _SeriesHeroItem({required this.imageUrl, required this.title, required this.item, required this.allItems});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CachedNetworkImage(
          imageUrl: imageUrl, fit: BoxFit.cover, alignment: Alignment.topCenter,
          errorWidget: (context, url, err) => Container(color: Colors.grey[900]),
        ),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter, end: Alignment.topCenter,
              colors: [AppTheme.backgroundColor, Colors.transparent], stops: [0.0, 0.5],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 32, color: Colors.white, shadows: [const Shadow(blurRadius: 10)]),
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Focus(
                      onFocusChange: (focused) {
                        if (focused) {
                          Scrollable.ensureVisible(
                            context,
                            duration: const Duration(milliseconds: 300),
                            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
                          );
                        }
                      },
                      onKeyEvent: (node, event) {
                        if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.select || event.logicalKey == LogicalKeyboardKey.enter)) {
                           Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsScreen(item: item, type: 'series', similarItems: allItems)));
                           return KeyEventResult.handled;
                        }
                        return KeyEventResult.ignored;
                      },
                      child: Builder(
                        builder: (context) {
                          final isFocused = Focus.of(context).hasFocus;
                          return GestureDetector(
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsScreen(item: item, type: 'series', similarItems: allItems)));
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              decoration: BoxDecoration(
                                 color: isFocused ? Colors.white : Colors.white.withValues(alpha: 0.8),
                                 borderRadius: BorderRadius.circular(12),
                                 border: Border.all(color: isFocused ? AppTheme.primaryColor : Colors.transparent, width: 2)
                              ),
                              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.play_arrow, color: Colors.black),
                                SizedBox(width: 8),
                                Text('Reproducir', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16))
                              ]),
                            ),
                          );
                        }
                      ),
                    ),
                  ]
                )
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SeriesHorizontalScroller extends StatelessWidget {
  final String title;
  final List<dynamic> items;

  const _SeriesHorizontalScroller({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return _SeriesCard(
                  title: item['name'] ?? 'Desconocida',
                  imageUrl: item['stream_icon'] ?? item['cover'] ?? '',
                  item: item,
                  allList: items,
                );
              },
            ),
          )
        ],
      )
    );
  }
}

class _SeriesCard extends StatefulWidget {
  final String title;
  final String imageUrl;
  final dynamic item;
  final List<dynamic> allList;
  const _SeriesCard({required this.title, required this.imageUrl, required this.item, required this.allList});
  @override
  State<_SeriesCard> createState() => _SeriesCardState();
}

class _SeriesCardState extends State<_SeriesCard> {
  bool _isFocused = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsScreen(item: widget.item, type: 'series', similarItems: widget.allList)));
      },
      child: Focus(
        onFocusChange: (f) {
           setState(() => _isFocused = f);
           if (f) Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 300));
        },
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.select || event.logicalKey == LogicalKeyboardKey.enter)) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsScreen(item: widget.item, type: 'series', similarItems: widget.allList)));
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 120,
          transform: Matrix4.diagonal3Values(_isFocused ? 1.05 : 1.0, _isFocused ? 1.05 : 1.0, 1.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _isFocused ? Colors.white : Colors.transparent, width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  imageUrl: widget.imageUrl,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, err) => Container(color: Colors.grey[800], child: const Icon(Icons.tv, color: Colors.grey)),
                ),
                if (_isFocused)
                  Container(
                    color: Colors.black.withValues(alpha: 0.7),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(8),
                    child: Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold), textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis),
                  )
              ]
            )
          )
        )
      )
    );
  }
}
