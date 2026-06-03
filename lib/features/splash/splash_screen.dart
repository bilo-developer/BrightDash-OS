import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// BrightDash OS boot splash screen.
///
/// Minimal, elegant design inspired by the Winux boot mockup:
/// - Pure black background with subtle radial blue ambient
/// - "BrightDash OS" in primary color with soft text glow
/// - Spinner ring directly below the title
/// - Cycling system status messages at the bottom (pulse animation)
/// - Subtle scanline sweep effect
/// - Thin gradient bar at the very bottom edge
class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;
  final Duration duration;

  const SplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 10000),
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Main timeline (controls fade-in and fade-out)
  late AnimationController _timelineCtrl;
  // Spinner rotation
  late AnimationController _spinnerCtrl;
  // Scanline sweep
  late AnimationController _scanlineCtrl;
  // Status text pulse
  late AnimationController _pulseCtrl;

  // Animations
  late Animation<double> _contentFadeIn;
  late Animation<double> _fadeOut;

  // System messages
  static const _statusMessages = [
    'INITIALIZING KERNEL...',
    'LOADING SYSTEM DRIVERS...',
    'STARTING NETWORKING STACK...',
    'CHECKING FILESYSTEM INTEGRITY...',
    'MOUNTING LOCAL PARTITIONS...',
    'INITIALIZING USER SESSION...',
    'STARTING BRIGHTDASH SERVICES...',
    'READYING DISPLAY SERVER...',
  ];
  int _messageIndex = 0;
  Timer? _messageTimer;
  double _messageOpacity = 1.0;

  @override
  void initState() {
    super.initState();

    // Timeline
    _timelineCtrl = AnimationController(vsync: this, duration: widget.duration);

    // Spinner — continuous rotation
    _spinnerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();

    // Scanline — slow sweep top to bottom
    _scanlineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    // Pulse for status text
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    // Content fade in: 0% → 15% of timeline
    _contentFadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _timelineCtrl,
        curve: const Interval(0.0, 0.15, curve: Curves.easeOut),
      ),
    );

    // Fade out: 88% → 100%
    _fadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _timelineCtrl,
        curve: const Interval(0.88, 1.0, curve: Curves.easeIn),
      ),
    );

    // Cycle status messages every 2.5s
    _messageTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      _cycleMessage();
    });

    // Start timeline
    _timelineCtrl.forward().then((_) {
      widget.onFinished();
    });
  }

  void _cycleMessage() {
    // Fade out
    setState(() => _messageOpacity = 0.0);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _messageIndex = (_messageIndex + 1) % _statusMessages.length;
        _messageOpacity = 1.0;
      });
    });
  }

  @override
  void dispose() {
    _timelineCtrl.dispose();
    _spinnerCtrl.dispose();
    _scanlineCtrl.dispose();
    _pulseCtrl.dispose();
    _messageTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _timelineCtrl,
        _spinnerCtrl,
        _scanlineCtrl,
        _pulseCtrl,
      ]),
      builder: (context, _) {
        return DefaultTextStyle(
          style: const TextStyle(
            decoration: TextDecoration.none,
            color: Colors.white,
            fontFamily: 'Inter',
          ),
          child: Opacity(
            opacity: _fadeOut.value,
            child: Container(
              color: Colors.black,
              child: Stack(
                children: [
                  // ── Subtle radial ambient ──
                  Positioned.fill(
                    child: Opacity(
                      opacity: _contentFadeIn.value,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment.center,
                            radius: 0.7,
                            colors: [
                              context.theme.primaryContainer.withValues(
                                alpha: 0.03,
                              ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ── Scanline sweep ──
                  Positioned(
                    left: 0,
                    right: 0,
                    top:
                        _scanlineCtrl.value *
                        MediaQuery.of(context).size.height,
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            context.theme.primary.withOpacity(0.02),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ── Main content: Title + Spinner ──
                  Center(
                    child: Opacity(
                      opacity: _contentFadeIn.value,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Logo text with glow
                          Text(
                            'BrightDash OS',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 48,
                              fontWeight: FontWeight.w700,
                              color: context.theme.primary,
                              letterSpacing: -0.02 * 48,
                              decoration: TextDecoration.none,
                              shadows: [
                                Shadow(
                                  color: context.theme.primary.withValues(
                                    alpha: 0.3,
                                  ),
                                  blurRadius: 20,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Spinner ring
                          _buildSpinner(),
                        ],
                      ),
                    ),
                  ),

                  // ── Bottom status messages ──
                  Positioned(
                    bottom: 40,
                    left: 0,
                    right: 0,
                    child: Opacity(
                      opacity: _contentFadeIn.value,
                      child: Center(
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 300),
                          opacity:
                              _messageOpacity * (0.3 + _pulseCtrl.value * 0.5),
                          child: Text(
                            _statusMessages[_messageIndex],
                            style: TextStyle(
                              fontFamily: 'Geist',
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: context.theme.onSurfaceVariant.withValues(
                                alpha: 0.4,
                              ),
                              letterSpacing: 3.0,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ── Bottom gradient bar ──
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Opacity(
                      opacity: _contentFadeIn.value,
                      child: Container(
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              context.theme.primary.withOpacity(0.1),
                              context.theme.primary.withOpacity(0.5),
                              context.theme.primary.withOpacity(0.1),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.15, 0.5, 0.85, 1.0],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: context.theme.primary.withValues(
                                alpha: 0.2,
                              ),
                              blurRadius: 15,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSpinner() {
    return SizedBox(
      width: 40,
      height: 40,
      child: CustomPaint(
        painter: _SpinnerPainter(
          rotation: _spinnerCtrl.value * 2 * math.pi,
          color: context.theme.primaryContainer,
          trackColor: context.theme.primary.withOpacity(0.1),
        ),
      ),
    );
  }
}

/// Custom spinner that looks like the CSS border-top spinner ring.
class _SpinnerPainter extends CustomPainter {
  final double rotation;
  final Color color;
  final Color trackColor;

  _SpinnerPainter({
    required this.rotation,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 1;

    // Track ring
    final trackPaint =
        Paint()
          ..color = trackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
    canvas.drawCircle(center, radius, trackPaint);

    // Active arc (top quarter, rotated)
    final arcPaint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start at top
      math.pi / 2, // Quarter arc
      false,
      arcPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SpinnerPainter old) => old.rotation != rotation;
}
