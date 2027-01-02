import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/eq_model.dart';
import '../models/playlist_model.dart';
import '../models/theme_model.dart';
import '../models/track_model.dart';

class StorageService {
  static const _kTheme = 'velour_theme_v1';
  static const _kFavorites = 'velour_favorites_v1';
  static const _kRecent = 'velour_recent_v1';
  static const _kPlayCounts = 'velour_play_counts_v1';
  static const _kPlaylists = 'velour_playlists_v1';
  static const _kQueues = 'velour_queues_v1';
  static const _kActiveQueueId = 'velour_active_queue_id_v1';
  static const _kEqEnabled = 'velour_eq_enabled_v1';
  static const _kDirectBypass = 'velour_direct_bypass_v1';
  static const _kOutputProfile = 'velour_output_profile_v1';
  static const _kEqProfiles = 'velour_eq_profiles_v1';
  static const _kExcludedFolders = 'velour_excluded_folders_v1';
  static const _kMinDurationSec = 'velour_min_duration_sec_v1';
  static const _kCrossfadeSec = 'velour_crossfade_sec_v1';
  static const _kManualLyrics = 'velour_manual_lyrics_v1';
  static const _kLyricOffsets = 'velour_lyric_offsets_v1';
  static const _kMetadataOverrides = 'velour_metadata_overrides_v1';
  static const _kSwipeSeekEnabled = 'velour_swipe_seek_v1';
  static const _kShowVisualizer = 'velour_show_visualizer_v1';
  static const _kKeepScreenOnLyrics = 'velour_keep_screen_on_lyrics_v1';
  static const _kAutoLoadSidecarLyrics = 'velour_auto_load_lyrics_v1';

  // NEW: persistent library cache, resume playback, timestamps, notification buttons
  static const _kCachedTracks = 'vexatune_cached_tracks_v1';
  static const _kCachedFolders = 'vexatune_cached_folders_v1';
  static const _kLastTrackPath = 'vexatune_last_track_path_v1';
  static const _kLastPositionMs = 'vexatune_last_position_ms_v1';
  static const _kShowLyricTimestamps = 'vexatune_show_lyric_ts_v1';
  static const _kNotifShowSeekButtons = 'vexatune_notif_seek_v1';
  static const _kNotifShowStopButton = 'vexatune_notif_stop_v1';
  static const _kAlbumArtTapAction = 'vexatune_album_tap_action_v1';
  static const _kLyricFontSize = 'vexatune_lyric_font_size_v1';
  static const _kLyricAlign = 'vexatune_lyric_align_v1';
  static const _kLyricSerif = 'vexatune_lyric_serif_v1';
  static const _kLyricAnimStyle = 'vexatune_lyric_anim_style_v1';
  static const _kLyricLineSpacing = 'vexatune_lyric_line_spacing_v1';
  static const _kHiddenTracks = 'vexatune_hidden_tracks_v1';
  static const _kLastSeenChangelogBuild = 'vexatune_last_seen_changelog_build_v1';
  static const _kAppLanguage = 'vexatune_app_language_v1';

  // Phase 1: Playback & Controls (v1.3.0)
  static const _kFadeInMs = 'vexatune_fade_in_ms_v1';
  static const _kFadeOutMs = 'vexatune_fade_out_ms_v1';
  static const _kSeekStepSec = 'vexatune_seek_step_sec_v1';
  static const _kPauseOnDisconnect = 'vexatune_pause_on_disconnect_v1';
  static const _kResumeOnConnect = 'vexatune_resume_on_connect_v1';
  static const _kResumeOnlyIfDisconnect = 'vexatune_resume_only_disconnect_v1';
  static const _kRememberPosPerTrack = 'vexatune_remember_pos_per_track_v1';
  static const _kTrackPositions = 'vexatune_track_positions_v1';
  static const _kPrevRestartThresholdSec = 'vexatune_prev_restart_sec_v1';

  // Phase 2: Library & Low-End Optimization (v1.4.0)
  static const _kShowFileNames = 'vexatune_show_file_names_v1';
  static const _kLoadAlbumArt = 'vexatune_load_album_art_v1';
  static const _kIgnoreArticlesSort = 'vexatune_ignore_articles_sort_v1';
  static const _kAutoScanOnLaunch = 'vexatune_auto_scan_launch_v1';

