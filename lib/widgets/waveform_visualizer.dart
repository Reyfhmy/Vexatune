import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Real beat-reactive FFT waveform visualizer powered by Android's native Visualizer API
/// via MethodChannel/EventChannel in MainActivity.kt.
/// Gracefully falls back to a smooth ambient animation only if permission is unavailable.
class WaveformVisualizer extends StatefulWidget {
  final bool isPlaying;
  final int? audioSessionId;
  final Color color;
  final int barCount;
  final double height;

  const WaveformVisualizer({
    super.key,
    required this.isPlaying,
    required this.color,
    this.audioSessionId,
    this.barCount = 24,
    this.height = 32,
  });

  @override
  State<WaveformVisualizer> createState() => _WaveformVisualizerState();
}

class _WaveformVisualizerState extends State<WaveformVisualizer>
    with SingleTickerProviderStateMixin {
  static const MethodChannel _method = MethodChannel('com.vexatune.music/visualizer');
  static const EventChannel _events = EventChannel('com.vexatune.music/visualizer_stream');

  StreamSubscription<dynamic>? _sub;
  late List<double> _levels;
  bool _nativeActive = false;
  late final AnimationController _fallbackCtrl;

  @override
  void initState() {
    super.initState();
    _levels = List<double>.filled(widget.barCount, 0.14);
    _fallbackCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _subscribeAndSync();
  }

  @override
  void didUpdateWidget(covariant WaveformVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying ||
        oldWidget.audioSessionId != widget.audioSessionId) {
      _syncVisualizerState();
    }
  }

  void _subscribeAndSync() {
    _sub = _events.receiveBroadcastStream().listen((event) {
      if (!mounted || event is! List) return;
      setState(() {
        _nativeActive = true;
        for (int i = 0; i < widget.barCount && i < event.length; i++) {
          final target = (event[i] as num).toDouble().clamp(0.08, 1.0);
          // Smooth attack / gentle decay for musical beat feel
          final prev = _levels[i];
          _levels[i] = target > prev
              ? prev * 0.25 + target * 0.75
              : prev * 0.72 + target * 0.28;
        }
      });
    }, onError: (_) {
      _nativeActive = false;
    });
    _syncVisualizerState();
  }

  Future<void> _syncVisualizerState() async {
    if (!widget.isPlaying) {
      _fallbackCtrl.stop();
      try {
        await _method.invokeMethod('stop');
      } catch (_) {}
      if (mounted) {
        setState(() {
          for (int i = 0; i < _levels.length; i++) {
            _levels[i] = 0.12;
          }
        });
      }
      return;
    }

    final sessionId = widget.audioSessionId;
    if (sessionId != null && sessionId > 0) {
      try {
        final started = await _method.invokeMethod<bool>(
          'start',
          {'sessionId': sessionId},
        );
        if (started == true) {
          _nativeActive = true;
          _fallbackCtrl.stop();
          return;
        }
      } catch (_) {}
    }

    _nativeActive = false;
    if (!_fallbackCtrl.isAnimating) {
      _fallbackCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _fallbackCtrl.dispose();
    _method.invokeMethod('stop').catchError((_) => null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _fallbackCtrl,
        builder: (context, _) {
          final t = _fallbackCtrl.value * math.pi * 2;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.barCount, (i) {
              final amp = _nativeActive
                  ? _levels[i]
                  : (widget.isPlaying
                      ? (0.18 +
                          0.72 *
                              ((math.sin(t + i * 0.45) * 0.5 + 0.5) *
                                  (math.cos(t * 0.65 - i * 0.25) * 0.35 + 0.65)))
                      : 0.12);
              return Container(
                width: 3.5,
                height: (widget.height * amp).clamp(4.0, widget.height),
                margin: const EdgeInsets.symmetric(horizontal: 2.0),
                decoration: BoxDecoration(
                  color: widget.color.withOpacity(widget.isPlaying ? 0.88 : 0.30),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
