import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../models/eq_model.dart';
import '../models/track_model.dart';

enum SleepTimerOption {
  off('Off', null),
  m5('5 min', Duration(minutes: 5)),
  m15('15 min', Duration(minutes: 15)),
  m30('30 min', Duration(minutes: 30)),
  m60('60 min', Duration(minutes: 60)),
  endOfTrack('End of Track', null);

  final String label;
  final Duration? duration;
  const SleepTimerOption(this.label, this.duration);
}

/// True background playback handler powered by just_audio + audio_service.
/// Supports gapless ConcatenatingAudioSource, AndroidEqualizer, AndroidLoudnessEnhancer,
/// Direct/Bypass EQ, A–B Loop, Crossfade, Speed (0.5x–2.0x), and Sleep Timer.
class VexatuneAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  late final AndroidEqualizer _equalizer;
  late final AndroidLoudnessEnhancer _loudnessEnhancer;
  late final AudioPlayer _player;

  ConcatenatingAudioSource _playlistSource =
      ConcatenatingAudioSource(children: []);
  List<Track> _currentTracks = [];

  bool _eqSupported = true;
  bool get eqSupported => _eqSupported;
  String? _eqFallbackReason;
  String? get eqFallbackReason => _eqFallbackReason;

  // A–B loop markers
  Duration? _loopA;
  Duration? _loopB;
  Duration? get loopA => _loopA;
  Duration? get loopB => _loopB;

  // Crossfade duration (0..12s)
  double _crossfadeSeconds = 0.0;
  bool _isCrossfading = false;

  // Phase 1: Fade-in / Fade-out, Seek step, Headset disconnect/connect, Prev threshold
  int _fadeInMs = 0;
  int _fadeOutMs = 0;
  double _targetVolume = 1.0;
  bool _isFading = false;
  int _seekStepSec = 10;
  int _prevRestartThresholdSec = 3;
  bool _pauseOnDisconnect = true;
  bool _resumeOnConnect = false;
  bool _resumeOnlyIfPausedByDisconnect = true;
  bool _pausedByDisconnect = false;

  // Sleep timer
  SleepTimerOption _sleepOption = SleepTimerOption.off;
  SleepTimerOption get sleepOption => _sleepOption;
  Timer? _sleepTimer;
  DateTime? _sleepDeadline;
  DateTime? get sleepDeadline => _sleepDeadline;

  // Callbacks
  void Function(Track track)? onTrackChanged;
  void Function(String message)? onPlaybackError;
  Future<void> Function()? onNeedLoadQueue;

  VexatuneAudioHandler() {
    _equalizer = AndroidEqualizer();
    _loudnessEnhancer = AndroidLoudnessEnhancer();

    _player = AudioPlayer(
      audioPipeline: AudioPipeline(
        androidAudioEffects: [
          _equalizer,
          _loudnessEnhancer,
        ],
      ),
    );

    _init();
  }

  /// High-frequency position stream (~60ms intervals) for smooth synced lyrics & seek bar.
  Stream<Duration> get highFrequencyPositionStream =>
      _player.createPositionStream(
        steps: 800,
        minPeriod: const Duration(milliseconds: 50),
        maxPeriod: const Duration(milliseconds: 120),
      );

  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<int?> get currentIndexStream => _player.currentIndexStream;
  Stream<double> get speedStream => _player.speedStream;
  Stream<double> get pitchStream => _player.pitchStream;
  double get currentPitch => _player.pitch;
  double get currentSpeed => _player.speed;
  Stream<LoopMode> get loopModeStream => _player.loopModeStream;
  Stream<bool> get shuffleModeEnabledStream => _player.shuffleModeEnabledStream;
  Stream<int?> get androidAudioSessionIdStream => _player.androidAudioSessionIdStream;
  int? get androidAudioSessionId => _player.androidAudioSessionId;

  bool _notifShowSeekButtons = false;
  bool _notifShowStopButton = true;
  DateTime _lastPosSave = DateTime.fromMillisecondsSinceEpoch(0);
  void Function(int ms)? onPeriodicPositionSave;

  void updateNotificationControls({
    required bool showSeekButtons,
    required bool showStopButton,
  }) {
    _notifShowSeekButtons = showSeekButtons;
    _notifShowStopButton = showStopButton;
    _broadcastState(_player.playbackEvent);
  }

  void setFadeDurations({required int fadeInMs, required int fadeOutMs}) {
    _fadeInMs = fadeInMs.clamp(0, 1000);
    _fadeOutMs = fadeOutMs.clamp(0, 1000);
  }

  void setSeekStepSeconds(int seconds) {
    _seekStepSec = seconds.clamp(1, 60);
  }

  void setPrevRestartThresholdSec(int seconds) {
    _prevRestartThresholdSec = seconds;
  }

  void setHeadsetBehavior({
    required bool pauseOnDisconnect,
    required bool resumeOnConnect,
    required bool resumeOnlyIfPausedByDisconnect,
  }) {
    _pauseOnDisconnect = pauseOnDisconnect;
    _resumeOnConnect = resumeOnConnect;
    _resumeOnlyIfPausedByDisconnect = resumeOnlyIfPausedByDisconnect;
  }

  void updateCurrentArtworkUri(Uri artUri) {
    final current = mediaItem.value;
    if (current == null) return;
    mediaItem.add(current.copyWith(artUri: artUri));
  }

  Duration get position => _player.position;
  Duration? get duration => _player.duration;
  bool get playing => _player.playing;
  int? get currentIndex => _player.currentIndex;

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    // Pause on headset / Bluetooth disconnect
    session.becomingNoisyEventStream.listen((_) {
      if (_pauseOnDisconnect && _player.playing) {
        _pausedByDisconnect = true;
        pause();
      }
    });

    // Optional resume on headset / Bluetooth connect
    session.devicesChangedEventStream.listen((event) {
      if (!_resumeOnConnect) return;
      final addedOutput = event.devicesAdded.any(
        (d) =>
            d.isOutput &&
            (d.type == AudioDeviceType.wiredHeadset ||
                d.type == AudioDeviceType.wiredHeadphones ||
                d.type == AudioDeviceType.bluetoothA2dp ||
                d.type == AudioDeviceType.bluetoothSco ||
                d.type.name.toLowerCase().contains('usb')),
      );
      if (addedOutput && !_player.playing) {
        if (!_resumeOnlyIfPausedByDisconnect || _pausedByDisconnect) {
          _pausedByDisconnect = false;
          play();
        }
      }
    });

    // Handle AndroidEqualizer parameter availability gracefully.
    try {
      await _equalizer.setEnabled(true);
      await _equalizer.parameters;
    } catch (_) {
      _eqSupported = false;
      _eqFallbackReason =
          'This Android device blocks native Equalizer FX for this output. Volume, Balance, and Preamp remain available.';
    }

    _player.playbackEventStream.listen(_broadcastState);

    _player.sequenceStateStream.listen((seqState) {
      final tag = seqState?.currentSource?.tag;
      if (tag is MediaItem) {
        final match = _currentTracks.where((t) => t.path == tag.id);
        if (match.isNotEmpty) {
          final track = match.first;
          if (mediaItem.value?.id != track.path) {
            mediaItem.add(_trackToMediaItem(track));
            onTrackChanged?.call(track);
            _loopA = null;
            _loopB = null;
          }
          return;
        }
      }
      final idx = seqState?.currentIndex;
      if (idx != null && idx >= 0 && idx < _currentTracks.length) {
        final track = _currentTracks[idx];
        if (mediaItem.value?.id != track.path) {
          mediaItem.add(_trackToMediaItem(track));
          onTrackChanged?.call(track);
          _loopA = null;
          _loopB = null;
        }
      }
    });

    // High-precision loop monitor for A–B loop, crossfade trigger, and End-of-Track sleep timer.
    highFrequencyPositionStream.listen((pos) {
      if (_loopA != null && _loopB != null && pos >= _loopB!) {
        seek(_loopA!);
        return;
      }

      if (_player.playing) {
        final now = DateTime.now();
        if (now.difference(_lastPosSave).inSeconds >= 3) {
          _lastPosSave = now;
          onPeriodicPositionSave?.call(pos.inMilliseconds);
        }
      }

      final dur = _player.duration;
      if (_crossfadeSeconds > 0.5 &&
          dur != null &&
          dur.inSeconds > 15 &&
          _player.playing &&
          !_isCrossfading &&
          _player.hasNext) {
        final remainingMs = dur.inMilliseconds - pos.inMilliseconds;
        if (remainingMs > 0 && remainingMs <= (_crossfadeSeconds * 1000).round()) {
          _triggerCrossfadeAdvance();
        }
      }
    });

    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed &&
          _sleepOption == SleepTimerOption.endOfTrack) {
        pause();
        setSleepTimer(SleepTimerOption.off);
      }
    });
  }

  Future<void> loadQueue(
    List<Track> tracks, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
  }) async {
    _currentTracks = List<Track>.from(tracks);
    if (tracks.isEmpty) {
      await _player.stop();
      queue.add([]);
      mediaItem.add(null);
      return;
    }

    final safeIndex = initialIndex.clamp(0, tracks.length - 1);
    final sources = <AudioSource>[];
    for (final track in tracks) {
      sources.add(
        AudioSource.uri(
          Uri.file(track.path),
          tag: _trackToMediaItem(track),
        ),
      );
    }

    // Native gapless playback via ConcatenatingAudioSource.
    _playlistSource = ConcatenatingAudioSource(
      useLazyPreparation: true,
      children: sources,
    );

    queue.add(tracks.map(_trackToMediaItem).toList());
    mediaItem.add(_trackToMediaItem(tracks[safeIndex]));

    try {
      await _player.setAudioSource(
        _playlistSource,
        initialIndex: safeIndex,
        initialPosition: initialPosition,
      );
      if (autoPlay) {
        await _player.play();
      }
    } catch (e) {
      onPlaybackError?.call(
        'Skipped unreadable file: ${tracks[safeIndex].title}',
      );
      if (tracks.length > 1 && safeIndex + 1 < tracks.length) {
        await _player.seekToNext();
      }
    }
  }

  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _currentTracks.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    final item = _currentTracks.removeAt(oldIndex);
    _currentTracks.insert(newIndex, item);
    try {
      await _playlistSource.move(oldIndex, newIndex);
    } catch (_) {}
    queue.add(_currentTracks.map(_trackToMediaItem).toList());
  }

  Future<void> removeQueueItemAtIndex(int index) async {
    if (index < 0 || index >= _currentTracks.length) return;
    _currentTracks.removeAt(index);
    try {
      await _playlistSource.removeAt(index);
    } catch (_) {}
    queue.add(_currentTracks.map(_trackToMediaItem).toList());
  }

  Future<void> appendTrackToQueue(Track track) async {
    _currentTracks.add(track);
    final media = _trackToMediaItem(track);
    try {
      await _playlistSource.add(AudioSource.uri(Uri.file(track.path), tag: media));
    } catch (_) {}
    queue.add(_currentTracks.map(_trackToMediaItem).toList());
  }

  Future<void> insertTrackNext(Track track) async {
    final idx = _player.currentIndex;
    final insertAt = (idx == null ? 0 : idx + 1).clamp(0, _currentTracks.length);
    _currentTracks.insert(insertAt, track);
    final media = _trackToMediaItem(track);
    try {
      await _playlistSource.insert(
        insertAt,
        AudioSource.uri(Uri.file(track.path), tag: media),
      );
    } catch (_) {}
    queue.add(_currentTracks.map(_trackToMediaItem).toList());
  }

  @override
  Future<void> play() async {
    _pausedByDisconnect = false;
    try {
      // If the native player has no loaded source yet, ask AppState to reload the queue.
      if (_currentTracks.isEmpty ||
          _playlistSource.length == 0 ||
          _player.processingState == ProcessingState.idle) {
        if (onNeedLoadQueue != null) {
          await onNeedLoadQueue!();
          return;
        }
      }

      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }

      final safeTarget = _targetVolume <= 0.01 ? 1.0 : _targetVolume;
      if (_fadeInMs > 0 && !_isCrossfading && !_isFading) {
        _isFading = true;
        const steps = 8;
        final stepMs = (_fadeInMs / steps).round().clamp(10, 150);
        try {
          await _player.setVolume(0.0);
          await _player.play();
          for (int i = 1; i <= steps; i++) {
            if (!_player.playing) break;
            await _player.setVolume(safeTarget * (i / steps));
            await Future<void>.delayed(Duration(milliseconds: stepMs));
          }
        } finally {
          await _player.setVolume(safeTarget);
          _isFading = false;
        }
      } else {
        await _player.setVolume(safeTarget);
        await _player.play();
      }
    } catch (e) {
      _isFading = false;
      onPlaybackError?.call('Playback error: could not start audio.');
    }
  }

  @override
  Future<void> pause() async {
    onPeriodicPositionSave?.call(_player.position.inMilliseconds);
    if (_fadeOutMs > 0 && _player.playing && !_isCrossfading && !_isFading) {
      _isFading = true;
      final startVol = _player.volume;
      const steps = 8;
      final stepMs = (_fadeOutMs / steps).round().clamp(10, 150);
      try {
        for (int i = steps - 1; i >= 0; i--) {
          await _player.setVolume(startVol * (i / steps));
          await Future<void>.delayed(Duration(milliseconds: stepMs));
        }
        await _player.pause();
      } finally {
        await _player.setVolume(_targetVolume);
        _isFading = false;
      }
    } else {
      await _player.pause();
    }
  }

  @override
  Future<void> rewind() => rewindBackward10();

  @override
  Future<void> fastForward() => skipForward10();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    if (name == 'custom_stop') {
      await stop();
    }
    return super.customAction(name, extras);
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() => _player.seekToNext();

  /// Restarts current track or skips to previous based on user threshold (0 = always previous).
  @override
  Future<void> skipToPrevious() async {
    if (_prevRestartThresholdSec > 0 &&
        _player.position > Duration(seconds: _prevRestartThresholdSec)) {
      await _player.seek(Duration.zero);
    } else if (_player.hasPrevious) {
      await _player.seekToPrevious();
    } else {
      await _player.seek(Duration.zero);
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _currentTracks.length) return;
    await _player.seek(Duration.zero, index: index);
    if (!_player.playing) {
      await _player.play();
    }
  }

  Future<void> skipForward10() async {
    final dur = _player.duration ?? Duration.zero;
    final target = _player.position + Duration(seconds: _seekStepSec);
    await _player.seek(target > dur ? dur : target);
  }

  Future<void> rewindBackward10() async {
    final target = _player.position - Duration(seconds: _seekStepSec);
    await _player.seek(target < Duration.zero ? Duration.zero : target);
  }

  Future<void> setPlaybackSpeed(double speed) =>
      _player.setSpeed(speed.clamp(0.5, 2.0));

  Future<void> setPlaybackPitch(double pitch) =>
      _player.setPitch(pitch.clamp(0.5, 2.0));

  Future<void> resetSpeedAndPitch() async {
    await _player.setSpeed(1.0);
    await _player.setPitch(1.0);
  }

  Future<void> setShuffleEnabled(bool enabled) async {
    await _player.setShuffleModeEnabled(enabled);
    if (enabled) {
      await _player.shuffle();
    }
  }

  Future<void> setRepeatLoopMode(LoopMode mode) => _player.setLoopMode(mode);

  void setCrossfadeSeconds(double seconds) {
    _crossfadeSeconds = seconds.clamp(0.0, 12.0);
  }

  // A–B Loop controls
  void setLoopA(Duration? a) {
    _loopA = a;
    if (_loopB != null && a != null && _loopB! <= a) {
      _loopB = null;
    }
  }

  void setLoopB(Duration? b) {
    if (_loopA != null && b != null && b > _loopA!) {
      _loopB = b;
    } else {
      _loopB = null;
    }
  }

  void clearAbLoop() {
    _loopA = null;
    _loopB = null;
  }

  // Sleep Timer
  void setSleepTimer(SleepTimerOption option) {
    _sleepTimer?.cancel();
    _sleepOption = option;
    _sleepDeadline = null;
    if (option.duration != null) {
      _sleepDeadline = DateTime.now().add(option.duration!);
      _sleepTimer = Timer(option.duration!, () {
        pause();
        _sleepOption = SleepTimerOption.off;
        _sleepDeadline = null;
      });
    }
  }

  // Equalizer, Preamp, Volume, Bypass
  Future<void> applyEqProfile({
    required EqProfileState profile,
    required bool eqEnabled,
    required bool directBypass,
  }) async {
    _targetVolume = profile.volume.clamp(0.0, 1.0);
    if (!_isFading && !_isCrossfading) {
      await _player.setVolume(_targetVolume);
    }

    final activeFx = eqEnabled && !directBypass;
    try {
      await _equalizer.setEnabled(activeFx);
      await _loudnessEnhancer.setEnabled(activeFx && profile.preampDb.abs() > 0.1);
      if (activeFx) {
        await _loudnessEnhancer.setTargetGain(profile.preampDb);
      }
      if (!activeFx) return;

      final params = await _equalizer.parameters;
      final minDb = params.minDecibels;
      final maxDb = params.maxDecibels;
      for (final band in params.bands) {
        final targetGain = _interpolateGainForFreq(
          band.centerFrequency,
          profile.bands,
          profile.bassBoost,
          profile.virtualizer,
        );
        await band.setGain(targetGain.clamp(minDb, maxDb));
      }
      _eqSupported = true;
      _eqFallbackReason = null;
    } catch (_) {
      _eqSupported = false;
      _eqFallbackReason =
          'Native Android Equalizer FX is restricted on this device/output route.';
    }
  }

  double _interpolateGainForFreq(
    double freqHz,
    List<double> gains10,
    double bassBoost,
    double virtualizer,
  ) {
    // Nearest/linear interpolation across 10-band graphic EQ curve
    int upper = kEqBandFreqHz.indexWhere((f) => f >= freqHz);
    double gain;
    if (upper <= 0) {
      gain = gains10.first;
    } else if (upper >= kEqBandFreqHz.length) {
      gain = gains10.last;
    } else {
      final f0 = kEqBandFreqHz[upper - 1];
      final f1 = kEqBandFreqHz[upper];
      final t = (freqHz - f0) / (f1 - f0);
      gain = gains10[upper - 1] * (1 - t) + gains10[upper] * t;
    }

    // Subtle bass boost shaping below 160 Hz
    if (freqHz <= 160 && bassBoost > 0) {
      gain += (bassBoost / 100.0) * 5.0 * (1.0 - (freqHz / 200.0)).clamp(0.0, 1.0);
    }
    // Subtle air/spatial lift above 4 kHz for virtualizer feel
    if (freqHz >= 4000 && virtualizer > 0) {
      gain += (virtualizer / 100.0) * 3.0;
    }
    return gain;
  }

  Future<void> _triggerCrossfadeAdvance() async {
    _isCrossfading = true;
    final originalVolume = _player.volume;
    const steps = 12;
    final stepMs = ((_crossfadeSeconds * 1000) / steps).round().clamp(50, 500);
    try {
      for (int i = steps; i >= 1; i--) {
        await _player.setVolume(originalVolume * (i / steps));
        await Future<void>.delayed(Duration(milliseconds: stepMs));
      }
      await _player.seekToNext();
      for (int i = 1; i <= steps; i++) {
        await _player.setVolume(originalVolume * (i / steps));
        await Future<void>.delayed(Duration(milliseconds: stepMs));
      }
    } finally {
      await _player.setVolume(originalVolume);
      _isCrossfading = false;
    }
  }

  MediaItem _trackToMediaItem(Track track) {
    return MediaItem(
      id: track.path,
      title: track.title,
      artist: track.artist,
      album: track.album,
      duration: track.duration,
      artUri: track.embeddedOrSidecarArtPath != null
          ? Uri.file(track.embeddedOrSidecarArtPath!)
          : null,
      extras: {
        'songId': track.id,
        'format': track.formatDetails,
        'quality': track.qualityBadgeLabel,
      },
    );
  }

  void _broadcastState(PlaybackEvent event) {
    final playing = _player.playing;
    final controls = <MediaControl>[
      if (_notifShowSeekButtons) MediaControl.rewind,
      MediaControl.skipToPrevious,
      if (playing) MediaControl.pause else MediaControl.play,
      MediaControl.skipToNext,
      if (_notifShowSeekButtons) MediaControl.fastForward,
      if (_notifShowStopButton)
        MediaControl.custom(
          androidIcon: 'drawable/ic_stat_close',
          label: 'Close',
          name: 'custom_stop',
        ),
    ];
    final compactIndices = _notifShowSeekButtons
        ? const [1, 2, 3]
        : const [0, 1, 2];

    playbackState.add(
      playbackState.value.copyWith(
        controls: controls,
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.rewind,
          MediaAction.fastForward,
          MediaAction.playPause,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
          MediaAction.stop,
        },
        androidCompactActionIndices: compactIndices,
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[_player.processingState]!,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: event.currentIndex,
      ),
    );
  }
}
