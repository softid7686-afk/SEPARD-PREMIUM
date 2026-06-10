import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PinDialog extends StatefulWidget {
  final String title;
  final bool isSettingPin;

  const PinDialog({super.key, required this.title, this.isSettingPin = false});

  @override
  State<PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<PinDialog> {
  String _pin = '';

  void _onDigitPressed(String digit) {
    if (_pin.length < 4) {
      setState(() {
        _pin += digit;
      });
      if (_pin.length == 4) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            Navigator.of(context).pop(_pin);
          }
        });
      }
    }
  }

  void _onDeletePressed() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: const Color(0xFF141414), // Netflix dark
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.withValues(alpha: 0.5), width: 2),
          boxShadow: [
            BoxShadow(color: Colors.red.withValues(alpha: 0.1), blurRadius: 20, spreadRadius: 5),
            const BoxShadow(color: Colors.black54, blurRadius: 10),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (widget.isSettingPin) ...[
              const SizedBox(height: 8),
              const Text(
                'Ingresa un PIN de 4 dígitos',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],
            const SizedBox(height: 24),
            // Pin dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  height: 16,
                  width: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index < _pin.length ? Colors.red : Colors.transparent,
                    border: Border.all(color: Colors.red, width: 2),
                  ),
                );
              }),
            ),
            const SizedBox(height: 32),
            // Numpad
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1.5,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: 12,
              itemBuilder: (context, index) {
                if (index == 9) return const SizedBox.shrink(); // Empty bottom-left
                if (index == 11) {
                  return _NumpadButton(
                    onTap: _onDeletePressed,
                    child: const Icon(Icons.backspace, color: Colors.white, size: 20),
                  );
                }
                final digit = index == 10 ? '0' : '${index + 1}';
                return _NumpadButton(
                  onTap: () => _onDigitPressed(digit),
                  child: Text(
                    digit,
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NumpadButton extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;

  const _NumpadButton({required this.onTap, required this.child});

  @override
  State<_NumpadButton> createState() => _NumpadButtonState();
}

class _NumpadButtonState extends State<_NumpadButton> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (f) => setState(() => _isFocused = f),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          transform: Matrix4.diagonal3Values(_isFocused ? 1.1 : 1.0, _isFocused ? 1.1 : 1.0, 1.0),
          decoration: BoxDecoration(
            color: _isFocused ? Colors.red.withValues(alpha: 0.8) : Colors.white12,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _isFocused ? Colors.white : Colors.transparent, width: 2),
          ),
          child: Center(
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
