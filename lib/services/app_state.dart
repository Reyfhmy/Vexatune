import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/eq_model.dart';
import '../models/lyric_model.dart';
import '../models/playlist_model.dart';
import '../models/theme_model.dart';
import '../models/track_model.dart';
import 'audio_handler.dart';
import 'library_scanner_service.dart';
import 'lrc_parser.dart';
import 'storage_service.dart';

enum LibrarySort { title, artist, album, duration, newest }

enum MostPlayedPeriod {
  allTime('All time'),
  thisYear('This year'),
  past12Months('12 months'),
  pastWeek('Past week');

  final String label;
  const MostPlayedPeriod(this.label);
}

/// Central granular app state.
/// Paired with Selector/Consumer and PageStorageKey to guarantee Zero UI Reset:
/// changing themes, EQ presets, favorites, or toggles never resets scroll positions.
class AppState extends ChangeNotifier {
  final StorageService storage;
  final VexatuneAudioHandler audioHandler;
  final LibraryScannerService scanner = LibraryScannerService();
  final Uuid _uuid = const Uuid();

  // Theme & visuals
  late ThemeSettings _themeSettings;
  Color? _adaptiveAccentColor;
  final Map<int, Uint8List?> _artCache = {};

  // Library
  List<Track> _allTracks = [];
  List<String> _allFolders = [];
  Set<String> _excludedFolders = {};
  Set<String> _hiddenTracks = {};
  int _minDurationSec = 10;
  bool _isScanning = false;
  bool _permissionDenied = false;
  String? _scanNotice;
  LibrarySort _sort = LibrarySort.title;
  String _searchQuery = '';
  String? _selectedFolderFilter;

  // Collections & multi-queues
  Set<String> _favorites = {};
  List<String> _recentlyPlayed = [];
  Map<String, int> _playCounts = {};
  List<Playlist> _playlists = [];
  List<QueueSession> _queues = [];
  String _activeQueueId = 'q-main';

  // Playback state mirror
  Track? _currentTrack;
  bool _isPlaying = false;
  double _crossfadeSec = 0.0;

  // Equalizer
  bool _eqEnabled = true;
  bool _directBypass = false;
  OutputProfile _activeOutputProfile = OutputProfile.wired;
  Map<OutputProfile, EqProfileState> _eqProfiles = {};

  // Lyrics & metadata overrides
  LyricsDocument _currentLyrics = LyricsDocument.empty;
  Map<String, String> _manualLyrics = {};
  Map<String, int> _lyricOffsets = {};
  Map<String, Map<String, dynamic>> _metadataOverrides = {};
  bool _autoLoadSidecarLyrics = true;

  // UI toggles
  bool _swipeSeekEnabled = true;
  bool _showVisualizer = true;
  bool _keepScreenOnLyrics = false;
  bool _showLyricTimestamps = true;
  bool _notifShowSeekButtons = false;
  bool _notifShowStopButton = true;
  int _albumArtTapAction = 1; // 0=nothing, 1=showLyrics, 2=viewArt, 3=playPause
  int _lyricFontSize = 1; // 0=Small, 1=Medium, 2=Large
  int _lyricAlign = 1; // 0=Left, 1=Center, 2=Right
  bool _lyricSerif = false;
  int _lyricAnimStyle = 2; // 0=Classic, 1=Fade, 2=Blur, 3=Scale Pop
  int _lyricLineSpacing = 1; // 0=Compact, 1=Normal, 2=Relaxed

  // Phase 1: Playback & Controls (v1.3.0)
  int _fadeInMs = 0;
  int _fadeOutMs = 0;
  int _seekStepSec = 10;
  bool _pauseOnDisconnect = true;
  bool _resumeOnConnect = false;
  bool _resumeOnlyIfPausedByDisconnect = true;
  bool _rememberPositionPerTrack = false;
  Map<String, int> _trackPositions = {};
  int _prevRestartThresholdSec = 3;

  // Phase 2: Library & Low-End Optimization (v1.4.0)
  bool _showFileNames = false;
  bool _loadAlbumArt = true;
  bool _ignoreArticlesSort = true;
  bool _autoScanOnLaunch = false;

  // Phase 3: Open-Source Pro Features (v1.4.0)
  List<Map<String, dynamic>> _playHistory = [];
  bool _autoBackupEnabled = false;
  String? _lastAutoBackupIso;
  bool _splitMultiTags = true;
  String _appLanguage = 'en';
  MostPlayedPeriod _mostPlayedPeriod = MostPlayedPeriod.allTime;

  // Pending toast/snackbar message
  String? _pendingToast;

  AppState({
    required this.storage,
    required this.audioHandler,
  });

  // Getters
  ThemeSettings get themeSettings => _themeSettings;
  Color? get adaptiveAccentColor => _adaptiveAccentColor;
  Color get effectiveAccent =>
      (_themeSettings.adaptiveAlbumColor && _adaptiveAccentColor != null)
          ? _adaptiveAccentColor!
          : _themeSettings.accentColor;

  List<Track> get allTracks => _allTracks;
  List<String> get allFolders => _allFolders;
  Set<String> get excludedFolders => _excludedFolders;
  Set<String> get hiddenTracks => _hiddenTracks;
  List<Track> get hiddenTrackObjects =>
      _allTracks.where((t) => _hiddenTracks.contains(t.path)).toList();
  int get minDurationSec => _minDurationSec;
  bool get isScanning => _isScanning;
  bool get permissionDenied => _permissionDenied;
  String? get scanNotice => _scanNotice;
  LibrarySort get sort => _sort;
  String get searchQuery => _searchQuery;
  String? get selectedFolderFilter => _selectedFolderFilter;

  Set<String> get favorites => _favorites;
  List<String> get recentlyPlayed => _recentlyPlayed;
  Map<String, int> get playCounts => _playCounts;
  List<Playlist> get playlists => _playlists;
  List<QueueSession> get queues => _queues;
  String get activeQueueId => _activeQueueId;
  QueueSession get activeQueue => _queues.firstWhere(
        (q) => q.id == _activeQueueId,
        orElse: () => _queues.first,
      );

  Track? get currentTrack => _currentTrack;
  bool get isPlaying => _isPlaying;
  double get crossfadeSec => _crossfadeSec;

  bool get eqEnabled => _eqEnabled;
  bool get directBypass => _directBypass;
  OutputProfile get activeOutputProfile => _activeOutputProfile;
  EqProfileState get currentEqProfile =>
      _eqProfiles[_activeOutputProfile] ?? EqProfileState.flat();

  LyricsDocument get currentLyrics => _currentLyrics;
  int get currentLyricOffsetMs =>
      _currentTrack == null ? 0 : (_lyricOffsets[_currentTrack!.path] ?? 0);

