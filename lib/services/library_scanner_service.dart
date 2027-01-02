import 'dart:io';
import 'dart:typed_data';

import 'package:on_audio_query/on_audio_query.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';

import '../models/track_model.dart';

class LibraryScanResult {
  final List<Track> tracks;
  final List<String> allFolders;
  final int skippedUnreadable;
  final bool permissionDenied;

  const LibraryScanResult({
    required this.tracks,
    required this.allFolders,
    this.skippedUnreadable = 0,
    this.permissionDenied = false,
  });
}

/// Automatic internal & SD card music scanner backed by Android MediaStore.
class LibraryScannerService {
  final OnAudioQuery _audioQuery = OnAudioQuery();

  static const Set<String> supportedExtensions = {
    '.mp3',
    '.m4a',
    '.m4b',
    '.aac',
    '.mka',
    '.mkv',
    '.wav',
    '.ogg',
    '.opus',
    '.flac',
    '.webm',
  };

    /// Checks whether audio or storage read permission is already granted.
  Future<bool> hasAudioPermission() async {
    try {
      if (await Permission.audio.isGranted) return true;
    } catch (_) {}
    try {
      if (await Permission.storage.isGranted) return true;
    } catch (_) {}
    return false;
  }

  /// Cleanly requests runtime audio & notification permissions across Android 7–15.
  Future<bool> requestPermissions() async {
    try {
      final notif = await Permission.notification.status;
      if (!notif.isGranted) {
        await Permission.notification.request();
      }
    } catch (_) {}

    try {
      final audio = await Permission.audio.status;
      if (audio.isGranted) return true;
      final req = await Permission.audio.request();
      if (req.isGranted) return true;
    } catch (_) {}

    try {
      final storage = await Permission.storage.status;
      if (storage.isGranted) return true;
      final req = await Permission.storage.request();
      if (req.isGranted) return true;
    } catch (_) {}

    try {
      return await _audioQuery.checkAndRequest(retryRequest: false);
    } catch (_) {
      return false;
    }
  }

