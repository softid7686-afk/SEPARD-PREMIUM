import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../services/xtream_auth_service.dart';
import 'login_screen.dart';
import 'loading_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  double _opacity = 0.0;
  double _scale = 1.0;

  @override
  void initState() {
    super.initState();
    _startAnimation();
  }

  Future<void> _startAnimation() async {
    // Fade-In suave (1.5s)
    await Future.delayed(const Duration(milliseconds: 100));
    if (mounted) setState(() => _opacity = 1.0);
    
    // Mantener estático 1 segundo
    await Future.delayed(const Duration(milliseconds: 2500));
    
    // Escalado sutil y Fade-Out
    if (mounted) {
      setState(() {
        _scale = 1.2;
        _opacity = 0.0;
      });
    }

    // Esperar Fade out
    await Future.delayed(const Duration(milliseconds: 800));

    _checkSession();
  }

  Future<void> _checkSession() async {
    final creds = await XtreamAuthService.getStoredCredentials();
    if (!mounted) return;

    if (creds != null) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoadingScreen(),
          transitionDuration: const Duration(milliseconds: 600),
          transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginScreen(),
          transitionDuration: const Duration(milliseconds: 600),
          transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Apple iOS Premium Black
      body: Center(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 1500),
          curve: Curves.easeInOut,
          opacity: _opacity,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeIn,
            transform: Matrix4.diagonal3Values(_scale, _scale, 1.0),
            transformAlignment: Alignment.center,
            child: Text(
              'SEPARD',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: AppTheme.primaryColor,
                    fontSize: 72,
                    letterSpacing: 4.0,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