  bool get autoLoadSidecarLyrics => _autoLoadSidecarLyrics;
  bool get swipeSeekEnabled => _swipeSeekEnabled;
  bool get showVisualizer => _showVisualizer;
  bool get keepScreenOnLyrics => _keepScreenOnLyrics;
  bool get showLyricTimestamps => _showLyricTimestamps;
  bool get notifShowSeekButtons => _notifShowSeekButtons;
  bool get notifShowStopButton => _notifShowStopButton;
  int get albumArtTapAction => _albumArtTapAction;
  int get lyricFontSize => _lyricFontSize;
  int get lyricAlign => _lyricAlign;
  bool get lyricSerif => _lyricSerif;
  int get lyricAnimStyle => _lyricAnimStyle;
  int get lyricLineSpacing => _lyricLineSpacing;
  int get fadeInMs => _fadeInMs;
  int get fadeOutMs => _fadeOutMs;
  int get seekStepSec => _seekStepSec;
  bool get pauseOnDisconnect => _pauseOnDisconnect;
  bool get resumeOnConnect => _resumeOnConnect;
  bool get resumeOnlyIfPausedByDisconnect => _resumeOnlyIfPausedByDisconnect;
  bool get rememberPositionPerTrack => _rememberPositionPerTrack;
  int get prevRestartThresholdSec => _prevRestartThresholdSec;
  bool get showFileNames => _showFileNames;
  bool get loadAlbumArt => _loadAlbumArt;
  bool get ignoreArticlesSort => _ignoreArticlesSort;
  bool get autoScanOnLaunch => _autoScanOnLaunch;
  bool get autoBackupEnabled => _autoBackupEnabled;
  String? get lastAutoBackupIso => _lastAutoBackupIso;
  bool get splitMultiTags => _splitMultiTags;
  String get appLanguage => _appLanguage;
  MostPlayedPeriod get mostPlayedPeriod => _mostPlayedPeriod;

  String displayTitle(Track track) {
    if (_showFileNames) {
      return p.basenameWithoutExtension(track.path);
    }
    return track.title;
  }

  List<String> splitTags(String raw) {
    if (!_splitMultiTags || raw.trim().isEmpty) return [raw.trim()];
    final parts = raw
        .split(RegExp(r'\s*(?:,|&|/|;|feat\.?|ft\.?)\s*', caseSensitive: false))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.isEmpty ? [raw.trim()] : parts;
  }

  String _sortKey(String value) {
    final lower = value.trim().toLowerCase();
    if (!_ignoreArticlesSort) return lower;
    if (lower.startsWith('the ')) return lower.substring(4);
    if (lower.startsWith('an ')) return lower.substring(3);
    if (lower.startsWith('a ')) return lower.substring(2);
    return lower;
  }

  String? consumeToast() {
    final msg = _pendingToast;
    _pendingToast = null;
    return msg;
  }

