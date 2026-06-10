import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';
import 'dart:async';
import '../core/theme/app_theme.dart';
import '../services/ai_curation_service.dart';
import '../widgets/tv_hero_arrow.dart';
import 'details_screen.dart';

class HomeTab extends StatefulWidget {
  final List<dynamic> vodData;
  final List<dynamic> seriesData;

  const HomeTab({
    super.key,
    required this.vodData,
    required this.seriesData,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _heroItems = [];
  List<Map<String, dynamic>> _aiCategories = [];

  @override
  void initState() {
    super.initState();
    _loadAIPersonalization();
  }

  Future<void> _loadAIPersonalization({bool forceRefresh = false}) async {
    if (forceRefresh) {
      AICurationService.clearCache();
      if (mounted) {
        setState(() {
          _isLoading = true;
        });
      }
    }

    final hero = await AICurationService.getHeroCarouselItems(widget.vodData, widget.seriesData);
    final categories = await AICurationService.getPersonalizedCategories(widget.vodData, widget.seriesData);
    
    if (mounted) {
      setState(() {
        _heroItems = hero;
        _aiCategories = categories;
        _isLoading = false;
      });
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
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CupertinoActivityIndicator(radius: 20, color: Colors.white),
                  SizedBox(height: 16),
                  Text('Preparando tu inicio...', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.normal, decoration: TextDecoration.none)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadAIPersonalization(forceRefresh: true);
        },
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
            title: const Text(
              'SEPARD IPTV',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20, letterSpacing: 1.5),
            ),
            centerTitle: true,
            elevation: 0,
          ),
          CupertinoSliverRefreshControl(
            onRefresh: () => _loadAIPersonalization(forceRefresh: true),
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HERO CAROUSEL
                _HeroCarousel(items: _heroItems),
                const SizedBox(height: 32),
                
                // AI CATEGORIES
                ..._aiCategories.map((category) {
                  return _HorizontalScrollRow(
                    title: category['title'],
                    items: category['items'],
                    isSpecial: category['isSpecial'],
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

class _HeroCarousel extends StatefulWidget {
  final List<Map<String, dynamic>> items;

  const _HeroCarousel({required this.items});

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  late PageController _pageController;
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 7), (timer) {
      if (widget.items.isNotEmpty) {
        int nextPage = (_currentPage + 1) % widget.items.length;
        if (_pageController.hasClients) {
          _pageController.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeInOut,
          );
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
      _startTimer(); // Reset timer
    } else {
      _pageController.animateToPage(widget.items.length - 1, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    }
  }

  void _goToNext() {
    if (_currentPage < widget.items.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      _startTimer(); // Reset timer
    } else {
      _pageController.animateToPage(0, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.65,
      width: double.infinity,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemCount: widget.items.length,
            itemBuilder: (context, index) {
              final item = widget.items[index];
              final imageUrl = item['stream_icon'] ?? item['cover'] ?? '';
              final title = item['name'] ?? 'Destacado';

              return _HeroItem(
                imageUrl: imageUrl,
                title: title,
                item: item,
                allItems: widget.items,
              );
            },
          ),
          
          // Navigation Arrows (Only visible with mouse/touch, D-Pad uses focus)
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

          // Dots Indicator
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                widget.items.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4.0),
                  height: 8.0,
                  width: _currentPage == index ? 24.0 : 8.0,
                  decoration: BoxDecoration(
                    color: _currentPage == index ? AppTheme.primaryColor : Colors.white38,
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroItem extends StatelessWidget {
  final String imageUrl;
  final String title;
  final Map<String, dynamic> item;
  final List<dynamic> allItems;

  const _HeroItem({required this.imageUrl, required this.title, required this.item, required this.allItems});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CachedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorWidget: (context, url, err) => Container(color: Colors.grey[900]),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                AppTheme.backgroundColor,
                AppTheme.backgroundColor.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.6],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.of(context).size.width > 600 ? 80.0 : 24.0, 
              vertical: 48.0
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE50914),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: const Text('IA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                    const Text('RECOMENDACIÓN', style: TextStyle(color: Colors.white, fontSize: 12, letterSpacing: 2.0, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    fontSize: MediaQuery.of(context).size.width > 600 ? 56 : 36,
                    color: Colors.white,
                    shadows: [const Shadow(color: Colors.black, blurRadius: 10)],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    const Text('98% coincidencia', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      color: Colors.white24,
                      child: const Text('+16', style: TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                    const Text('HD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _HeroFocusableButton(
                      onTap: () {
                        final type = item['series_id'] != null ? 'series' : 'vod';
                        Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsScreen(item: item, type: type, similarItems: allItems)));
                      },
                      label: 'Reproducir',
                      icon: Icons.play_arrow,
                      isPrimary: true,
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroFocusableButton extends StatefulWidget {
  final VoidCallback onTap;
  final String label;
  final IconData icon;
  final bool isPrimary;

  const _HeroFocusableButton({
    required this.onTap,
    required this.label,
    required this.icon,
    this.isPrimary = true,
  });

  @override
  State<_HeroFocusableButton> createState() => _HeroFocusableButtonState();
}

class _HeroFocusableButtonState extends State<_HeroFocusableButton> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) {
        setState(() => _isFocused = focused);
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
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: widget.isPrimary 
                      ? (_isFocused ? Colors.white : Colors.white.withValues(alpha: 0.85))
                      : (_isFocused ? Colors.white.withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.15)),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _isFocused ? Colors.white : Colors.white.withValues(alpha: 0.2), width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, color: widget.isPrimary ? Colors.black : Colors.white, size: 28),
                    const SizedBox(width: 8),
                    Text(
                      widget.label,
                      style: TextStyle(
                        color: widget.isPrimary ? Colors.black : Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class _HorizontalScrollRow extends StatelessWidget {
  final String title;
  final List<dynamic> items;
  final bool isSpecial;

  const _HorizontalScrollRow({required this.title, required this.items, this.isSpecial = false});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48.0),
            child: Row(
              children: [
                if (isSpecial) ...[
                  const Icon(Icons.emoji_events, color: Colors.amber, size: 28),
                  const SizedBox(width: 8),
                ],
                Text(
                  title,
                  style: TextStyle(
                    color: isSpecial ? Colors.amber : Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    shadows: isSpecial ? [const Shadow(color: Colors.amberAccent, blurRadius: 15)] : [],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: isSpecial ? 260 : 220, // Special categories are slightly taller
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 40.0),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final name = item['name'] ?? 'Unknown';
                final icon = item['stream_icon'] ?? item['cover'] ?? '';
                final type = item['series_id'] != null ? 'series' : 'vod';

                return _TvPosterCard(
                  title: name,
                  imageUrl: icon,
                  isSpecial: isSpecial,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsScreen(item: item, type: type, similarItems: items)));
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TvPosterCard extends StatefulWidget {
  final String title;
  final String imageUrl;
  final VoidCallback onTap;
  final bool isSpecial;

  const _TvPosterCard({required this.title, required this.imageUrl, required this.onTap, this.isSpecial = false});

  @override
  State<_TvPosterCard> createState() => _TvPosterCardState();
}

class _TvPosterCardState extends State<_TvPosterCard> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) {
        setState(() => _isFocused = focused);
        if (focused) Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 300));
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
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack, // Playful bounce
          transform: Matrix4.translationValues(0.0, _isFocused ? -10.0 : 0.0, 0.0)..multiply(Matrix4.diagonal3Values(_isFocused ? (widget.isSpecial ? 1.15 : 1.10) : 1.0, _isFocused ? (widget.isSpecial ? 1.15 : 1.10) : 1.0, 1.0)),
          margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 16.0),
          width: widget.isSpecial ? 160 : 140, 
          decoration: BoxDecoration(
            color: AppTheme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isFocused ? (widget.isSpecial ? Colors.amber : Colors.white) : Colors.transparent,
              width: _isFocused ? 3.0 : 0.0,
            ),
            boxShadow: _isFocused 
              ? [BoxShadow(color: widget.isSpecial ? Colors.amber.withValues(alpha: 0.6) : Colors.black54, blurRadius: 20, spreadRadius: 5)] 
              : [const BoxShadow(color: Colors.black45, blurRadius: 5)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  imageUrl: widget.imageUrl,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, err) => const Center(child: Icon(Icons.movie, color: Colors.grey, size: 48)),
                  placeholder: (context, url) => Container(color: Colors.grey[900]),
                ),
                // Oscurecimiento y Gradiente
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
                // Mostrar título y tags cuando se enfoca (Útil para D-Pad)
                if (_isFocused || widget.isSpecial)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.isSpecial && _isFocused)
                            Container(
                               margin: const EdgeInsets.only(bottom: 4.0),
                               padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                               color: Colors.amber,
                               child: const Text('DESTACADO', style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold)),
                            ),
                          Text(
                            widget.title,
                            style: TextStyle(
                              color: widget.isSpecial && _isFocused ? Colors.amber : Colors.white, 
                              fontSize: widget.isSpecial ? 14 : 12, 
                              fontWeight: FontWeight.bold
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.left,
                          ),
                        ],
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