  // Phase 3: Open-Source Pro Features (v1.4.0)
  static const _kPlayHistory = 'vexatune_play_history_v1';
  static const _kAutoBackupEnabled = 'vexatune_auto_backup_enabled_v1';
  static const _kLastAutoBackupIso = 'vexatune_last_auto_backup_iso_v1';
  static const _kSplitMultiTags = 'vexatune_split_multi_tags_v1';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Cached Library (instant load on restart — no forced rescan!)
  List<Track> loadCachedTracks() {
    final raw = _prefs.getString(_kCachedTracks);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedTracks(List<Track> tracks) => _prefs.setString(
        _kCachedTracks,
        jsonEncode(tracks.map((t) => t.toJson()).toList()),
      );

  List<String> loadCachedFolders() =>
      _prefs.getStringList(_kCachedFolders) ?? [];

  Future<void> saveCachedFolders(List<String> folders) =>
      _prefs.setStringList(_kCachedFolders, folders);

  // Resume playback state
  String? loadLastTrackPath() => _prefs.getString(_kLastTrackPath);
  Future<void> saveLastTrackPath(String path) =>
      _prefs.setString(_kLastTrackPath, path);

  int loadLastPositionMs() => _prefs.getInt(_kLastPositionMs) ?? 0;
  Future<void> saveLastPositionMs(int ms) =>
      _prefs.setInt(_kLastPositionMs, ms);

  // Lyric timestamps visibility
  bool loadShowLyricTimestamps() =>
      _prefs.getBool(_kShowLyricTimestamps) ?? true;
  Future<void> saveShowLyricTimestamps(bool v) =>
      _prefs.setBool(_kShowLyricTimestamps, v);

  // Notification customization
  bool loadNotifShowSeekButtons() =>
      _prefs.getBool(_kNotifShowSeekButtons) ?? false;
  Future<void> saveNotifShowSeekButtons(bool v) =>
      _prefs.setBool(_kNotifShowSeekButtons, v);

  bool loadNotifShowStopButton() =>
      _prefs.getBool(_kNotifShowStopButton) ?? true;
  Future<void> saveNotifShowStopButton(bool v) =>
      _prefs.setBool(_kNotifShowStopButton, v);

  // Album art tap action: 0=nothing, 1=showLyrics, 2=viewArt, 3=playPause
  int loadAlbumArtTapAction() => _prefs.getInt(_kAlbumArtTapAction) ?? 1;
  Future<void> saveAlbumArtTapAction(int v) =>
      _prefs.setInt(_kAlbumArtTapAction, v);

  // Lyrics appearance
  int loadLyricFontSize() => _prefs.getInt(_kLyricFontSize) ?? 1; // 0=S, 1=M, 2=L
  Future<void> saveLyricFontSize(int v) => _prefs.setInt(_kLyricFontSize, v);

  int loadLyricAlign() => _prefs.getInt(_kLyricAlign) ?? 1; // 0=L, 1=C, 2=R
  Future<void> saveLyricAlign(int v) => _prefs.setInt(_kLyricAlign, v);

  bool loadLyricSerif() => _prefs.getBool(_kLyricSerif) ?? false;
  Future<void> saveLyricSerif(bool v) => _prefs.setBool(_kLyricSerif, v);

  // 0=Classic, 1=Fade & Focus, 2=Blur Focus, 3=Scale Pop
  int loadLyricAnimStyle() => _prefs.getInt(_kLyricAnimStyle) ?? 2;
  Future<void> saveLyricAnimStyle(int v) => _prefs.setInt(_kLyricAnimStyle, v);

  // 0=Compact, 1=Normal, 2=Relaxed
  int loadLyricLineSpacing() => _prefs.getInt(_kLyricLineSpacing) ?? 1;
  Future<void> saveLyricLineSpacing(int v) =>
      _prefs.setInt(_kLyricLineSpacing, v);

  Set<String> loadHiddenTracks() =>
      (_prefs.getStringList(_kHiddenTracks) ?? const []).toSet();
  Future<void> saveHiddenTracks(Set<String> paths) =>
      _prefs.setStringList(_kHiddenTracks, paths.toList());

  // Phase 1: Playback & Controls
  int loadFadeInMs() => (_prefs.getInt(_kFadeInMs) ?? 0).clamp(0, 1000);
  Future<void> saveFadeInMs(int ms) => _prefs.setInt(_kFadeInMs, ms.clamp(0, 1000));

  int loadFadeOutMs() => (_prefs.getInt(_kFadeOutMs) ?? 0).clamp(0, 1000);
  Future<void> saveFadeOutMs(int ms) => _prefs.setInt(_kFadeOutMs, ms.clamp(0, 1000));

  int loadSeekStepSec() => _prefs.getInt(_kSeekStepSec) ?? 10;
  Future<void> saveSeekStepSec(int sec) => _prefs.setInt(_kSeekStepSec, sec);

  bool loadPauseOnDisconnect() => _prefs.getBool(_kPauseOnDisconnect) ?? true;
  Future<void> savePauseOnDisconnect(bool v) =>
      _prefs.setBool(_kPauseOnDisconnect, v);

  bool loadResumeOnConnect() => _prefs.getBool(_kResumeOnConnect) ?? false;
  Future<void> saveResumeOnConnect(bool v) =>
      _prefs.setBool(_kResumeOnConnect, v);

  bool loadResumeOnlyIfPausedByDisconnect() =>
      _prefs.getBool(_kResumeOnlyIfDisconnect) ?? true;
  Future<void> saveResumeOnlyIfPausedByDisconnect(bool v) =>
      _prefs.setBool(_kResumeOnlyIfDisconnect, v);

  bool loadRememberPositionPerTrack() =>
      _prefs.getBool(_kRememberPosPerTrack) ?? false;
  Future<void> saveRememberPositionPerTrack(bool v) =>
      _prefs.setBool(_kRememberPosPerTrack, v);

  Map<String, int> loadTrackPositions() {
    final raw = _prefs.getString(_kTrackPositions);
    if (raw == null) return {};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  Future<void> saveTrackPositions(Map<String, int> map) =>
      _prefs.setString(_kTrackPositions, jsonEncode(map));

  // 0 = always go to previous, 3 = restart if >3s, 5 = restart if >5s
  int loadPrevRestartThresholdSec() =>
      _prefs.getInt(_kPrevRestartThresholdSec) ?? 3;
  Future<void> savePrevRestartThresholdSec(int sec) =>
      _prefs.setInt(_kPrevRestartThresholdSec, sec);

  // Phase 2: Library & Low-End Optimization
  bool loadShowFileNames() => _prefs.getBool(_kShowFileNames) ?? false;
  Future<void> saveShowFileNames(bool v) => _prefs.setBool(_kShowFileNames, v);

  bool loadLoadAlbumArt() => _prefs.getBool(_kLoadAlbumArt) ?? true;
  Future<void> saveLoadAlbumArt(bool v) => _prefs.setBool(_kLoadAlbumArt, v);

  bool loadIgnoreArticlesSort() =>
      _prefs.getBool(_kIgnoreArticlesSort) ?? true;
  Future<void> saveIgnoreArticlesSort(bool v) =>
      _prefs.setBool(_kIgnoreArticlesSort, v);

  bool loadAutoScanOnLaunch() => _prefs.getBool(_kAutoScanOnLaunch) ?? false;
  Future<void> saveAutoScanOnLaunch(bool v) =>
      _prefs.setBool(_kAutoScanOnLaunch, v);

  // Phase 3: Open-Source Pro Features
  List<Map<String, dynamic>> loadPlayHistory() {
    final raw = _prefs.getString(_kPlayHistory);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePlayHistory(List<Map<String, dynamic>> history) =>
      _prefs.setString(_kPlayHistory, jsonEncode(history));

  bool loadAutoBackupEnabled() => _prefs.getBool(_kAutoBackupEnabled) ?? false;
  Future<void> saveAutoBackupEnabled(bool v) =>
      _prefs.setBool(_kAutoBackupEnabled, v);

  String? loadLastAutoBackupIso() => _prefs.getString(_kLastAutoBackupIso);
  Future<void> saveLastAutoBackupIso(String iso) =>
      _prefs.setString(_kLastAutoBackupIso, iso);

  bool loadSplitMultiTags() => _prefs.getBool(_kSplitMultiTags) ?? true;
  Future<void> saveSplitMultiTags(bool v) =>
      _prefs.setBool(_kSplitMultiTags, v);

  // Theme
  ThemeSettings loadTheme() {
    final raw = _prefs.getString(_kTheme);
    if (raw == null) return const ThemeSettings();
    try {
      return ThemeSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ThemeSettings();
    }
  }

  Future<void> saveTheme(ThemeSettings settings) =>
      _prefs.setString(_kTheme, jsonEncode(settings.toJson()));

  // Favorites, recent, play counts
  Set<String> loadFavorites() =>
      (_prefs.getStringList(_kFavorites) ?? const []).toSet();

  Future<void> saveFavorites(Set<String> paths) =>
      _prefs.setStringList(_kFavorites, paths.toList());

  List<String> loadRecent() => _prefs.getStringList(_kRecent) ?? [];

  Future<void> saveRecent(List<String> paths) =>
      _prefs.setStringList(_kRecent, paths);

  Map<String, int> loadPlayCounts() {
    final raw = _prefs.getString(_kPlayCounts);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  Future<void> savePlayCounts(Map<String, int> counts) =>
      _prefs.setString(_kPlayCounts, jsonEncode(counts));

  // Playlists
  List<Playlist> loadPlaylists() {
    final raw = _prefs.getString(_kPlaylists);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Playlist.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePlaylists(List<Playlist> playlists) => _prefs.setString(
        _kPlaylists,
        jsonEncode(playlists.map((p) => p.toJson()).toList()),
      );

  // Queues
  List<QueueSession> loadQueues() {
    final raw = _prefs.getString(_kQueues);
    if (raw == null) {
      return [const QueueSession(id: 'q-main', name: 'Main Queue', trackPaths: [])];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .map((e) => QueueSession.fromJson(e as Map<String, dynamic>))
          .toList();
      if (parsed.isEmpty) {
        return [const QueueSession(id: 'q-main', name: 'Main Queue', trackPaths: [])];
      }
      return parsed;
    } catch (_) {
      return [const QueueSession(id: 'q-main', name: 'Main Queue', trackPaths: [])];
    }
  }

  Future<void> saveQueues(List<QueueSession> queues) => _prefs.setString(
        _kQueues,
        jsonEncode(queues.map((q) => q.toJson()).toList()),
      );

  String loadActiveQueueId() => _prefs.getString(_kActiveQueueId) ?? 'q-main';

  Future<void> saveActiveQueueId(String id) =>
      _prefs.setString(_kActiveQueueId, id);

  // EQ
  bool loadEqEnabled() => _prefs.getBool(_kEqEnabled) ?? true;
  Future<void> saveEqEnabled(bool value) => _prefs.setBool(_kEqEnabled, value);

  bool loadDirectBypass() => _prefs.getBool(_kDirectBypass) ?? false;
  Future<void> saveDirectBypass(bool value) =>
      _prefs.setBool(_kDirectBypass, value);

  OutputProfile loadOutputProfile() {
    final name = _prefs.getString(_kOutputProfile);
    return OutputProfile.values.firstWhere(
      (p) => p.name == name,
      orElse: () => OutputProfile.wired,
    );
  }

  Future<void> saveOutputProfile(OutputProfile profile) =>
      _prefs.setString(_kOutputProfile, profile.name);

  Map<OutputProfile, EqProfileState> loadEqProfiles() {
    final result = <OutputProfile, EqProfileState>{
      for (final p in OutputProfile.values) p: EqProfileState.flat(),
    };
    final raw = _prefs.getString(_kEqProfiles);
    if (raw == null) return result;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      for (final p in OutputProfile.values) {
        final item = decoded[p.name];
        if (item is Map<String, dynamic>) {
          result[p] = EqProfileState.fromJson(item);
        }
      }
    } catch (_) {}
    return result;
  }

  Future<void> saveEqProfiles(Map<OutputProfile, EqProfileState> profiles) {
    final map = {
      for (final entry in profiles.entries) entry.key.name: entry.value.toJson(),
    };
    return _prefs.setString(_kEqProfiles, jsonEncode(map));
  }

  // Library settings
  Set<String> loadExcludedFolders() =>
      (_prefs.getStringList(_kExcludedFolders) ?? const []).toSet();
  Future<void> saveExcludedFolders(Set<String> folders) =>
      _prefs.setStringList(_kExcludedFolders, folders.toList());

  int loadMinDurationSec() => _prefs.getInt(_kMinDurationSec) ?? 10;
  Future<void> saveMinDurationSec(int seconds) =>
      _prefs.setInt(_kMinDurationSec, seconds);

  double loadCrossfadeSec() => _prefs.getDouble(_kCrossfadeSec) ?? 0.0;
  Future<void> saveCrossfadeSec(double seconds) =>
      _prefs.setDouble(_kCrossfadeSec, seconds);

  // Lyrics & metadata overrides
  Map<String, String> loadManualLyrics() => _loadStringMap(_kManualLyrics);
  Future<void> saveManualLyrics(Map<String, String> map) =>
      _prefs.setString(_kManualLyrics, jsonEncode(map));

  Map<String, int> loadLyricOffsets() {
    final raw = _prefs.getString(_kLyricOffsets);
    if (raw == null) return {};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  Future<void> saveLyricOffsets(Map<String, int> map) =>
      _prefs.setString(_kLyricOffsets, jsonEncode(map));

  Map<String, Map<String, dynamic>> loadMetadataOverrides() {
    final raw = _prefs.getString(_kMetadataOverrides);
    if (raw == null) return {};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)));
    } catch (_) {
      return {};
    }
  }

  Future<void> saveMetadataOverrides(Map<String, Map<String, dynamic>> map) =>
      _prefs.setString(_kMetadataOverrides, jsonEncode(map));

  // Interface toggles
  bool loadSwipeSeekEnabled() => _prefs.getBool(_kSwipeSeekEnabled) ?? true;
  Future<void> saveSwipeSeekEnabled(bool v) =>
      _prefs.setBool(_kSwipeSeekEnabled, v);

  bool loadShowVisualizer() => _prefs.getBool(_kShowVisualizer) ?? true;
  Future<void> saveShowVisualizer(bool v) =>
      _prefs.setBool(_kShowVisualizer, v);

  bool loadKeepScreenOnLyrics() => _prefs.getBool(_kKeepScreenOnLyrics) ?? false;
  Future<void> saveKeepScreenOnLyrics(bool v) =>
      _prefs.setBool(_kKeepScreenOnLyrics, v);

  bool loadAutoLoadSidecarLyrics() =>
      _prefs.getBool(_kAutoLoadSidecarLyrics) ?? true;
  Future<void> saveAutoLoadSidecarLyrics(bool v) =>
      _prefs.setBool(_kAutoLoadSidecarLyrics, v);

  // Full JSON backup export / import
  String exportBackupJson() {
    final payload = {
      'app': 'Vexatune',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'theme': loadTheme().toJson(),
      'favorites': loadFavorites().toList(),
      'playlists': loadPlaylists().map((p) => p.toJson()).toList(),
      'eqEnabled': loadEqEnabled(),
      'directBypass': loadDirectBypass(),
      'outputProfile': loadOutputProfile().name,
      'eqProfiles': {
        for (final entry in loadEqProfiles().entries)
          entry.key.name: entry.value.toJson(),
      },
      'excludedFolders': loadExcludedFolders().toList(),
      'hiddenTracks': loadHiddenTracks().toList(),
      'minDurationSec': loadMinDurationSec(),
      'crossfadeSec': loadCrossfadeSec(),
      'lyricOffsets': loadLyricOffsets(),
      'metadataOverrides': loadMetadataOverrides(),
      'fadeInMs': loadFadeInMs(),
      'fadeOutMs': loadFadeOutMs(),
      'seekStepSec': loadSeekStepSec(),
      'pauseOnDisconnect': loadPauseOnDisconnect(),
      'resumeOnConnect': loadResumeOnConnect(),
      'resumeOnlyIfPausedByDisconnect': loadResumeOnlyIfPausedByDisconnect(),
      'rememberPositionPerTrack': loadRememberPositionPerTrack(),
      'prevRestartThresholdSec': loadPrevRestartThresholdSec(),
      'showFileNames': loadShowFileNames(),
      'loadAlbumArt': loadLoadAlbumArt(),
      'ignoreArticlesSort': loadIgnoreArticlesSort(),
      'autoScanOnLaunch': loadAutoScanOnLaunch(),
      'autoBackupEnabled': loadAutoBackupEnabled(),
      'splitMultiTags': loadSplitMultiTags(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<bool> importBackupJson(String jsonString) async {
    try {
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      if (data['theme'] is Map<String, dynamic>) {
        await saveTheme(
          ThemeSettings.fromJson(data['theme'] as Map<String, dynamic>),
        );
      }
      if (data['favorites'] is List) {
        await saveFavorites(
          (data['favorites'] as List).map((e) => e.toString()).toSet(),
        );
      }
      if (data['playlists'] is List) {
        final playlists = (data['playlists'] as List)
            .whereType<Map<String, dynamic>>()
            .map(Playlist.fromJson)
            .toList();
        await savePlaylists(playlists);
      }
      if (data['eqEnabled'] is bool) {
        await saveEqEnabled(data['eqEnabled'] as bool);
      }
      if (data['directBypass'] is bool) {
        await saveDirectBypass(data['directBypass'] as bool);
      }
      if (data['outputProfile'] is String) {
        final p = OutputProfile.values.firstWhere(
          (e) => e.name == data['outputProfile'],
          orElse: () => OutputProfile.wired,
        );
        await saveOutputProfile(p);
      }
      if (data['eqProfiles'] is Map<String, dynamic>) {
        final rawMap = data['eqProfiles'] as Map<String, dynamic>;
        final profiles = loadEqProfiles();
        for (final profile in OutputProfile.values) {
          final item = rawMap[profile.name];
          if (item is Map<String, dynamic>) {
            profiles[profile] = EqProfileState.fromJson(item);
          }
        }
        await saveEqProfiles(profiles);
      }
      if (data['excludedFolders'] is List) {
        await saveExcludedFolders(
          (data['excludedFolders'] as List).map((e) => e.toString()).toSet(),
        );
      }
      if (data['hiddenTracks'] is List) {
        await saveHiddenTracks(
          (data['hiddenTracks'] as List).map((e) => e.toString()).toSet(),
        );
      }
      if (data['minDurationSec'] is num) {
        await saveMinDurationSec((data['minDurationSec'] as num).toInt());
      }
      if (data['crossfadeSec'] is num) {
        await saveCrossfadeSec((data['crossfadeSec'] as num).toDouble());
      }
      if (data['lyricOffsets'] is Map<String, dynamic>) {
        final offsets = (data['lyricOffsets'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toInt()));
        await saveLyricOffsets(offsets);
      }
      if (data['metadataOverrides'] is Map<String, dynamic>) {
        final overrides = (data['metadataOverrides'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)));
        await saveMetadataOverrides(overrides);
      }
      if (data['fadeInMs'] is num) {
        await saveFadeInMs((data['fadeInMs'] as num).toInt());
      }
      if (data['fadeOutMs'] is num) {
        await saveFadeOutMs((data['fadeOutMs'] as num).toInt());
      }
      if (data['seekStepSec'] is num) {
        await saveSeekStepSec((data['seekStepSec'] as num).toInt());
      }
      if (data['pauseOnDisconnect'] is bool) {
        await savePauseOnDisconnect(data['pauseOnDisconnect'] as bool);
      }
      if (data['resumeOnConnect'] is bool) {
        await saveResumeOnConnect(data['resumeOnConnect'] as bool);
      }
      if (data['resumeOnlyIfPausedByDisconnect'] is bool) {
        await saveResumeOnlyIfPausedByDisconnect(
          data['resumeOnlyIfPausedByDisconnect'] as bool,
        );
      }
      if (data['rememberPositionPerTrack'] is bool) {
        await saveRememberPositionPerTrack(
          data['rememberPositionPerTrack'] as bool,
        );
      }
      if (data['prevRestartThresholdSec'] is num) {
        await savePrevRestartThresholdSec(
          (data['prevRestartThresholdSec'] as num).toInt(),
        );
      }
      if (data['showFileNames'] is bool) {
        await saveShowFileNames(data['showFileNames'] as bool);
      }
      if (data['loadAlbumArt'] is bool) {
        await saveLoadAlbumArt(data['loadAlbumArt'] as bool);
      }
      if (data['ignoreArticlesSort'] is bool) {
        await saveIgnoreArticlesSort(data['ignoreArticlesSort'] as bool);
      }
      if (data['autoScanOnLaunch'] is bool) {
        await saveAutoScanOnLaunch(data['autoScanOnLaunch'] as bool);
      }
      if (data['autoBackupEnabled'] is bool) {
        await saveAutoBackupEnabled(data['autoBackupEnabled'] as bool);
      }
      if (data['splitMultiTags'] is bool) {
        await saveSplitMultiTags(data['splitMultiTags'] as bool);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  int getLastSeenChangelogBuild() =>
      _prefs.getInt(_kLastSeenChangelogBuild) ?? 0;

  Future<void> saveLastSeenChangelogBuild(int build) =>
      _prefs.setInt(_kLastSeenChangelogBuild, build);

  String loadAppLanguage() => _prefs.getString(_kAppLanguage) ?? 'en';

  Future<void> saveAppLanguage(String code) =>
      _prefs.setString(_kAppLanguage, code);

  Map<String, String> _loadStringMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return {};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }
}
