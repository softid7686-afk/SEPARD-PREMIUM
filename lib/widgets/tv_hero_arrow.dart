import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';

class TvHeroArrow extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  
  const TvHeroArrow({super.key, required this.icon, required this.onTap});

  @override
  State<TvHeroArrow> createState() => _TvHeroArrowState();
}

class _TvHeroArrowState extends State<TvHeroArrow> {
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
          padding: EdgeInsets.all(_isFocused ? 12 : 8),
          decoration: BoxDecoration(
            color: _isFocused ? AppTheme.primaryColor : Colors.black45,
            shape: BoxShape.circle,
            border: Border.all(color: _isFocused ? Colors.white : Colors.transparent, width: 2),
            boxShadow: _isFocused ? [const BoxShadow(color: AppTheme.primaryColor, blurRadius: 15)] : [],
          ),
          child: Icon(
            widget.icon,
            color: Colors.white,
            size: _isFocused ? 48 : 32,
          ),
        ),
      ),
    );
  }
}
