import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';
import '../services/xtream_auth_service.dart';
import 'loading_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _login() async {
    final user = _userController.text.trim();
    final pass = _passController.text.trim();

    if (user.isEmpty || pass.isEmpty) {
      setState(() => _errorMessage = 'Usuario y Contraseña son requeridos.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final error = await XtreamAuthService.authenticate(user, pass);

    if (error == null) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoadingScreen(),
          transitionDuration: const Duration(milliseconds: 500),
          transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
        ),
      );
    } else {
      if (!mounted) return;
      setState(() {
        _errorMessage = error;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Netflix Black
      body: Stack(
        children: [
          // Netflix Style Logo at top left
          Positioned(
            top: 48,
            left: 48,
            child: Text(
              'SEPARD',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: AppTheme.primaryColor,
                    fontSize: 42,
                    shadows: [const Shadow(color: Colors.black54, blurRadius: 10, offset: Offset(2, 2))],
                  ),
            ),
          ),
          
          Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Container(
                  width: 400,
                  padding: const EdgeInsets.all(48),
                  decoration: BoxDecoration(
                    // Oscuro semitransparente como Netflix login box
                    color: Colors.black.withValues(alpha: 0.75), 
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Iniciar Sesión',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                      ),
                      const SizedBox(height: 32),
                      
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE87C03),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],

                      _FocusableTextField(
                        controller: _userController,
                        hintText: 'Usuario',
                        enabled: !_isLoading,
                      ),
                      const SizedBox(height: 16),
                      _FocusableTextField(
                        controller: _passController,
                        hintText: 'Contraseña',
                        obscureText: true,
                        enabled: !_isLoading,
                        onSubmitted: (_) => _login(),
                      ),
                      const SizedBox(height: 48),
                      
                      _isLoading
                          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                          : _FocusableSubmitButton(
                              label: 'INICIAR SESIÓN',
                              onPressed: _login,
                            ),
                    ],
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

class _FocusableTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final bool obscureText;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  const _FocusableTextField({
    required this.controller,
    required this.hintText,
    this.obscureText = false,
    this.enabled = true,
    this.onSubmitted,
  });

  @override
  State<_FocusableTextField> createState() => _FocusableTextFieldState();
}

class _FocusableTextFieldState extends State<_FocusableTextField> {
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
      // Crecer al 5% al enfocar con D-Pad (Regla 2 paso 3)
      transform: Matrix4.diagonal3Values(_isFocused ? 1.05 : 1.0, _isFocused ? 1.05 : 1.0, 1.0),
      transformAlignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF333333),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: _isFocused ? AppTheme.primaryColor : Colors.transparent,
          width: 2,
        ),
        boxShadow: _isFocused ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 8)] : [],
      ),
      child: TextField(
        focusNode: _focusNode,
        controller: widget.controller,
          obscureText: widget.obscureText,
          enabled: widget.enabled,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          cursorColor: AppTheme.primaryColor,
          textInputAction: widget.onSubmitted != null ? TextInputAction.done : TextInputAction.next,
          onSubmitted: widget.onSubmitted,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: const TextStyle(color: Color(0xFF8C8C8C)),
            border: InputBorder.none,
            focusedBorder: InputBorder.none,
            enabledBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
        ),
    );
  }
}

class _FocusableSubmitButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;

  const _FocusableSubmitButton({required this.label, required this.onPressed});

  @override
  State<_FocusableSubmitButton> createState() => _FocusableSubmitButtonState();
}

class _FocusableSubmitButtonState extends State<_FocusableSubmitButton> {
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
          widget.onPressed();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          // Crecer al 5% al enfocar con D-Pad
          transform: Matrix4.diagonal3Values(_isFocused ? 1.05 : 1.0, _isFocused ? 1.05 : 1.0, 1.0),
          transformAlignment: Alignment.center,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: _isFocused ? Colors.white : Colors.transparent,
              width: 2,
            ),
            boxShadow: _isFocused ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.5), blurRadius: 10)] : [],
          ),
          child: Center(
            child: Text(
              widget.label,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontSize: 18),
            ),
          ),
        ),
      ),
    );
  }
}

