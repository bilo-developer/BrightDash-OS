import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/providers/lock_screen_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/theme/app_theme.dart';

/// Full-screen lock screen with animated clock and PIN numpad.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with TickerProviderStateMixin {
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _fadeController.dispose();
    _clockTimer?.cancel();
    super.dispose();
  }

  void _triggerShake() {
    _shakeController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<LockScreenProvider, ThemeProvider>(
      builder: (context, provider, themeProvider, _) {
        return Scaffold(
          backgroundColor: Colors.black, // Darken background behind wallpaper
          body: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Wallpaper background
              Image.asset(
                themeProvider.wallpaperPath,
                fit: BoxFit.cover,
              ),
              
              // 2. Heavy blur overlay like macOS
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                child: Container(
                  color: Colors.black.withOpacity(0.5), // Darken the blur to make text readable
                ),
              ),

              // 3. Lock Screen UI
              FadeTransition(
                opacity: _fadeAnimation,
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        // Clock display.
                        _buildClock(),
                        const SizedBox(height: 48),
                        // Lock icon.
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.theme.primaryContainer.withOpacity(0.2),
                            border: Border.all(
                              color: context.theme.primaryContainer.withOpacity(0.4),
                            ),
                          ),
                          child: Icon(
                            provider.isSetupMode
                                ? Icons.lock_open_rounded
                                : Icons.lock_rounded,
                            size: 32,
                            color: context.theme.primary, // Using primary theme color
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Prompt text.
                        Text(
                          provider.setupPrompt,
                          style: const TextStyle(
                            color: Colors.white, 
                            fontSize: 16, 
                            fontWeight: FontWeight.w500
                          ),
                        ),
                        const SizedBox(height: 32),
                        // PIN dots.
                        _buildPinDots(provider),
                        const SizedBox(height: 12),
                        // Error message.
                        _buildErrorMessage(provider),
                        const SizedBox(height: 24),
                        // Numpad.
                        _buildNumpad(provider),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildClock() {
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');
    final weekdays = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    final months = [
      'Oca',
      'Şub',
      'Mar',
      'Nis',
      'May',
      'Haz',
      'Tem',
      'Ağu',
      'Eyl',
      'Eki',
      'Kas',
      'Ara',
    ];
    final dateStr =
        '${weekdays[_now.weekday - 1]}, ${_now.day} ${months[_now.month - 1]} ${_now.year}';

    return Column(
      children: [
        Text(
          '$hour:$minute',
          style: TextStyle(color: context.theme.textPrimary, letterSpacing: 4),
        ),
        const SizedBox(height: 4),
        Text(dateStr, style: TextStyle(color: context.theme.textSecondary)),
      ],
    );
  }

  Widget _buildPinDots(LockScreenProvider provider) {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        final offset = sin(_shakeAnimation.value * pi * 4) * 12;
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(LockScreenProvider.pinLength, (i) {
          final filled = i < provider.inputLength;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: filled ? 16 : 14,
            height: filled ? 16 : 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? context.theme.accentBlue : Colors.transparent,
              border: Border.all(
                color:
                    filled
                        ? context.theme.accentBlue
                        : context.theme.borderAccent,
                width: 2,
              ),
              boxShadow:
                  filled
                      ? [
                        BoxShadow(
                          color: context.theme.accentBlue.withOpacity(0.4),
                          blurRadius: 8,
                        ),
                      ]
                      : null,
            ),
          );
        }),
      ),
    );
  }

  Widget _buildErrorMessage(LockScreenProvider provider) {
    if (provider.errorMessage.isEmpty) return const SizedBox(height: 20);
    return SizedBox(
      height: 20,
      child: Text(
        provider.errorMessage,
        style: TextStyle(
          color: context.theme.accentRed,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildNumpad(LockScreenProvider provider) {
    final isDisabled = provider.isLockedOut;

    Widget numButton(String label) {
      return Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap:
                isDisabled
                    ? null
                    : () {
                      provider.addDigit(label);
                      // Trigger shake on wrong PIN.
                      if (provider.errorMessage.isNotEmpty &&
                          provider.inputLength == 0) {
                        _triggerShake();
                      }
                    },
            borderRadius: BorderRadius.circular(40),
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    isDisabled
                        ? context.theme.surfaceDark
                        : context.theme.surfaceMedium,
                border: Border.all(color: context.theme.borderSubtle),
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w300,
                    color:
                        isDisabled
                            ? context.theme.textMuted
                            : context.theme.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget actionButton(IconData icon, VoidCallback? onTap) {
      return Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(40),
            child: SizedBox(
              width: 72,
              height: 72,
              child: Center(
                child: Icon(icon, size: 28, color: context.theme.textSecondary),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [numButton('1'), numButton('2'), numButton('3')],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [numButton('4'), numButton('5'), numButton('6')],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [numButton('7'), numButton('8'), numButton('9')],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            actionButton(
              Icons.close_rounded,
              isDisabled ? null : () => provider.clearInput(),
            ),
            numButton('0'),
            actionButton(
              Icons.backspace_rounded,
              isDisabled
                  ? null
                  : () {
                    provider.removeDigit();
                  },
            ),
          ],
        ),
        if (provider.isLockedOut) ...[
          const SizedBox(height: 16),
          _LockoutTimer(provider: provider),
        ],
      ],
    );
  }
}

/// Shows countdown timer during lockout period.
class _LockoutTimer extends StatefulWidget {
  final LockScreenProvider provider;
  const _LockoutTimer({required this.provider});

  @override
  State<_LockoutTimer> createState() => _LockoutTimerState();
}

class _LockoutTimerState extends State<_LockoutTimer> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.provider.lockoutRemaining;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: context.theme.accentRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(context.theme.radiusMd),
        border: Border.all(color: context.theme.accentRed.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, color: context.theme.accentRed, size: 18),
          const SizedBox(width: 8),
          Text(
            '${remaining}s bekleniyor...',
            style: TextStyle(
              color: context.theme.accentRed,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
