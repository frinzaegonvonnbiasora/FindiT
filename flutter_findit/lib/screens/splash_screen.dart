import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  final Widget nextScreen;

  const SplashScreen({
    super.key,
    required this.nextScreen,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _badgeScaleFade;
  late final Animation<double> _searchProgress;
  late final Animation<double> _textFade;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2300),
    );

    // 1. Rounded-square badge & globe appear smoothly
    _badgeScaleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.25, curve: Curves.easeOutCubic),
    );

    // 2. Magnifying glass scans across the globe and locks into bottom-right
    _searchProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 0.82, curve: Curves.easeInOutSine),
    );

    // 3. Wordmark & tagline fade in alongside the scan
    _textFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.28, 0.65, curve: Curves.easeOut),
    );

    _controller.forward();

    _navTimer = Timer(const Duration(milliseconds: 2650), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 520),
          pageBuilder: (_, __, ___) => widget.nextScreen,
          transitionsBuilder: (_, animation, __, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOutCubic,
            );
            return FadeTransition(opacity: curved, child: child);
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060B17),
      body: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Smooth multi-stop ambient spotlight behind the emblem (minimizes 8-bit banding)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.0, -0.08),
                    radius: 0.58,
                    colors: [
                      const Color(0xFF0057FF).withValues(alpha: 0.16),
                      const Color(0xFF0E45B5).withValues(alpha: 0.11),
                      const Color(0xFF1E3A8A).withValues(alpha: 0.065),
                      const Color(0xFF0F244D).withValues(alpha: 0.032),
                      const Color(0xFF09142B).withValues(alpha: 0.012),
                      const Color(0xFF060B17),
                    ],
                    stops: const [0.0, 0.22, 0.44, 0.66, 0.84, 1.0],
                  ),
                ),
              ),
            ),

            // Centered brand emblem + typography
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final badgeVal = _badgeScaleFade.value;
                        return Opacity(
                          opacity: badgeVal,
                          child: Transform.scale(
                            scale: 0.88 + (0.12 * badgeVal),
                            child: _AnimatedFindItLogo(
                              size: 108,
                              progress: _searchProgress.value,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    FadeTransition(
                      opacity: _textFade,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'FindIt',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Campus Lost & Found. Reunited Faster.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two-layer vector widget matching the FindIt royal-blue app icon:
/// Layer 1: Royal blue (#0057FF) rounded-square container + white globe silhouette
/// Layer 2: Foreground white magnifying glass orbiting across the globe before
///          locking into the bottom-right corner.
class _AnimatedFindItLogo extends StatelessWidget {
  final double size;
  final double progress;

  const _AnimatedFindItLogo({
    required this.size,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    // Damped figure-eight / curved scan trajectory that decays to (0, 0)
    // at progress == 1.0 (bottom-right resting position).
    final damp = math.pow(1.0 - progress, 1.65).toDouble();
    final theta = progress * math.pi * 2.2;

    // Sweeps up-left across the globe continents, then curves back to bottom-right
    final dx = (-16.0 * math.sin(theta * 0.85) - 10.0 * (1.0 - progress)) * damp;
    final dy = (-14.0 * math.sin(theta) - 8.0 * (1.0 - progress)) * damp;

    // Subtle search tilt (in radians) that settles cleanly to 0.0 rad
    final tiltAngle = 0.24 * math.sin(theta * 1.1) * damp;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0057FF),
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0057FF).withValues(alpha: 0.45),
            blurRadius: 28,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.22),
            blurRadius: 40,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Layer 1: Back Globe Silhouette
          CustomPaint(
            painter: _GlobeLayerPainter(),
          ),

          // Layer 2: Foreground Orbiting Magnifying Glass
          Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.rotate(
              angle: tiltAngle,
              alignment: const Alignment(0.18, 0.18),
              child: CustomPaint(
                painter: _MagnifierLayerPainter(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlobeLayerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final globeCenter = Offset(w * 0.47, h * 0.49);
    final globeRadius = w * 0.295;

    final ringPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.068
      ..strokeCap = StrokeCap.butt;

    // Open globe ring (leaves bottom-right quadrant clean for the magnifier)
    final rect = Rect.fromCircle(center: globeCenter, radius: globeRadius);
    canvas.drawArc(
      rect,
      math.pi * 0.50, // bottom (6 o'clock)
      math.pi * 1.48, // clockwise around left & top to ~3 o'clock
      false,
      ringPaint,
    );

    // Clip to inner globe circle so continent silhouettes stay crisp inside
    canvas.save();
    canvas.clipPath(
      Path()
        ..addOval(
            Rect.fromCircle(center: globeCenter, radius: globeRadius * 0.94)),
    );

    final continentPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Upper-left / central continent silhouette
    final continent = Path()
      ..moveTo(w * 0.22, h * 0.24)
      ..lineTo(w * 0.56, h * 0.22)
      ..lineTo(w * 0.56, h * 0.31)
      ..lineTo(w * 0.51, h * 0.36)
      ..lineTo(w * 0.46, h * 0.35)
      ..lineTo(w * 0.43, h * 0.40)
      ..lineTo(w * 0.46, h * 0.44)
      ..lineTo(w * 0.41, h * 0.49)
      ..lineTo(w * 0.36, h * 0.47)
      ..lineTo(w * 0.35, h * 0.53)
      ..lineTo(w * 0.41, h * 0.55)
      ..lineTo(w * 0.40, h * 0.63)
      ..lineTo(w * 0.33, h * 0.58)
      ..lineTo(w * 0.29, h * 0.50)
      ..lineTo(w * 0.25, h * 0.44)
      ..close();

    canvas.drawPath(continent, continentPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MagnifierLayerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Resting lens center in the bottom-right quadrant
    final lensCenter = Offset(w * 0.59, h * 0.61);
    final lensRadius = w * 0.145;
    final strokeWidth = w * 0.068;

    // Subtle royal-blue backing knockout around the lens so it reads cleanly
    // while sweeping across the white globe continents
    final knockoutPaint = Paint()
      ..color = const Color(0xFF0057FF)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
        lensCenter, lensRadius + strokeWidth * 0.72, knockoutPaint);

    final whiteStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Magnifying glass ring
    canvas.drawCircle(lensCenter, lensRadius, whiteStroke);

    // 45-degree handle extending toward the bottom-right corner
    final handleStart = Offset(
      lensCenter.dx + lensRadius * math.cos(math.pi * 0.25),
      lensCenter.dy + lensRadius * math.sin(math.pi * 0.25),
    );
    final handleEnd = Offset(
      w * 0.80,
      h * 0.82,
    );

    final handlePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 1.05
      ..strokeCap = StrokeCap.butt;

    canvas.drawLine(handleStart, handleEnd, handlePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