  /// Optional permission request for real-time Android Visualizer beat waveform.
  Future<bool> ensureAudioVisualizerPermission() async {
    try {
      final status = await Permission.microphone.status;
      if (status.isGranted) return true;
      final req = await Permission.microphone.request();
      return req.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<LibraryScanResult> scanLibrary({
    required Set<String> excludedFolders,
    required int minDurationSec,
    Map<String, Map<String, dynamic>> metadataOverrides = const {},
  }) async {
    final granted = await requestPermissions();
    if (!granted) {
      return const LibraryScanResult(
        tracks: [],
        allFolders: [],
        permissionDenied: true,
      );
    }

    int skipped = 0;
    final discoveredFolders = <String>{};
    final tracks = <Track>[];

    try {
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      for (final song in songs) {
        final rawPath = song.data;
        if (rawPath.isEmpty) {
          skipped++;
          continue;
        }

        final ext = p.extension(rawPath).toLowerCase();
        if (!supportedExtensions.contains(ext)) {
          continue;
        }

        final folder = p.dirname(rawPath);
        discoveredFolders.add(folder);

        if (excludedFolders.contains(folder)) {
          continue;
        }

        final durationMs = song.duration ?? 0;
        if (durationMs < minDurationSec * 1000) {
          continue;
        }

        final file = File(rawPath);
        if (!file.existsSync()) {
          skipped++;
          continue;
        }

        final sizeBytes = song.size;
        final estimatedBitrate = (durationMs > 0 && sizeBytes > 0)
            ? ((sizeBytes * 8) / durationMs).round()
            : null;

        final override = metadataOverrides[rawPath];
        final sidecarArt = _findSidecarArt(folder);

        tracks.add(
          Track(
            id: song.id,
            path: rawPath,
            title: (override?['title'] as String?)?.trim().isNotEmpty == true
                ? override!['title'] as String
                : (song.title.trim().isNotEmpty
                    ? song.title.trim()
                    : p.basenameWithoutExtension(rawPath)),
            artist: (override?['artist'] as String?)?.trim().isNotEmpty == true
                ? override!['artist'] as String
                : (song.artist?.trim().isNotEmpty == true &&
                        song.artist != '<unknown>'
                    ? song.artist!.trim()
                    : 'Unknown Artist'),
            album: (override?['album'] as String?)?.trim().isNotEmpty == true
                ? override!['album'] as String
                : (song.album?.trim().isNotEmpty == true &&
                        song.album != '<unknown>'
                    ? song.album!.trim()
                    : 'Unknown Album'),
            year: override?['year'] is int ? override!['year'] as int : null,
            duration: Duration(milliseconds: durationMs),
            bitrateKbps: estimatedBitrate,
            sampleRateHz: _estimateSampleRate(ext, estimatedBitrate),
            extension: ext,
            folderPath: folder,
            albumId: song.albumId,
            sizeBytes: sizeBytes,
            embeddedOrSidecarArtPath: sidecarArt,
          ),
        );
      }
    } catch (_) {
      skipped++;
    }

    final sortedFolders = discoveredFolders.toList()..sort();
    return LibraryScanResult(
      tracks: tracks,
      allFolders: sortedFolders,
      skippedUnreadable: skipped,
    );
  }

  /// Fetches embedded artwork bytes from Android MediaStore for a song ID.
  Future<Uint8List?> queryArtworkBytes(int songId, {int size = 512}) async {
    try {
      return await _audioQuery.queryArtwork(
        songId,
        ArtworkType.AUDIO,
        format: ArtworkFormat.JPEG,
        size: size,
      );
    } catch (_) {
      return null;
    }
  }

  /// Multi-strategy sidecar .lrc / .txt lyrics auto-detector.
  /// Checks same folder (exact & case-insensitive), sibling Lyrics/, parent Lyrics/,
  /// /storage/emulated/0/Music/Lyrics, and /storage/emulated/0/Download.
  String? findSidecarLyricsPath(String audioPath, {String? title}) {
    final dir = p.dirname(audioPath);
    final base = p.basenameWithoutExtension(audioPath);
    final normalizedBase = _normalizeName(base);
    final normalizedTitle = title != null ? _normalizeName(title) : '';

    final searchDirs = <String>{
      dir,
      p.join(dir, 'Lyrics'),
      p.join(dir, 'lyrics'),
      p.join(p.dirname(dir), 'Lyrics'),
      '/storage/emulated/0/Music/Lyrics',
      '/storage/emulated/0/Lyrics',
      '/storage/emulated/0/Download',
    };

    // 1. Direct exact path matches
    for (final d in searchDirs) {
      for (final ext in const ['.lrc', '.LRC', '.txt', '.TXT']) {
        final candidate = File(p.join(d, '$base$ext'));
        try {
          if (candidate.existsSync()) return candidate.path;
        } catch (_) {}
      }
    }

    // 2. Case-insensitive & normalized fuzzy scan inside each candidate directory
    for (final d in searchDirs) {
      try {
        final directory = Directory(d);
        if (!directory.existsSync()) continue;
        for (final entity in directory.listSync(followLinks: false)) {
          if (entity is! File) continue;
          final ext = p.extension(entity.path).toLowerCase();
          if (ext != '.lrc' && ext != '.txt') continue;
          final candBase = p.basenameWithoutExtension(entity.path);
          final candNorm = _normalizeName(candBase);
          if (candNorm == normalizedBase ||
              (normalizedTitle.isNotEmpty && candNorm == normalizedTitle) ||
              (normalizedBase.length >= 4 && candNorm.contains(normalizedBase)) ||
              (candNorm.length >= 4 && normalizedBase.contains(candNorm))) {
            return entity.path;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  String _normalizeName(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'\([^)]*\)|\[[^\]]*\]'), '')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '')
        .trim();
  }

  String? _findSidecarArt(String folder) {
    for (final name in const ['cover.jpg', 'cover.png', 'folder.jpg', 'album.jpg']) {
      final f = File(p.join(folder, name));
      try {
        if (f.existsSync()) return f.path;
      } catch (_) {}
    }
    return null;
  }

  int? _estimateSampleRate(String ext, int? bitrateKbps) {
    if (ext == '.flac' || ext == '.wav' || ext == '.alac') {
      if ((bitrateKbps ?? 0) > 1600) return 96000;
      return 44100;
    }
    return 44100;
  }
}
