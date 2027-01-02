import 'package:flutter/foundation.dart';

enum OutputProfile {
  speakers('Built-in Speakers'),
  wired('Wired Headphones'),
  bluetooth('Bluetooth Earbuds'),
  car('Car Audio');

  final String label;
  const OutputProfile(this.label);
}

enum PreampMode {
  headroom('Headroom', -6.0),
  off('Off', 0.0),
  boost('Boost', 9.0);

  final String label;
  final double db;
  const PreampMode(this.label, this.db);
}

const List<String> kEqBandLabels = [
  '32',
  '64',
  '125',
  '250',
  '500',
  '1k',
  '2k',
  '4k',
  '8k',
  '16k',
];

const List<double> kEqBandFreqHz = [
  32,
  64,
  125,
  250,
  500,
  1000,
  2000,
  4000,
  8000,
  16000,
];

class EqPreset {
  final String name;
  final List<double> gainsDb; // 10 values, -12 to +12 dB

  const EqPreset(this.name, this.gainsDb);
}

const List<EqPreset> kEqPresets = [
  EqPreset('Flat', [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
  EqPreset('Bass Boost', [6.5, 5.5, 4.0, 2.0, 0.5, 0, 0, 0.5, 1.0, 1.0]),
  EqPreset('Deep Bass', [8.5, 7.5, 5.5, 2.5, 0, -0.5, 0, 1.0, 1.5, 1.5]),
  EqPreset('Treble Boost', [0, 0, 0, 0, 0.5, 1.5, 3.0, 4.5, 5.5, 6.5]),
  EqPreset('Vocal Clarity', [-1.5, -1.0, 0, 1.5, 3.5, 4.5, 3.5, 1.5, 0, -0.5]),
  EqPreset('Pop', [1.5, 2.5, 1.0, -0.5, 0.5, 2.5, 3.0, 2.0, 1.5, 1.0]),
  EqPreset('Rock', [4.5, 3.5, 1.5, -1.5, -1.0, 1.0, 3.0, 4.0, 4.5, 4.0]),
  EqPreset('Jazz', [3.0, 2.0, 1.0, 1.5, -0.5, -0.5, 0.5, 2.0, 3.0, 3.5]),
  EqPreset('Classical', [3.5, 2.5, 1.5, 1.0, -0.5, -0.5, 0.5, 2.0, 3.0, 4.0]),
  EqPreset('Acoustic', [2.5, 2.0, 1.5, 1.0, 2.0, 2.0, 2.5, 3.0, 2.5, 1.5]),
  EqPreset('Hip-Hop', [6.0, 5.0, 2.0, 0, -1.0, -0.5, 1.5, 2.5, 3.0, 2.5]),
  EqPreset('Electronic/EDM', [5.5, 4.5, 2.0, 0, -1.5, 1.0, 2.5, 3.5, 4.5, 5.0]),
  EqPreset('Lo-Fi Warmth', [3.0, 2.5, 1.5, 1.0, 0.5, -0.5, -2.0, -3.5, -4.5, -5.0]),
  EqPreset('Studio Reference', [0.5, 0, 0, -0.5, 0, 0, 0.5, 1.0, 0.5, 0]),
  EqPreset('Night Mode', [2.5, 1.5, 0, -1.0, 0.5, 1.5, 0.5, -1.5, -2.5, -3.0]),
];

@immutable
class EqProfileState {
  final List<double> bands; // length 10, -12 to +12
  final String presetName;
  final double bassBoost; // 0..100
  final double virtualizer; // 0..100
  final double preampDb; // -12..+12
  final double volume; // 0..1
  final double balance; // -1.0 (full left) to +1.0 (full right)

  const EqProfileState({
    required this.bands,
    this.presetName = 'Flat',
    this.bassBoost = 0,
    this.virtualizer = 0,
    this.preampDb = 0,
    this.volume = 1.0,
    this.balance = 0.0,
  });

  factory EqProfileState.flat() => const EqProfileState(
        bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        presetName: 'Flat',
      );

  /// Live balance readout matching specification: Left: 100, Right: 100
  int get leftPercent => balance <= 0 ? 100 : ((1.0 - balance) * 100).round().clamp(0, 100);
  int get rightPercent => balance >= 0 ? 100 : ((1.0 + balance) * 100).round().clamp(0, 100);

  PreampMode? get matchingPreampMode {
    if ((preampDb - PreampMode.headroom.db).abs() < 0.05) {
      return PreampMode.headroom;
    }
    if ((preampDb - PreampMode.off.db).abs() < 0.05) {
      return PreampMode.off;
    }
    if ((preampDb - PreampMode.boost.db).abs() < 0.05) {
      return PreampMode.boost;
    }
    return null;
  }

  EqProfileState copyWith({
    List<double>? bands,
    String? presetName,
    double? bassBoost,
    double? virtualizer,
    double? preampDb,
    double? volume,
    double? balance,
  }) {
    return EqProfileState(
      bands: bands ?? List<double>.from(this.bands),
      presetName: presetName ?? this.presetName,
      bassBoost: bassBoost ?? this.bassBoost,
      virtualizer: virtualizer ?? this.virtualizer,
      preampDb: preampDb ?? this.preampDb,
      volume: volume ?? this.volume,
      balance: balance ?? this.balance,
    );
  }

  Map<String, dynamic> toJson() => {
        'bands': bands,
        'presetName': presetName,
        'bassBoost': bassBoost,
        'virtualizer': virtualizer,
        'preampDb': preampDb,
        'volume': volume,
        'balance': balance,
      };

  factory EqProfileState.fromJson(Map<String, dynamic> json) {
    final rawBands = (json['bands'] as List<dynamic>?)
            ?.map((e) => (e as num).toDouble().clamp(-12.0, 12.0))
            .toList() ??
        List<double>.filled(10, 0.0);
    while (rawBands.length < 10) {
      rawBands.add(0.0);
    }
    return EqProfileState(
      bands: rawBands.take(10).toList(),
      presetName: json['presetName'] as String? ?? 'Custom',
      bassBoost: ((json['bassBoost'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 100.0),
      virtualizer: ((json['virtualizer'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 100.0),
      preampDb: ((json['preampDb'] as num?)?.toDouble() ?? 0.0).clamp(-12.0, 12.0),
      volume: ((json['volume'] as num?)?.toDouble() ?? 1.0).clamp(0.0, 1.0),
      balance: ((json['balance'] as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0),
    );
  }
}
