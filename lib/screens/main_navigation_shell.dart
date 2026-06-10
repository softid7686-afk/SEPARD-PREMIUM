import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'home_tab.dart';
import 'movies_tab.dart';
import 'series_tab.dart';
import 'live_tv_tab.dart';
import 'search_tab.dart';
import 'profile_tab.dart';
import '../core/theme/app_theme.dart';

class MainNavigationShell extends StatefulWidget {
  final List<dynamic> liveData;
  final List<dynamic> vodData;
  final List<dynamic> seriesData;

  const MainNavigationShell({
    super.key,
    required this.liveData,
    required this.vodData,
    required this.seriesData,
  });

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();

    _tabs = [
      HomeTab(vodData: widget.vodData, seriesData: widget.seriesData),
      MoviesTab(vodData: widget.vodData),
      SeriesTab(seriesData: widget.seriesData),
      LiveTvTab(liveData: widget.liveData),
      SearchTab(vodData: widget.vodData, seriesData: widget.seriesData),
      ProfileTab(liveData: widget.liveData, vodData: widget.vodData, seriesData: widget.seriesData),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isTvOrLandscape = constraints.maxWidth > constraints.maxHeight || constraints.maxWidth > 600;

        if (isTvOrLandscape) {
          // Diseño Android TV o Horizontal Ancho (NavigationRail)
          return Scaffold(
            backgroundColor: AppTheme.backgroundColor,
            body: Row(
              children: [
                _TvNavigationMenu(
                  selectedIndex: _currentIndex,
                  onSelected: _onItemTapped,
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _tabs[_currentIndex],
                  ),
                ),
              ],
            ),
          );
        }

        // Diseño Smartphone Vertical (iOS Cupertino Style Glass Navbar)
        return Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          extendBody: true, // This allows the content to scroll behind the transparent nav bar
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _tabs[_currentIndex],
          ),
          bottomNavigationBar: _CupertinoGlassNavBar(
            currentIndex: _currentIndex,
            onTap: _onItemTapped,
          ),
        );
      },
    );
  }
}

class _CupertinoGlassNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _CupertinoGlassNavBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 24),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavBarItem(
                  icon: currentIndex == 0 ? Icons.home : Icons.home_outlined,
                  label: 'Inicio',
                  isSelected: currentIndex == 0,
                  onTap: () => onTap(0),
                ),
                _NavBarItem(
                  icon: currentIndex == 1 ? Icons.movie : Icons.movie_outlined,
                  label: 'Cine',
                  isSelected: currentIndex == 1,
                  onTap: () => onTap(1),
                ),
                _NavBarItem(
                  icon: currentIndex == 2 ? Icons.tv : Icons.tv_outlined,
                  label: 'Series',
                  isSelected: currentIndex == 2,
                  onTap: () => onTap(2),
                ),
                _NavBarItem(
                  icon: currentIndex == 3 ? Icons.live_tv : Icons.live_tv_outlined,
                  label: 'Vivo',
                  isSelected: currentIndex == 3,
                  onTap: () => onTap(3),
                ),
                _NavBarItem(
                  icon: currentIndex == 4 ? Icons.search : Icons.search_outlined,
                  label: 'Buscar',
                  isSelected: currentIndex == 4,
                  onTap: () => onTap(4),
                ),
                _NavBarItem(
                  icon: currentIndex == 5 ? Icons.person : Icons.person_outline,
                  label: 'Perfil',
                  isSelected: currentIndex == 5,
                  onTap: () => onTap(5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({required this.icon, required this.label, required this.isSelected, required this.onTap});

  @override
  State<_NavBarItem> createState() => _NavBarItemState();
}

class _NavBarItemState extends State<_NavBarItem> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (f) => setState(() => _isFocused = f),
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _isFocused ? Colors.white.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _isFocused ? Colors.white : Colors.transparent, 
              width: 1
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                color: widget.isSelected || _isFocused ? Colors.white : const Color(0xFF999999),
                size: 24,
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  color: widget.isSelected || _isFocused ? Colors.white : const Color(0xFF999999),
                  fontSize: 10,
                  fontWeight: widget.isSelected ? FontWeight.bold : FontWeight.w500,
                ),
                child: Text(widget.label),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _TvNavigationMenu extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _TvNavigationMenu({
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  State<_TvNavigationMenu> createState() => _TvNavigationMenuState();
}

class _TvNavigationMenuState extends State<_TvNavigationMenu> {
  bool _isMenuExpanded = false;

  void _onFocusMenu(bool isFocused) {
    setState(() {
      _isMenuExpanded = isFocused;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: _onFocusMenu,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isMenuExpanded = true),
        onExit: (_) => setState(() => _isMenuExpanded = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.fastOutSlowIn,
          width: _isMenuExpanded ? 240 : 80,
          color: const Color(0xFF141414).withValues(alpha: 0.9), // Netflix Dark Sidebar
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 48),
              // Logo
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _isMenuExpanded ? 'SEPARD' : 'S',
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        color: AppTheme.primaryColor,
                        fontSize: _isMenuExpanded ? 32 : 32,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                ),
              ),
              const SizedBox(height: 48),
              Expanded(
                child: ListView(
                  children: [
                    _TvMenuItem(
                      icon: Icons.home,
                      label: 'Inicio',
                      isSelected: widget.selectedIndex == 0,
                      isExpanded: _isMenuExpanded,
                      onTap: () => widget.onSelected(0),
                    ),
                    _TvMenuItem(
                      icon: Icons.movie,
                      label: 'Películas',
                      isSelected: widget.selectedIndex == 1,
                      isExpanded: _isMenuExpanded,
                      onTap: () => widget.onSelected(1),
                    ),
                    _TvMenuItem(
                      icon: Icons.tv,
                      label: 'Series',
                      isSelected: widget.selectedIndex == 2,
                      isExpanded: _isMenuExpanded,
                      onTap: () => widget.onSelected(2),
                    ),
                    _TvMenuItem(
                      icon: Icons.live_tv,
                      label: 'En Vivo',
                      isSelected: widget.selectedIndex == 3,
                      isExpanded: _isMenuExpanded,
                      onTap: () => widget.onSelected(3),
                    ),
                    _TvMenuItem(
                      icon: Icons.search,
                      label: 'Buscar',
                      isSelected: widget.selectedIndex == 4,
                      isExpanded: _isMenuExpanded,
                      onTap: () => widget.onSelected(4),
                    ),
                    const SizedBox(height: 24),
                    _TvMenuItem(
                      icon: Icons.person,
                      label: 'Perfil / Ajustes',
                      isSelected: widget.selectedIndex == 5,
                      isExpanded: _isMenuExpanded,
                      onTap: () => widget.onSelected(5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TvMenuItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool isExpanded;
  final VoidCallback onTap;

  const _TvMenuItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  State<_TvMenuItem> createState() => _TvMenuItemState();
}

class _TvMenuItemState extends State<_TvMenuItem> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) {
        setState(() => _isFocused = focused);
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
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: _isFocused ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _isFocused ? Colors.white : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                color: _isFocused ? Colors.black : (widget.isSelected ? Colors.white : const Color(0xFF737373)),
                size: 24,
              ),
              if (widget.isExpanded) ...[
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      color: _isFocused ? Colors.black : (widget.isSelected ? Colors.white : const Color(0xFF737373)),
                      fontSize: 16,
                      fontWeight: widget.isSelected || _isFocused ? FontWeight.bold : FontWeight.normal,
                    ),
                    maxLines: 1,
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
