import 'package:path/path.dart' as p;

enum AudioQualityTier { standard, lossless, hiRes }

class Track {
  final int id;
  final String path;
  final String title;
  final String artist;
  final String album;
  final int? year;
  final Duration duration;
  final int? bitrateKbps;
  final int? sampleRateHz;
  final String extension;
  final String folderPath;
  final int? albumId;
  final int sizeBytes;
  final String? embeddedOrSidecarArtPath;

  const Track({
    required this.id,
    required this.path,
    required this.title,
    required this.artist,
    required this.album,
    this.year,
    required this.duration,
    this.bitrateKbps,
    this.sampleRateHz,
    required this.extension,
    required this.folderPath,
    this.albumId,
    this.sizeBytes = 0,
    this.embeddedOrSidecarArtPath,
  });

  String get displayExtension => extension.replaceFirst('.', '').toUpperCase();

  AudioQualityTier get qualityTier {
    final ext = extension.toLowerCase();
    final isLosslessExt =
        ext == '.flac' || ext == '.wav' || ext == '.alac' || ext == '.mka';
    if ((sampleRateHz != null && sampleRateHz! > 48000) ||
        (isLosslessExt && (bitrateKbps ?? 0) >= 1500)) {
      return AudioQualityTier.hiRes;
    }
    if (isLosslessExt || (bitrateKbps ?? 0) >= 900) {
      return AudioQualityTier.lossless;
    }
    return AudioQualityTier.standard;
  }

  String? get qualityBadgeLabel {
    switch (qualityTier) {
      case AudioQualityTier.hiRes:
        return 'HI-RES';
      case AudioQualityTier.lossless:
        return 'LOSSLESS';
      case AudioQualityTier.standard:
        return null;
    }
  }

  String get formatDetails {
    final parts = <String>[displayExtension];
    if (sampleRateHz != null && sampleRateHz! > 0) {
      final khz = sampleRateHz! / 1000.0;
      parts.add(khz % 1 == 0 ? '${khz.toInt()} kHz' : '${khz.toStringAsFixed(1)} kHz');
    }
    if (bitrateKbps != null && bitrateKbps! > 0) {
      parts.add('$bitrateKbps kbps');
    }
    return parts.join(' • ');
  }

  String get folderName => p.basename(folderPath);

  String get formattedDuration => formatDuration(duration);

  static String formatDuration(Duration d) {
    final totalSeconds = d.inSeconds.clamp(0, 359999);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final secStr = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:$secStr';
    }
    return '$minutes:$secStr';
  }

  Track copyWith({
    String? title,
    String? artist,
    String? album,
    int? year,
    int? bitrateKbps,
    int? sampleRateHz,
    String? embeddedOrSidecarArtPath,
  }) {
    return Track(
      id: id,
      path: path,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      year: year ?? this.year,
      duration: duration,
      bitrateKbps: bitrateKbps ?? this.bitrateKbps,
      sampleRateHz: sampleRateHz ?? this.sampleRateHz,
      extension: extension,
      folderPath: folderPath,
      albumId: albumId,
      sizeBytes: sizeBytes,
      embeddedOrSidecarArtPath:
          embeddedOrSidecarArtPath ?? this.embeddedOrSidecarArtPath,
    );
  }

  Map<String, dynamic> toMetadataOverrideJson() => {
        'title': title,
        'artist': artist,
        'album': album,
        'year': year,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'path': path,
        'title': title,
        'artist': artist,
        'album': album,
        'year': year,
        'durationMs': duration.inMilliseconds,
        'bitrateKbps': bitrateKbps,
        'sampleRateHz': sampleRateHz,
        'extension': extension,
        'folderPath': folderPath,
        'albumId': albumId,
        'sizeBytes': sizeBytes,
        'embeddedOrSidecarArtPath': embeddedOrSidecarArtPath,
      };

  factory Track.fromJson(Map<String, dynamic> json) => Track(
        id: (json['id'] as num?)?.toInt() ?? 0,
        path: json['path'] as String? ?? '',
        title: json['title'] as String? ?? 'Unknown Title',
        artist: json['artist'] as String? ?? 'Unknown Artist',
        album: json['album'] as String? ?? 'Unknown Album',
        year: (json['year'] as num?)?.toInt(),
        duration: Duration(milliseconds: (json['durationMs'] as num?)?.toInt() ?? 0),
        bitrateKbps: (json['bitrateKbps'] as num?)?.toInt(),
        sampleRateHz: (json['sampleRateHz'] as num?)?.toInt(),
        extension: json['extension'] as String? ?? '.mp3',
        folderPath: json['folderPath'] as String? ?? '',
        albumId: (json['albumId'] as num?)?.toInt(),
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        embeddedOrSidecarArtPath: json['embeddedOrSidecarArtPath'] as String?,
      );
}
