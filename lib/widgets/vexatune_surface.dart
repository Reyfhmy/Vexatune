import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/theme_model.dart';
import '../services/app_state.dart';

/// Custom-painted minimalist Vexatune brand icon matching assets/icons/vexatune_logo.svg.
class VexatuneLogo extends StatelessWidget {
  final double size;
  const VexatuneLogo({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        'assets/icons/vexatune_logo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => CustomPaint(
          size: Size.square(size),
          painter: _VexatuneLogoPainter(),
        ),
      ),
    );
  }
}

class _VexatuneLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Rect.fromLTWH(0, 0, s, s);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(s * 0.24));

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF181920), Color(0xFF0B0B0F)],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.015
      ..color = Colors.white.withOpacity(0.18);
    canvas.drawRRect(rrect, rimPaint);

    final vPath = Path()
      ..moveTo(s * 0.27, s * 0.31)
      ..lineTo(s * 0.465, s * 0.70)
      ..quadraticBezierTo(s * 0.5, s * 0.74, s * 0.535, s * 0.70)
      ..lineTo(s * 0.73, s * 0.31);

    final vPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = s * 0.072
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF38BDF8), Color(0xFF8B5CF6), Color(0xFFEC4899)],
      ).createShader(rect);
    canvas.drawPath(vPath, vPaint);

    final arcPath = Path()
      ..moveTo(s * 0.38, s * 0.31)
      ..cubicTo(s * 0.43, s * 0.44, s * 0.57, s * 0.44, s * 0.62, s * 0.31);
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.038
      ..color = Colors.white.withOpacity(0.92);
    canvas.drawPath(arcPath, arcPaint);

    canvas.drawCircle(
      Offset(s * 0.5, s * 0.475),
      s * 0.03,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Adaptive background supporting either Premium Frosted Glass ambient glowing orbs
/// or smooth Solid Color + Gradient.
class AmbientOrbBackground extends StatelessWidget {
  final Widget child;
  const AmbientOrbBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Selector<AppState, (ThemeSettings, Color)>(
      selector: (_, s) => (s.themeSettings, s.effectiveAccent),
      builder: (context, data, _) {
        final settings = data.$1;
        final accent = data.$2;
        final base = settings.primaryColor;
        final isLight = settings.isLight;

        if (settings.surfaceStyle == SurfaceStyle.solidGradient) {
          final secondTone = Color.lerp(
            base,
            accent,
            isLight ? 0.08 : 0.18,
          )!;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [secondTone, base, base],
              ),
            ),
            child: child,
          );
        }

        // Premium Frosted Glass UI ambient glowing orbs
        return ColoredBox(
          color: base,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: -110,
                left: -90,
                child: _GlowOrb(
                  size: 320,
                  color: accent.withOpacity(isLight ? 0.28 : 0.34),
                ),
              ),
              Positioned(
                bottom: 90,
                right: -120,
                child: _GlowOrb(
                  size: 340,
                  color: Color.lerp(accent, const Color(0xFF06B6D4), 0.45)!
                      .withOpacity(isLight ? 0.22 : 0.26),
                ),
              ),
              Positioned(
                top: 260,
                left: 80,
                child: _GlowOrb(
                  size: 200,
                  color: Color.lerp(accent, const Color(0xFFEC4899), 0.55)!
                      .withOpacity(isLight ? 0.14 : 0.18),
                ),
              ),
              child,
            ],
          ),
        );
      },
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// Theme-aware surface card: either Premium Frosted Glass (`BackdropFilter` blur + specular hairline border)
/// or crisp Solid Color + Gradient.
class VexatuneSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blurSigma;
  final Color? tintOverride;

  const VexatuneSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 20,
    this.blurSigma = 18,
    this.tintOverride,
  });

  @override
  Widget build(BuildContext context) {
    return Selector<AppState, ThemeSettings>(
      selector: (_, s) => s.themeSettings,
      builder: (context, settings, _) {
        final isLight = settings.isLight;
        final isGlass = settings.surfaceStyle == SurfaceStyle.frostedGlass;

        final fillColor = tintOverride ??
            (isGlass
                ? (isLight
                    ? Colors.white.withOpacity(0.58)
                    : Colors.white.withOpacity(0.08))
                : (isLight
                    ? Colors.white
                    : Color.lerp(settings.primaryColor, Colors.white, 0.06)!));

        final border = isGlass
            ? Border.all(
                color: isLight
                    ? Colors.white.withOpacity(0.42)
                    : Colors.white.withOpacity(0.07),
                width: 0.8,
              )
            : null;

        final radius = BorderRadius.circular(borderRadius);
        final innerSurface = Material(
          color: fillColor,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: border != null
                ? BorderSide(
                    color: isLight
                        ? Colors.white.withOpacity(0.42)
                        : Colors.white.withOpacity(0.07),
                    width: 0.8,
                  )
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: padding != null
              ? Padding(padding: padding!, child: child)
              : child,
        );

        final clipped = isGlass
            ? ClipRRect(
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                  child: innerSurface,
                ),
              )
            : innerSurface;

        return Padding(
          padding: margin ?? EdgeInsets.zero,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isLight ? 0.06 : 0.22),
                  blurRadius: isGlass ? 20 : 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: clipped,
          ),
        );
      },
    );
  }
}

/// Minimalist album art widget with fallback icon when no artwork exists.
class TrackArtwork extends StatelessWidget {
  final int songId;
  final double size;
  final double borderRadius;

  const TrackArtwork({
    super.key,
    required this.songId,
    this.size = 48,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final accent = context.select<AppState, Color>((s) => s.effectiveAccent);
    final loadArt = context.select<AppState, bool>((s) => s.loadAlbumArt);

    Widget fallbackBox() => Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withOpacity(0.32),
                accent.withOpacity(0.08),
              ],
            ),
          ),
          child: Icon(
            Icons.music_note_rounded,
            size: size * 0.44,
            color: Colors.white.withOpacity(0.85),
          ),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: !loadArt
            ? fallbackBox()
            : FutureBuilder(
                future: appState.getArtworkBytes(songId),
                builder: (context, snapshot) {
                  final bytes = snapshot.data;
                  if (bytes != null && bytes.isNotEmpty) {
                    return Image.memory(
                      bytes,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    );
                  }
                  return fallbackBox();
                },
              ),
      ),
    );
  }
}
