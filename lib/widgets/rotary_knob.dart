import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Musicolet-inspired minimalist rotary dial:
/// - Resting: sleek circular knob with radial tick line, label + value cleanly below.
/// - Touching: inner rim highlights + outer progress arc ring smoothly animates into view,
///   and [onInteractionChanged](true) locks parent scrolling until the finger lifts.
class RotaryKnob extends StatefulWidget {
  final String label;
  final double value; // normalized 0.0 .. 1.0
  final String valueText;
  final Color accentColor;
  final Color surfaceColor;
  final Color textColor;
  final double size;
  final bool centerDetent; // true for L/R Balance
  final ValueChanged<double> onChanged;
  final ValueChanged<bool>? onInteractionChanged;
  final VoidCallback? onDoubleTapReset;

  const RotaryKnob({
    super.key,
    required this.label,
    required this.value,
    required this.valueText,
    required this.accentColor,
    required this.surfaceColor,
    required this.textColor,
    this.size = 118,
    this.centerDetent = false,
    required this.onChanged,
    this.onInteractionChanged,
    this.onDoubleTapReset,
  });

  @override
  State<RotaryKnob> createState() => _RotaryKnobState();
}

class _RotaryKnobState extends State<RotaryKnob> {
  static const double _startAngle = 135 * math.pi / 180;
  static const double _sweepAngle = 270 * math.pi / 180;

  bool _isActive = false;

  void _setActive(bool active) {
    if (_isActive == active) return;
    setState(() => _isActive = active);
    widget.onInteractionChanged?.call(active);
  }

  void _updateFromLocalPosition(Offset localPos) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final dx = localPos.dx - center.dx;
    final dy = localPos.dy - center.dy;
    if (dx.abs() < 4 && dy.abs() < 4) return;

    var angle = math.atan2(dy, dx);
    if (angle < 0) angle += 2 * math.pi;

    var shifted = angle - _startAngle;
    if (shifted < 0) shifted += 2 * math.pi;

    if (shifted > _sweepAngle) {
      final midDead = _sweepAngle + (2 * math.pi - _sweepAngle) / 2;
      widget.onChanged(shifted < midDead ? 1.0 : 0.0);
    } else {
      widget.onChanged((shifted / _sweepAngle).clamp(0.0, 1.0));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: <Type, GestureRecognizerFactory>{
            _EagerPanGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<_EagerPanGestureRecognizer>(
              () => _EagerPanGestureRecognizer(),
              (_EagerPanGestureRecognizer instance) {
                instance
                  ..onDown = (details) {
                    _setActive(true);
                    _updateFromLocalPosition(details.localPosition);
                  }
                  ..onStart = (details) {
                    _setActive(true);
                    _updateFromLocalPosition(details.localPosition);
                  }
                  ..onUpdate = (details) {
                    _updateFromLocalPosition(details.localPosition);
                  }
                  ..onEnd = (_) {
                    _setActive(false);
                  }
                  ..onCancel = () {
                    _setActive(false);
                  };
              },
            ),
            DoubleTapGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<DoubleTapGestureRecognizer>(
              () => DoubleTapGestureRecognizer(),
              (DoubleTapGestureRecognizer instance) {
                instance.onDoubleTap = widget.onDoubleTapReset;
              },
            ),
          },
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            tween: Tween<double>(begin: 0, end: _isActive ? 1.0 : 0.0),
            builder: (context, activeT, _) {
              return SizedBox(
                width: widget.size,
                height: widget.size,
                child: CustomPaint(
                  painter: _MusicoletKnobPainter(
                    value: widget.value.clamp(0.0, 1.0),
                    activeT: activeT,
                    accentColor: widget.accentColor,
                    surfaceColor: widget.surfaceColor,
                    textColor: widget.textColor,
                    centerDetent: widget.centerDetent,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Text(
          widget.label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: widget.textColor.withOpacity(0.92),
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.valueText,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _isActive
                ? widget.accentColor
                : widget.textColor.withOpacity(0.72),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MusicoletKnobPainter extends CustomPainter {
  final double value;
  final double activeT; // 0 = resting, 1 = actively pressed/dragging
  final Color accentColor;
  final Color surfaceColor;
  final Color textColor;
  final bool centerDetent;

  _MusicoletKnobPainter({
    required this.value,
    required this.activeT,
    required this.accentColor,
    required this.surfaceColor,
    required this.textColor,
    required this.centerDetent,
  });

  static const double _startAngle = 135 * math.pi / 180;
  static const double _sweepAngle = 270 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width * 0.46;
    final knobRadius = size.width * (0.39 - 0.045 * activeT);

    // Outer progress ring (fades & expands cleanly only when touching, matching Musicolet)
    if (activeT > 0.01) {
      final arcRect = Rect.fromCircle(center: center, radius: outerRadius);
      final trackPaint = Paint()
        ..color = textColor.withOpacity(0.28 * activeT)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(arcRect, _startAngle, _sweepAngle, false, trackPaint);

      final activePaint = Paint()
        ..color = accentColor.withOpacity(activeT)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      if (centerDetent) {
        final midAngle = _startAngle + (_sweepAngle / 2);
        final deltaSweep = (value - 0.5) * _sweepAngle;
        canvas.drawArc(arcRect, midAngle, deltaSweep, false, activePaint);
      } else {
        canvas.drawArc(
          arcRect,
          _startAngle,
          value * _sweepAngle,
          false,
          activePaint,
        );
      }
    }

    // Inner circular dial body
    canvas.drawCircle(
      center,
      knobRadius,
      Paint()..color = surfaceColor,
    );

    // Inner rim border (brightens & thickens when active, matching Musicolet)
    final rimColor = Color.lerp(
      textColor.withOpacity(0.32),
      textColor.withOpacity(0.85),
      activeT,
    )!;
    canvas.drawCircle(
      center,
      knobRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 + 2.2 * activeT
        ..color = rimColor,
    );

    // Crisp radial tick pointer line (matches Musicolet's green dash)
    final angle = _startAngle + value * _sweepAngle;
    final pInner = Offset(
      center.dx + (knobRadius * 0.44) * math.cos(angle),
      center.dy + (knobRadius * 0.44) * math.sin(angle),
    );
    final pOuter = Offset(
      center.dx + (knobRadius * 0.74) * math.cos(angle),
      center.dy + (knobRadius * 0.74) * math.sin(angle),
    );
    canvas.drawLine(
      pInner,
      pOuter,
      Paint()
        ..color = accentColor
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MusicoletKnobPainter old) =>
      old.value != value ||
      old.activeT != activeT ||
      old.accentColor != accentColor ||
      old.surfaceColor != surfaceColor ||
      old.textColor != textColor;
}

/// Immediately claims the gesture arena on pointer down so parent ListView,
/// NestedScrollView, and PageView never steal a drag started on a rotary dial.
class _EagerPanGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