  List<Track> get filteredTracks {
    final q = _searchQuery.trim().toLowerCase();
    final list = _allTracks.where((t) {
      if (_hiddenTracks.contains(t.path)) return false;
      if (_selectedFolderFilter != null &&
          t.folderPath != _selectedFolderFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      final artistMatch = _splitMultiTags
          ? splitTags(t.artist).any((part) => part.toLowerCase().contains(q))
          : t.artist.toLowerCase().contains(q);
      return displayTitle(t).toLowerCase().contains(q) ||
          t.title.toLowerCase().contains(q) ||
          artistMatch ||
          t.album.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case LibrarySort.title:
        list.sort((a, b) => _sortKey(displayTitle(a)).compareTo(_sortKey(displayTitle(b))));
        break;
      case LibrarySort.artist:
        list.sort((a, b) => _sortKey(a.artist).compareTo(_sortKey(b.artist)));
        break;
      case LibrarySort.album:
        list.sort((a, b) => _sortKey(a.album).compareTo(_sortKey(b.album)));
        break;
      case LibrarySort.duration:
        list.sort((a, b) => b.duration.compareTo(a.duration));
        break;
      case LibrarySort.newest:
        list.sort((a, b) => b.id.compareTo(a.id));
        break;
    }
    return list;
  }

  List<Track> get favoriteTracks =>
      _allTracks.where((t) => _favorites.contains(t.path) && !_hiddenTracks.contains(t.path)).toList();

  List<Track> get recentlyPlayedTracks {
    final map = {for (final t in _allTracks) t.path: t};
    return _recentlyPlayed
        .map((p) => map[p])
        .whereType<Track>()
        .toList();
  }

  List<Track> get mostPlayedTracks =>
      mostPlayedTracksForPeriod(_mostPlayedPeriod);

  List<Track> mostPlayedTracksForPeriod(MostPlayedPeriod period) {
    if (period == MostPlayedPeriod.allTime) {
      final list = _allTracks
          .where((t) => (_playCounts[t.path] ?? 0) > 0 && !_hiddenTracks.contains(t.path))
          .toList();
      list.sort(
        (a, b) => (_playCounts[b.path] ?? 0).compareTo(_playCounts[a.path] ?? 0),
      );
      return list;
    }

    final now = DateTime.now();
    final DateTime cutoff = switch (period) {
      MostPlayedPeriod.thisYear => DateTime(now.year, 1, 1),
      MostPlayedPeriod.past12Months => now.subtract(const Duration(days: 365)),
      MostPlayedPeriod.pastWeek => now.subtract(const Duration(days: 7)),
      MostPlayedPeriod.allTime => DateTime.fromMillisecondsSinceEpoch(0),
    };
    final cutoffMs = cutoff.millisecondsSinceEpoch;
    final counts = <String, int>{};
    for (final entry in _playHistory) {
      final ts = (entry['t'] as num?)?.toInt() ?? 0;
      final path = entry['p']?.toString();
      if (path != null && ts >= cutoffMs) {
        counts[path] = (counts[path] ?? 0) + 1;
      }
    }
    final list = _allTracks
        .where((t) => (counts[t.path] ?? 0) > 0 && !_hiddenTracks.contains(t.path))
        .toList();
    list.sort((a, b) => (counts[b.path] ?? 0).compareTo(counts[a.path] ?? 0));
    return list;
  }

  void setMostPlayedPeriod(MostPlayedPeriod period) {
    _mostPlayedPeriod = period;
    notifyListeners();
  }

  Future<void> setAppLanguage(String code) async {
    if (_appLanguage == code) return;
    _appLanguage = code;
    notifyListeners();
    await storage.saveAppLanguage(code);
  }

  int get visibleTrackCount => allVisibleTracks.length;

  List<Track> get allVisibleTracks => _allTracks
      .where((t) => !_hiddenTracks.contains(t.path))
      .toList();

  List<Track> get recentlyAddedTracks {
    final list = allVisibleTracks;
    list.sort((a, b) => b.id.compareTo(a.id));
    return list;
  }

  List<Track> get notPlayedTracks => _allTracks
      .where(
        (t) =>
            (_playCounts[t.path] ?? 0) == 0 && !_hiddenTracks.contains(t.path),
      )
      .toList();

  List<Track> recentlyPlayedForWindow(int? days) {
    final map = {
      for (final t in _allTracks)
        if (!_hiddenTracks.contains(t.path)) t.path: t,
    };
    if (days == null) {
      return _recentlyPlayed
          .map((p) => map[p])
          .whereType<Track>()
          .toList();
    }
    final cutoffMs = DateTime.now()
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    final seen = <String>{};
    final result = <Track>[];
    // Walk playHistory newest-first
    final sorted = List<Map<String, dynamic>>.from(_playHistory)
      ..sort(
        (a, b) =>
            ((b['t'] as num?)?.toInt() ?? 0)
                .compareTo((a['t'] as num?)?.toInt() ?? 0),
      );
    for (final entry in sorted) {
      final ts = (entry['t'] as num?)?.toInt() ?? 0;
      if (ts < cutoffMs) break;
      final path = entry['p']?.toString();
      if (path != null && seen.add(path)) {
        final track = map[path];
        if (track != null) result.add(track);
      }
    }
    return result;
  }

  List<({Track track, int count})> mostPlayedWithCounts({int? sinceMs}) {
    final counts = <String, int>{};
    if (sinceMs == null) {
      counts.addAll(_playCounts);
    } else {
      for (final entry in _playHistory) {
        final ts = (entry['t'] as num?)?.toInt() ?? 0;
        final path = entry['p']?.toString();
        if (path != null && ts >= sinceMs) {
          counts[path] = (counts[path] ?? 0) + 1;
        }
      }
    }
    final items = <({Track track, int count})>[];
    for (final t in _allTracks) {
      if (_hiddenTracks.contains(t.path)) continue;
      final c = counts[t.path] ?? 0;
      if (c > 0) items.add((track: t, count: c));
    }
    items.sort((a, b) => b.count.compareTo(a.count));
    return items;
  }

  List<Track> resolveTracksByPaths(List<String> paths) {
    final map = {for (final t in _allTracks) t.path: t};
    return paths.map((p) => map[p]).whereType<Track>().toList();
  }

  void loadSavedPreferences() {
    _themeSettings = storage.loadTheme();
    _favorites = storage.loadFavorites();
    _recentlyPlayed = storage.loadRecent();
    _playCounts = storage.loadPlayCounts();
    _playlists = storage.loadPlaylists();
    _queues = storage.loadQueues();
    _activeQueueId = storage.loadActiveQueueId();
    _eqEnabled = storage.loadEqEnabled();
    _directBypass = storage.loadDirectBypass();
    _activeOutputProfile = storage.loadOutputProfile();
    _eqProfiles = storage.loadEqProfiles();
    _excludedFolders = storage.loadExcludedFolders();
    _hiddenTracks = storage.loadHiddenTracks();
    _minDurationSec = storage.loadMinDurationSec();
    _crossfadeSec = storage.loadCrossfadeSec();
    _manualLyrics = storage.loadManualLyrics();
    _lyricOffsets = storage.loadLyricOffsets();
    _metadataOverrides = storage.loadMetadataOverrides();
    _swipeSeekEnabled = storage.loadSwipeSeekEnabled();
    _showVisualizer = storage.loadShowVisualizer();
    _keepScreenOnLyrics = storage.loadKeepScreenOnLyrics();
    _autoLoadSidecarLyrics = storage.loadAutoLoadSidecarLyrics();
    _showLyricTimestamps = storage.loadShowLyricTimestamps();
    _notifShowSeekButtons = storage.loadNotifShowSeekButtons();
    _notifShowStopButton = storage.loadNotifShowStopButton();
    _albumArtTapAction = storage.loadAlbumArtTapAction();
    _lyricFontSize = storage.loadLyricFontSize();
    _lyricAlign = storage.loadLyricAlign();
    _lyricSerif = storage.loadLyricSerif();
    _lyricAnimStyle = storage.loadLyricAnimStyle();
    _lyricLineSpacing = storage.loadLyricLineSpacing();
    _fadeInMs = storage.loadFadeInMs();
    _fadeOutMs = storage.loadFadeOutMs();
    _seekStepSec = storage.loadSeekStepSec();
    _pauseOnDisconnect = storage.loadPauseOnDisconnect();
    _resumeOnConnect = storage.loadResumeOnConnect();
    _resumeOnlyIfPausedByDisconnect =
        storage.loadResumeOnlyIfPausedByDisconnect();
    _rememberPositionPerTrack = storage.loadRememberPositionPerTrack();
    _trackPositions = storage.loadTrackPositions();
    _prevRestartThresholdSec = storage.loadPrevRestartThresholdSec();
    _showFileNames = storage.loadShowFileNames();
    _loadAlbumArt = storage.loadLoadAlbumArt();
    _ignoreArticlesSort = storage.loadIgnoreArticlesSort();
    _autoScanOnLaunch = storage.loadAutoScanOnLaunch();
    _playHistory = storage.loadPlayHistory();
    _autoBackupEnabled = storage.loadAutoBackupEnabled();
    _lastAutoBackupIso = storage.loadLastAutoBackupIso();
    _splitMultiTags = storage.loadSplitMultiTags();
    _appLanguage = storage.loadAppLanguage();

    // Instant cached library load so user never has to rescan on every launch!
    _allTracks = storage.loadCachedTracks();
    _allFolders = storage.loadCachedFolders();
    final lastPath = storage.loadLastTrackPath();
    if (lastPath != null && _allTracks.isNotEmpty) {
      for (final t in _allTracks) {
        if (t.path == lastPath) {
          _currentTrack = t;
          break;
        }
      }
    }
  }

  Future<void> initializeAsync() async {
    try {
      audioHandler.setCrossfadeSeconds(_crossfadeSec);
      audioHandler.onTrackChanged = _handleTrackChanged;
      audioHandler.onPlaybackError = (msg) {
        _pendingToast = msg;
        notifyListeners();
      };
      audioHandler.onNeedLoadQueue = () async {
        final queueTracks = resolveTracksByPaths(activeQueue.trackPaths);
        final list = queueTracks.isNotEmpty ? queueTracks : _allTracks;
        if (list.isEmpty) return;
        int idx = 0;
        final currentPath = _currentTrack?.path;
        if (currentPath != null) {
          final found = list.indexWhere((t) => t.path == currentPath);
          if (found >= 0) idx = found;
        }
        await playTracks(list, index: idx);
      };

      audioHandler.playbackState.listen((state) {
        if (_isPlaying != state.playing) {
          _isPlaying = state.playing;
          notifyListeners();
        }
      });

      audioHandler.mediaItem.listen((item) {
        if (item == null) return;
        if (_currentTrack?.path != item.id) {
          final found = _allTracks.where((t) => t.path == item.id);
          if (found.isNotEmpty) {
            _handleTrackChanged(found.first);
          }
        }
      });

      audioHandler.updateNotificationControls(
        showSeekButtons: _notifShowSeekButtons,
        showStopButton: _notifShowStopButton,
      );
      audioHandler.setFadeDurations(
        fadeInMs: _fadeInMs,
        fadeOutMs: _fadeOutMs,
      );
      audioHandler.setSeekStepSeconds(_seekStepSec);
      audioHandler.setPrevRestartThresholdSec(_prevRestartThresholdSec);
      audioHandler.setHeadsetBehavior(
        pauseOnDisconnect: _pauseOnDisconnect,
        resumeOnConnect: _resumeOnConnect,
        resumeOnlyIfPausedByDisconnect: _resumeOnlyIfPausedByDisconnect,
      );
      audioHandler.onPeriodicPositionSave = (ms) {
        storage.saveLastPositionMs(ms);
        final path = _currentTrack?.path;
        if (_rememberPositionPerTrack && path != null) {
          _trackPositions[path] = ms;
          storage.saveTrackPositions(_trackPositions);
        }
      };

      await audioHandler
          .applyEqProfile(
            profile: currentEqProfile,
            eqEnabled: _eqEnabled,
            directBypass: _directBypass,
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {}

    // Check permission on every launch so first-run or revoked installs prompt immediately.
    final hasPerm = await scanner.hasAudioPermission();
    if (!hasPerm) {
      _permissionDenied = true;
      notifyListeners();
      await rescanLibrary();
    } else if (_allTracks.isNotEmpty) {
      // If we have a cached library, restore last queue/track/position immediately!
      await _restoreLastPlayback();
      if (_autoScanOnLaunch) {
        // Non-blocking refresh in background
        rescanLibrary();
      }
    } else {
      await rescanLibrary();
    }
    if (_autoBackupEnabled) {
      performLocalAutoBackup();
    }
  }

  Future<void> _restoreLastPlayback() async {
    final queueTracks = resolveTracksByPaths(activeQueue.trackPaths);
    final lastPath = storage.loadLastTrackPath();
    final lastPosMs = storage.loadLastPositionMs();

    final targetList = queueTracks.isNotEmpty ? queueTracks : _allTracks;
    if (targetList.isEmpty) return;

    int startIdx = 0;
    if (lastPath != null) {
      final found = targetList.indexWhere((t) => t.path == lastPath);
      if (found >= 0) startIdx = found;
    }

    _currentTrack = targetList[startIdx];
    notifyListeners();

    await audioHandler.loadQueue(
      targetList,
      initialIndex: startIdx,
      initialPosition: Duration(milliseconds: lastPosMs.clamp(0, 86400000)),
      autoPlay: false,
    );
    _loadLyricsForTrack(_currentTrack!);
    _extractAdaptiveColor(_currentTrack!);
    _pushArtworkUriToNotification(_currentTrack!);
  }

  Future<void> _pushArtworkUriToNotification(Track track) async {
    try {
      final bytes = await getArtworkBytes(track.id);
      if (bytes == null || bytes.isEmpty) return;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/vexatune_art_${track.id}.jpg');
      if (!file.existsSync()) {
        await file.writeAsBytes(bytes, flush: true);
      }
      audioHandler.updateCurrentArtworkUri(Uri.file(file.path));
    } catch (_) {}
  }

  Future<void> rescanLibrary() async {
    _isScanning = true;
    _scanNotice = null;
    notifyListeners();

    final result = await scanner.scanLibrary(
      excludedFolders: _excludedFolders,
      minDurationSec: _minDurationSec,
      metadataOverrides: _metadataOverrides,
    );

    _allTracks = result.tracks;
    _allFolders = result.allFolders;
    _permissionDenied = result.permissionDenied;
    _isScanning = false;

    if (!result.permissionDenied) {
      storage.saveCachedTracks(_allTracks);
      storage.saveCachedFolders(_allFolders);
    }

    if (result.permissionDenied) {
      _scanNotice = 'Storage permission required to scan local music.';
    } else if (result.skippedUnreadable > 0) {
      _scanNotice =
          'Loaded ${_allTracks.length} tracks (${result.skippedUnreadable} unreadable skipped).';
      _pendingToast = _scanNotice;
    }
    notifyListeners();
  }

  Future<Uint8List?> getArtworkBytes(int songId) async {
    if (!_loadAlbumArt) return null;
    if (_artCache.containsKey(songId)) return _artCache[songId];
    final bytes = await scanner.queryArtworkBytes(songId);
    _artCache[songId] = bytes;
    return bytes;
  }

  void _handleTrackChanged(Track track) {
    _currentTrack = track;
    _recentlyPlayed.remove(track.path);
    _recentlyPlayed.insert(0, track.path);
    if (_recentlyPlayed.length > 100) {
      _recentlyPlayed = _recentlyPlayed.take(100).toList();
    }
    _playCounts[track.path] = (_playCounts[track.path] ?? 0) + 1;
    _playHistory.add({
      'p': track.path,
      't': DateTime.now().millisecondsSinceEpoch,
    });
    if (_playHistory.length > 5000) {
      _playHistory = _playHistory.sublist(_playHistory.length - 5000);
    }
    storage.saveRecent(_recentlyPlayed);
    storage.savePlayCounts(_playCounts);
    storage.savePlayHistory(_playHistory);

    storage.saveLastTrackPath(track.path);
    _loadLyricsForTrack(track);
    _extractAdaptiveColor(track);
    _pushArtworkUriToNotification(track);
    notifyListeners();
  }

  Future<void> _extractAdaptiveColor(Track track) async {
    try {
      final bytes = await getArtworkBytes(track.id);
      if (bytes == null || bytes.isEmpty) {
        _adaptiveAccentColor = null;
        notifyListeners();
        return;
      }
      final palette = await PaletteGenerator.fromImageProvider(
        MemoryImage(bytes),
        maximumColorCount: 12,
      );
      _adaptiveAccentColor =
          palette.vibrantColor?.color ?? palette.dominantColor?.color;
      notifyListeners();
    } catch (_) {
      _adaptiveAccentColor = null;
    }
  }

  Future<void> _loadLyricsForTrack(Track track) async {
    final manual = _manualLyrics[track.path];
    if (manual != null && manual.trim().isNotEmpty) {
      _currentLyrics = LrcParser.parse(manual, sourcePath: 'Manual');
      notifyListeners();
      return;
    }
    if (_autoLoadSidecarLyrics) {
      final sidecarPath = scanner.findSidecarLyricsPath(track.path, title: track.title);
      if (sidecarPath != null) {
        try {
          final content = await File(sidecarPath).readAsString();
          _currentLyrics = LrcParser.parse(content, sourcePath: sidecarPath);
          notifyListeners();
          return;
        } catch (_) {}
      }
    }
    _currentLyrics = LyricsDocument.empty;
    notifyListeners();
  }

  Future<void> saveManualLyricsForCurrent(String text) async {
    if (_currentTrack == null) return;
    _manualLyrics[_currentTrack!.path] = text;
    await storage.saveManualLyrics(_manualLyrics);
    _currentLyrics = LrcParser.parse(text, sourcePath: 'Manual');
    notifyListeners();
  }

  Future<void> importLrcFileForCurrent(String filePath) async {
    if (_currentTrack == null) return;
    try {
      final content = await File(filePath).readAsString();
      _manualLyrics[_currentTrack!.path] = content;
      await storage.saveManualLyrics(_manualLyrics);
      _currentLyrics = LrcParser.parse(content, sourcePath: filePath);
      _pendingToast = 'Lyrics imported successfully.';
      notifyListeners();
    } catch (_) {
      _pendingToast = 'Could not read selected .lrc/.txt file.';
      notifyListeners();
    }
  }

  void adjustLyricOffset(int deltaMs) {
    if (_currentTrack == null) return;
    final key = _currentTrack!.path;
    _lyricOffsets[key] = (_lyricOffsets[key] ?? 0) + deltaMs;
    storage.saveLyricOffsets(_lyricOffsets);
    notifyListeners();
  }

  void resetLyricOffset() {
    if (_currentTrack == null) return;
    _lyricOffsets[_currentTrack!.path] = 0;
    storage.saveLyricOffsets(_lyricOffsets);
    notifyListeners();
  }

  // Library filtering / sorting
  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setSort(LibrarySort sort) {
    _sort = sort;
    notifyListeners();
  }

  void setFolderFilter(String? folder) {
    _selectedFolderFilter = folder;
    notifyListeners();
  }

  Future<void> toggleExcludedFolder(String folder) async {
    if (_excludedFolders.contains(folder)) {
      _excludedFolders.remove(folder);
    } else {
      _excludedFolders.add(folder);
    }
    await storage.saveExcludedFolders(_excludedFolders);
    await rescanLibrary();
  }

  Future<void> hideTrack(Track track) async {
    _hiddenTracks.add(track.path);
    await storage.saveHiddenTracks(_hiddenTracks);
    _pendingToast = 'Hidden "${displayTitle(track)}" (restore in Settings → Library)';
    notifyListeners();
  }

  Future<void> unhideTrack(String path) async {
    _hiddenTracks.remove(path);
    await storage.saveHiddenTracks(_hiddenTracks);
    notifyListeners();
  }

  Future<void> unhideAllTracks() async {
    _hiddenTracks.clear();
    await storage.saveHiddenTracks(_hiddenTracks);
    _pendingToast = 'All hidden tracks restored.';
    notifyListeners();
  }

  Future<void> setMinDurationSec(int seconds) async {
    _minDurationSec = seconds.clamp(0, 180);
    await storage.saveMinDurationSec(_minDurationSec);
    notifyListeners();
  }

  // Playback & Queue operations
  Future<void> playTracks(List<Track> tracks, {int index = 0}) async {
    if (tracks.isEmpty) return;
    final safeIdx = index.clamp(0, tracks.length - 1);
    final updatedQueue = activeQueue.copyWith(
      trackPaths: tracks.map((t) => t.path).toList(),
      currentIndex: safeIdx,
    );
    _replaceQueue(updatedQueue);
    Duration initialPos = Duration.zero;
    if (_rememberPositionPerTrack) {
      final savedMs = _trackPositions[tracks[safeIdx].path] ?? 0;
      final durMs = tracks[safeIdx].duration.inMilliseconds;
      if (savedMs > 2000 && (durMs == 0 || savedMs < durMs - 3000)) {
        initialPos = Duration(milliseconds: savedMs);
      }
    }
    await audioHandler.loadQueue(
      tracks,
      initialIndex: safeIdx,
      initialPosition: initialPos,
      autoPlay: true,
    );
    _currentTrack = tracks[safeIdx];
    notifyListeners();
  }

  Future<void> createQueue(String name) async {
    final session = QueueSession(
      id: _uuid.v4(),
      name: name.trim().isEmpty ? 'Queue ${_queues.length + 1}' : name.trim(),
      trackPaths: const [],
    );
    _queues.add(session);
    _activeQueueId = session.id;
    await storage.saveQueues(_queues);
    await storage.saveActiveQueueId(_activeQueueId);
    notifyListeners();
  }

  Future<void> switchQueue(String queueId) async {
    if (_activeQueueId == queueId) return;
    final target = _queues.firstWhere(
      (q) => q.id == queueId,
      orElse: () => _queues.first,
    );
    _activeQueueId = target.id;
    await storage.saveActiveQueueId(_activeQueueId);
    final resolved = resolveTracksByPaths(target.trackPaths);
    await audioHandler.loadQueue(
      resolved,
      initialIndex: target.currentIndex,
      autoPlay: false,
    );
    notifyListeners();
  }

  Future<void> deleteQueue(String queueId) async {
    if (_queues.length <= 1) return;
    _queues.removeWhere((q) => q.id == queueId);
    if (_activeQueueId == queueId) {
      _activeQueueId = _queues.first.id;
      await storage.saveActiveQueueId(_activeQueueId);
    }
    await storage.saveQueues(_queues);
    notifyListeners();
  }

  Future<void> addToActiveQueue(Track track) async {
    final updated = activeQueue.copyWith(
      trackPaths: [...activeQueue.trackPaths, track.path],
    );
    _replaceQueue(updated);
    await audioHandler.appendTrackToQueue(track);
    _pendingToast = 'Added "${track.title}" to ${updated.name}';
    notifyListeners();
  }

  Future<void> playTrackNext(Track track) async {
    final paths = List<String>.from(activeQueue.trackPaths);
    final idx = audioHandler.currentIndex;
    final insertAt = (idx == null ? 0 : idx + 1).clamp(0, paths.length);
    paths.insert(insertAt, track.path);
    _replaceQueue(activeQueue.copyWith(trackPaths: paths));
    await audioHandler.insertTrackNext(track);
    _pendingToast = '"${track.title}" will play next';
    notifyListeners();
  }

  Future<void> reorderActiveQueue(int oldIndex, int newIndex) async {
    final paths = List<String>.from(activeQueue.trackPaths);
    if (oldIndex < 0 || oldIndex >= paths.length) return;
    final adjNew = newIndex > oldIndex ? newIndex - 1 : newIndex;
    final item = paths.removeAt(oldIndex);
    paths.insert(adjNew, item);
    _replaceQueue(activeQueue.copyWith(trackPaths: paths));
    await audioHandler.moveQueueItem(oldIndex, newIndex);
    notifyListeners();
  }

  Future<void> renameQueue(String queueId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final idx = _queues.indexWhere((q) => q.id == queueId);
    if (idx < 0) return;
    _queues[idx] = _queues[idx].copyWith(name: trimmed);
    await storage.saveQueues(_queues);
    notifyListeners();
  }

  Future<void> addTrackToQueue(String queueId, Track track) async {
    final idx = _queues.indexWhere((q) => q.id == queueId);
    if (idx < 0) return;
    final target = _queues[idx];
    final updatedPaths = [...target.trackPaths, track.path];
    _queues[idx] = target.copyWith(trackPaths: updatedPaths);
    if (queueId == _activeQueueId) {
      await audioHandler.appendTrackToQueue(track);
    }
    await storage.saveQueues(_queues);
    _pendingToast = 'Added to ${target.name}';
    notifyListeners();
  }

  Future<void> clearActiveQueue() async {
    final updated = activeQueue.copyWith(trackPaths: const [], currentIndex: 0);
    _replaceQueue(updated);
    await audioHandler.loadQueue([], autoPlay: false);
    _pendingToast = 'Cleared ${updated.name}';
    notifyListeners();
  }

  Future<void> playNextInQueue(Track track) async {
    final cur = activeQueue;
    final list = List<String>.from(cur.trackPaths);
    final insertAt = (cur.currentIndex + 1).clamp(0, list.length);
    list.insert(insertAt, track.path);
    _replaceQueue(cur.copyWith(trackPaths: list));
    await audioHandler.insertTrackNext(track);
    _pendingToast = 'Playing next: ${displayTitle(track)}';
    notifyListeners();
  }

  Future<void> removeActiveQueueItem(int index) async {
    final paths = List<String>.from(activeQueue.trackPaths);
    if (index < 0 || index >= paths.length) return;
    paths.removeAt(index);
    _replaceQueue(activeQueue.copyWith(trackPaths: paths));
    await audioHandler.removeQueueItemAtIndex(index);
    notifyListeners();
  }

  void _replaceQueue(QueueSession session) {
    final idx = _queues.indexWhere((q) => q.id == session.id);
    if (idx >= 0) {
      _queues[idx] = session;
      storage.saveQueues(_queues);
    }
  }

  // Favorites & Playlists CRUD
  bool isFavorite(Track track) => _favorites.contains(track.path);

  Future<void> toggleFavorite(Track track) async {
    if (_favorites.contains(track.path)) {
      _favorites.remove(track.path);
    } else {
      _favorites.add(track.path);
    }
    await storage.saveFavorites(_favorites);
    notifyListeners();
  }

  Future<void> createPlaylist(String name) async {
    _playlists.add(
      Playlist(
        id: _uuid.v4(),
        name: name.trim(),
        trackPaths: const [],
        createdAt: DateTime.now(),
      ),
    );
    await storage.savePlaylists(_playlists);
    notifyListeners();
  }

  Future<void> renamePlaylist(String id, String newName) async {
    final idx = _playlists.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    _playlists[idx] = _playlists[idx].copyWith(name: newName.trim());
    await storage.savePlaylists(_playlists);
    notifyListeners();
  }

  Future<void> deletePlaylist(String id) async {
    _playlists.removeWhere((p) => p.id == id);
    await storage.savePlaylists(_playlists);
    notifyListeners();
  }

  Future<void> addTrackToPlaylist(String playlistId, Track track) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return;
    final current = List<String>.from(_playlists[idx].trackPaths);
    if (!current.contains(track.path)) {
      current.add(track.path);
      _playlists[idx] = _playlists[idx].copyWith(trackPaths: current);
      await storage.savePlaylists(_playlists);
      _pendingToast = 'Added to ${_playlists[idx].name}';
      notifyListeners();
    }
  }

  Future<void> removeTrackFromPlaylist(String playlistId, int trackIdx) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return;
    final current = List<String>.from(_playlists[idx].trackPaths);
    if (trackIdx >= 0 && trackIdx < current.length) {
      current.removeAt(trackIdx);
      _playlists[idx] = _playlists[idx].copyWith(trackPaths: current);
      await storage.savePlaylists(_playlists);
      notifyListeners();
    }
  }

  Future<void> reorderPlaylistTracks(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return;
    final list = List<String>.from(_playlists[idx].trackPaths);
    final adjNew = newIndex > oldIndex ? newIndex - 1 : newIndex;
    final item = list.removeAt(oldIndex);
    list.insert(adjNew, item);
    _playlists[idx] = _playlists[idx].copyWith(trackPaths: list);
    await storage.savePlaylists(_playlists);
    notifyListeners();
  }

  // Metadata Editor
  Future<void> updateTrackMetadata(
    Track track, {
    required String title,
    required String artist,
    required String album,
    int? year,
  }) async {
    final updated = track.copyWith(
      title: title.trim(),
      artist: artist.trim(),
      album: album.trim(),
      year: year,
    );
    _metadataOverrides[track.path] = updated.toMetadataOverrideJson();
    await storage.saveMetadataOverrides(_metadataOverrides);

    final idx = _allTracks.indexWhere((t) => t.path == track.path);
    if (idx >= 0) {
      _allTracks[idx] = updated;
    }
    if (_currentTrack?.path == track.path) {
      _currentTrack = updated;
    }
    _pendingToast = 'Metadata updated for "${updated.title}"';
    notifyListeners();
  }

  // Theme updates (granular)
  void updateTheme(ThemeSettings next) {
    _themeSettings = next;
    storage.saveTheme(next);
    notifyListeners();
  }

  // Audio Engine & EQ updates
  Future<void> setCrossfadeSec(double seconds) async {
    _crossfadeSec = seconds.clamp(0.0, 12.0);
    audioHandler.setCrossfadeSeconds(_crossfadeSec);
    await storage.saveCrossfadeSec(_crossfadeSec);
    notifyListeners();
  }

  Future<void> setEqEnabled(bool enabled) async {
    _eqEnabled = enabled;
    final clearedBypass = enabled && _directBypass;
    if (clearedBypass) {
      _directBypass = false;
    }
    notifyListeners();
    try {
      await storage.saveEqEnabled(_eqEnabled);
      if (clearedBypass) {
        await storage.saveDirectBypass(false);
      }
      await audioHandler
          .applyEqProfile(
            profile: currentEqProfile,
            eqEnabled: _eqEnabled,
            directBypass: _directBypass,
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // Never leave the toggle visually stuck if native AudioFX hangs or fails
    }
    notifyListeners();
  }

  Future<void> setDirectBypass(bool bypass) async {
    _directBypass = bypass;
    notifyListeners();
    try {
      await storage.saveDirectBypass(_directBypass);
      await audioHandler
          .applyEqProfile(
            profile: currentEqProfile,
            eqEnabled: _eqEnabled,
            directBypass: _directBypass,
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // Never leave the toggle visually stuck if native AudioFX hangs or fails
    }
    notifyListeners();
  }

  Future<void> selectOutputProfile(OutputProfile profile) async {
    _activeOutputProfile = profile;
    await storage.saveOutputProfile(profile);
    await audioHandler.applyEqProfile(
      profile: currentEqProfile,
      eqEnabled: _eqEnabled,
      directBypass: _directBypass,
    );
    notifyListeners();
  }

  Future<void> updateEqProfile(EqProfileState next) async {
    _eqProfiles[_activeOutputProfile] = next;
    await storage.saveEqProfiles(_eqProfiles);
    await audioHandler.applyEqProfile(
      profile: next,
      eqEnabled: _eqEnabled,
      directBypass: _directBypass,
    );
    notifyListeners();
  }

  Future<void> applyEqPreset(EqPreset preset) => updateEqProfile(
        currentEqProfile.copyWith(
          bands: List<double>.from(preset.gainsDb),
          presetName: preset.name,
        ),
      );

  Future<void> setEqBand(int index, double gainDb) {
    final bands = List<double>.from(currentEqProfile.bands);
    bands[index] = gainDb.clamp(-12.0, 12.0);
    return updateEqProfile(
      currentEqProfile.copyWith(bands: bands, presetName: 'Custom'),
    );
  }

  Future<void> resetEqProfile() => updateEqProfile(EqProfileState.flat());

  // Interface toggles
  void setSwipeSeekEnabled(bool v) {
    _swipeSeekEnabled = v;
    storage.saveSwipeSeekEnabled(v);
    notifyListeners();
  }

  void setShowVisualizer(bool v) {
    _showVisualizer = v;
    storage.saveShowVisualizer(v);
    notifyListeners();
  }

  void setKeepScreenOnLyrics(bool v) {
    _keepScreenOnLyrics = v;
    storage.saveKeepScreenOnLyrics(v);
    notifyListeners();
  }

  void setAutoLoadSidecarLyrics(bool v) {
    _autoLoadSidecarLyrics = v;
    storage.saveAutoLoadSidecarLyrics(v);
    notifyListeners();
  }

  void setShowLyricTimestamps(bool v) {
    _showLyricTimestamps = v;
    storage.saveShowLyricTimestamps(v);
    notifyListeners();
  }

  void setAlbumArtTapAction(int action) {
    _albumArtTapAction = action.clamp(0, 3);
    storage.saveAlbumArtTapAction(_albumArtTapAction);
    notifyListeners();
  }

  void setLyricFontSize(int sizeIndex) {
    _lyricFontSize = sizeIndex.clamp(0, 3);
    storage.saveLyricFontSize(_lyricFontSize);
    notifyListeners();
  }

  void setLyricAnimStyle(int style) {
    _lyricAnimStyle = style.clamp(0, 3);
    storage.saveLyricAnimStyle(_lyricAnimStyle);
    notifyListeners();
  }

  void setLyricLineSpacing(int spacing) {
    _lyricLineSpacing = spacing.clamp(0, 2);
    storage.saveLyricLineSpacing(_lyricLineSpacing);
    notifyListeners();
  }

  void setLyricAlign(int alignIndex) {
    _lyricAlign = alignIndex.clamp(0, 2);
    storage.saveLyricAlign(_lyricAlign);
    notifyListeners();
  }

  void setLyricSerif(bool isSerif) {
    _lyricSerif = isSerif;
    storage.saveLyricSerif(isSerif);
    notifyListeners();
  }

  /// Saves lyrics both to app storage AND attempts to write a matching .lrc file
  /// right beside the music file in the same folder.
  Future<void> saveLyricsWithSidecarFile(String text) async {
    final track = _currentTrack;
    if (track == null) return;
    _manualLyrics[track.path] = text;
    await storage.saveManualLyrics(_manualLyrics);

    String sourceLabel = 'Saved in app';
    try {
      final dir = p.dirname(track.path);
      final base = p.basenameWithoutExtension(track.path);
      final lrcFile = File(p.join(dir, '$base.lrc'));
      await lrcFile.writeAsString(text, flush: true);
      sourceLabel = lrcFile.path;
      _pendingToast = 'Saved lyrics to ${p.basename(lrcFile.path)}';
    } catch (_) {
      _pendingToast = 'Saved lyrics in Vexatune (folder write restricted by Android).';
    }
    _currentLyrics = LrcParser.parse(text, sourcePath: sourceLabel);
    notifyListeners();
  }

  void setNotifShowSeekButtons(bool v) {
    _notifShowSeekButtons = v;
    storage.saveNotifShowSeekButtons(v);
    audioHandler.updateNotificationControls(
      showSeekButtons: _notifShowSeekButtons,
      showStopButton: _notifShowStopButton,
    );
    notifyListeners();
  }

  void setNotifShowStopButton(bool v) {
    _notifShowStopButton = v;
    storage.saveNotifShowStopButton(v);
    audioHandler.updateNotificationControls(
      showSeekButtons: _notifShowSeekButtons,
      showStopButton: _notifShowStopButton,
    );
    notifyListeners();
  }

  // Phase 1: Playback & Controls setters
  void setFadeInMs(int ms) {
    _fadeInMs = ms.clamp(0, 1000);
    storage.saveFadeInMs(_fadeInMs);
    audioHandler.setFadeDurations(fadeInMs: _fadeInMs, fadeOutMs: _fadeOutMs);
    notifyListeners();
  }

  void setFadeOutMs(int ms) {
    _fadeOutMs = ms.clamp(0, 1000);
    storage.saveFadeOutMs(_fadeOutMs);
    audioHandler.setFadeDurations(fadeInMs: _fadeInMs, fadeOutMs: _fadeOutMs);
    notifyListeners();
  }

  void setSeekStepSec(int sec) {
    _seekStepSec = sec;
    storage.saveSeekStepSec(sec);
    audioHandler.setSeekStepSeconds(sec);
    notifyListeners();
  }

  void setPrevRestartThresholdSec(int sec) {
    _prevRestartThresholdSec = sec;
    storage.savePrevRestartThresholdSec(sec);
    audioHandler.setPrevRestartThresholdSec(sec);
    notifyListeners();
  }

  void setPauseOnDisconnect(bool v) {
    _pauseOnDisconnect = v;
    storage.savePauseOnDisconnect(v);
    audioHandler.setHeadsetBehavior(
      pauseOnDisconnect: _pauseOnDisconnect,
      resumeOnConnect: _resumeOnConnect,
      resumeOnlyIfPausedByDisconnect: _resumeOnlyIfPausedByDisconnect,
    );
    notifyListeners();
  }

  void setResumeOnConnect(bool v) {
    _resumeOnConnect = v;
    storage.saveResumeOnConnect(v);
    audioHandler.setHeadsetBehavior(
      pauseOnDisconnect: _pauseOnDisconnect,
      resumeOnConnect: _resumeOnConnect,
      resumeOnlyIfPausedByDisconnect: _resumeOnlyIfPausedByDisconnect,
    );
    notifyListeners();
  }

  void setResumeOnlyIfPausedByDisconnect(bool v) {
    _resumeOnlyIfPausedByDisconnect = v;
    storage.saveResumeOnlyIfPausedByDisconnect(v);
    audioHandler.setHeadsetBehavior(
      pauseOnDisconnect: _pauseOnDisconnect,
      resumeOnConnect: _resumeOnConnect,
      resumeOnlyIfPausedByDisconnect: _resumeOnlyIfPausedByDisconnect,
    );
    notifyListeners();
  }

  void setRememberPositionPerTrack(bool v) {
    _rememberPositionPerTrack = v;
    storage.saveRememberPositionPerTrack(v);
    notifyListeners();
  }

  void clearSavedTrackPositions() {
    _trackPositions.clear();
    storage.saveTrackPositions(_trackPositions);
    _pendingToast = 'Cleared saved per-track positions.';
    notifyListeners();
  }

  // Phase 2: Library & Low-End Optimization setters
  void setShowFileNames(bool v) {
    _showFileNames = v;
    storage.saveShowFileNames(v);
    notifyListeners();
  }

  void setLoadAlbumArt(bool v) {
    _loadAlbumArt = v;
    storage.saveLoadAlbumArt(v);
    if (!v) _artCache.clear();
    notifyListeners();
  }

  void setIgnoreArticlesSort(bool v) {
    _ignoreArticlesSort = v;
    storage.saveIgnoreArticlesSort(v);
    notifyListeners();
  }

  void setAutoScanOnLaunch(bool v) {
    _autoScanOnLaunch = v;
    storage.saveAutoScanOnLaunch(v);
    notifyListeners();
  }

  // Phase 3: Open-Source Pro Features setters & helpers
  void setSplitMultiTags(bool v) {
    _splitMultiTags = v;
    storage.saveSplitMultiTags(v);
    notifyListeners();
  }

  void setAutoBackupEnabled(bool v) {
    _autoBackupEnabled = v;
    storage.saveAutoBackupEnabled(v);
    if (v) performLocalAutoBackup(force: true);
    notifyListeners();
  }

  Future<void> performLocalAutoBackup({bool force = false}) async {
    try {
      final now = DateTime.now();
      if (!force && _lastAutoBackupIso != null) {
        final last = DateTime.tryParse(_lastAutoBackupIso!);
        if (last != null && now.difference(last).inHours < 24) {
          return;
        }
      }
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'vexatune_auto_backup.json'));
      await file.writeAsString(storage.exportBackupJson(), flush: true);
      _lastAutoBackupIso = now.toIso8601String();
      await storage.saveLastAutoBackupIso(_lastAutoBackupIso!);
      if (force) {
        _pendingToast = 'Local backup saved.';
      }
      notifyListeners();
    } catch (_) {
      if (force) {
        _pendingToast = 'Could not save local auto-backup.';
        notifyListeners();
      }
    }
  }

  Future<bool> restoreLocalAutoBackup() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'vexatune_auto_backup.json'));
      if (!file.existsSync()) {
        _pendingToast = 'No local auto-backup found yet.';
        notifyListeners();
        return false;
      }
      final raw = await file.readAsString();
      return await importBackupJson(raw);
    } catch (_) {
      _pendingToast = 'Failed to restore local auto-backup.';
      notifyListeners();
      return false;
    }
  }

  String generatePlayStatsCsv() {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final buf = StringBuffer('Title,Artist,Album,PlayCount,DurationSec,Format,FilePath\n');
    for (final t in _allTracks) {
      final plays = _playCounts[t.path] ?? 0;
      if (plays == 0) continue;
      buf.writeln(
        '${esc(t.title)},${esc(t.artist)},${esc(t.album)},$plays,${t.duration.inSeconds},${esc(t.formatDetails)},${esc(t.path)}',
      );
    }
    return buf.toString();
  }

  Future<void> enableLiveVisualizer() async {
    final ok = await scanner.ensureAudioVisualizerPermission();
    _pendingToast = ok
        ? 'Beat-reactive visualizer enabled!'
        : 'Audio visualizer permission denied — using ambient fallback.';
    notifyListeners();
  }

  // Backup import reload
  Future<bool> importBackupJson(String raw) async {
    final ok = await storage.importBackupJson(raw);
    if (ok) {
      _themeSettings = storage.loadTheme();
      _favorites = storage.loadFavorites();
      _playlists = storage.loadPlaylists();
      _eqEnabled = storage.loadEqEnabled();
      _directBypass = storage.loadDirectBypass();
      _activeOutputProfile = storage.loadOutputProfile();
      _eqProfiles = storage.loadEqProfiles();
      _excludedFolders = storage.loadExcludedFolders();
      _hiddenTracks = storage.loadHiddenTracks();
      _minDurationSec = storage.loadMinDurationSec();
      _crossfadeSec = storage.loadCrossfadeSec();
      _lyricOffsets = storage.loadLyricOffsets();
      _metadataOverrides = storage.loadMetadataOverrides();
      _fadeInMs = storage.loadFadeInMs();
      _fadeOutMs = storage.loadFadeOutMs();
      _seekStepSec = storage.loadSeekStepSec();
      _pauseOnDisconnect = storage.loadPauseOnDisconnect();
      _resumeOnConnect = storage.loadResumeOnConnect();
      _resumeOnlyIfPausedByDisconnect =
          storage.loadResumeOnlyIfPausedByDisconnect();
      _rememberPositionPerTrack = storage.loadRememberPositionPerTrack();
      _prevRestartThresholdSec = storage.loadPrevRestartThresholdSec();
      _showFileNames = storage.loadShowFileNames();
      _loadAlbumArt = storage.loadLoadAlbumArt();
      _ignoreArticlesSort = storage.loadIgnoreArticlesSort();
      _autoScanOnLaunch = storage.loadAutoScanOnLaunch();
      _autoBackupEnabled = storage.loadAutoBackupEnabled();
      _splitMultiTags = storage.loadSplitMultiTags();
      audioHandler.setCrossfadeSeconds(_crossfadeSec);
      audioHandler.setFadeDurations(
        fadeInMs: _fadeInMs,
        fadeOutMs: _fadeOutMs,
      );
      audioHandler.setSeekStepSeconds(_seekStepSec);
      audioHandler.setPrevRestartThresholdSec(_prevRestartThresholdSec);
      audioHandler.setHeadsetBehavior(
        pauseOnDisconnect: _pauseOnDisconnect,
        resumeOnConnect: _resumeOnConnect,
        resumeOnlyIfPausedByDisconnect: _resumeOnlyIfPausedByDisconnect,
      );
      await audioHandler.applyEqProfile(
        profile: currentEqProfile,
        eqEnabled: _eqEnabled,
        directBypass: _directBypass,
      );
      _pendingToast = 'Backup imported successfully.';
      notifyListeners();
    }
    return ok;
  }
}
