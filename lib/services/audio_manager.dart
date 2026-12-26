import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:scripture_cards/main.dart';

/// Manages single-track audio playback across navigation using [just_audio]
/// and [just_audio_background] metadata.
class AudioManager extends ChangeNotifier {
  final AudioPlayer _player;
  final bool _ownsPlayer;

  String? _currentMediaId;
  String? _currentAudioUrl;
  Duration _position = Duration.zero;
  Duration? _duration;
  bool _isPlaying = false;
  bool _isLoading = false;
  String? _error;
  bool _audioSessionConfigured = false;
  int _loadGeneration = 0;
  bool _handledCompletion = false;

  late final StreamSubscription<PlayerState> _playerStateSub;
  late final StreamSubscription<Duration> _positionSub;
  late final StreamSubscription<Duration?> _durationSub;

  AudioManager({AudioPlayer? player})
    : _player = player ?? AudioPlayer(),
      _ownsPlayer = player == null {
    _playerStateSub = _player.playerStateStream.listen(_onPlayerStateChanged);
    _positionSub = _player.positionStream.listen(_onPositionChanged);
    _durationSub = _player.durationStream.listen(_onDurationChanged);
  }

  String? get currentMediaId => _currentMediaId;
  String? get currentAudioUrl => _currentAudioUrl;
  Duration get position => _position;
  Duration? get duration => _duration;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  String? get error => _error;

  double get playerSpeed => _player.speed;

  Future<void> init() async {
    final speed = userPrefsBox.get('speed')?.toDouble() ?? 1.0;
    _player.setSpeed(speed);
  }

  Future<void> increaseSpeed() async {
    await _player.setSpeed((_player.speed + 0.1).clamp(0.6, 2.0));
    userPrefsBox.put('speed', _player.speed);
  }

  Future<void> decreaseSpeed() async {
    await _player.setSpeed((_player.speed - 0.1).clamp(0.6, 2.0));
    userPrefsBox.put('speed', _player.speed);
  }

  Future<void> resetSpeed() async {
    await _player.setSpeed(1.0);
    userPrefsBox.put('speed', _player.speed);
  }

  bool isCurrent(String mediaId) => _currentMediaId == mediaId;

  bool isPlayingMedia(String mediaId) => isCurrent(mediaId) && _isPlaying;

  bool isLoadingMedia(String mediaId) => isCurrent(mediaId) && _isLoading;

  /// Returns playback progress in [0.0, 1.0] for [mediaId], or `0.0` if not active.
  double progressFor(String mediaId) {
    if (!isCurrent(mediaId)) return 0.0;
    final totalMs = _duration?.inMilliseconds ?? 0;
    if (totalMs <= 0) return 0.0;
    return (_position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  Future<void> _ensureAudioSession() async {
    if (_audioSessionConfigured) return;
    _audioSessionConfigured = true;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
    } catch (_) {
      // Ignore audio session configuration errors on unsupported platforms/tests.
    }
  }

  void _onPlayerStateChanged(PlayerState state) {
    final processing = state.processingState;
    if (processing == ProcessingState.completed) {
      if (_handledCompletion) return;
      _handledCompletion = true;
      _isPlaying = false;
      _isLoading = false;
      _position = Duration.zero;
      notifyListeners();
      unawaited(_resetAfterCompletion());
      return;
    }
    _handledCompletion = false;

    final nextLoading =
        processing == ProcessingState.loading ||
        processing == ProcessingState.buffering;
    final nextPlaying = state.playing && !nextLoading;

    if (_isLoading != nextLoading || _isPlaying != nextPlaying) {
      _isLoading = nextLoading;
      _isPlaying = nextPlaying;
      notifyListeners();
    }
  }

  Future<void> _resetAfterCompletion() async {
    try {
      await _player.pause();
      await _player.seek(Duration.zero);
    } catch (_) {
      // Ignore errors if player was disposed or stopped concurrently.
    }
  }

  void _onPositionChanged(Duration pos) {
    if (_position == pos) return;
    _position = pos;
    notifyListeners();
  }

  void _onDurationChanged(Duration? dur) {
    if (_duration == dur) return;
    _duration = dur;
    notifyListeners();
  }

  /// Toggles playback for the specified card/audio.
  ///
  /// If another audio is currently active, it is stopped and replaced.
  Future<void> togglePlay({
    required String mediaId,
    required String audioUrl,
    required String title,
    String? album,
    String? artist,
    String? artUrl,
  }) async {
    if (_currentMediaId == mediaId && _currentAudioUrl == audioUrl) {
      if (_isPlaying) {
        await _player.pause();
      } else {
        if (_player.processingState == ProcessingState.completed) {
          await _player.seek(Duration.zero);
        }
        await _player.play();
      }
      return;
    }

    await playNew(
      mediaId: mediaId,
      audioUrl: audioUrl,
      title: title,
      album: album,
      artist: artist,
      artUrl: artUrl,
    );
  }

  /// Stops any currently playing audio and starts playing the given source
  /// with a [MediaItem] tag for lock screen and notification controls.
  Future<void> playNew({
    required String mediaId,
    required String audioUrl,
    required String title,
    String? album,
    String? artist,
    String? artUrl,
  }) async {
    final generation = ++_loadGeneration;
    _error = null;
    _currentMediaId = mediaId;
    _currentAudioUrl = audioUrl;
    _position = Duration.zero;
    _duration = null;
    _isLoading = true;
    _isPlaying = false;
    notifyListeners();

    try {
      await _ensureAudioSession();
      await _player.stop();
      if (generation != _loadGeneration) return;

      final artUri = (artUrl != null && artUrl.isNotEmpty)
          ? Uri.tryParse(artUrl)
          : null;

      final source = AudioSource.uri(
        Uri.parse(audioUrl),
        tag: MediaItem(
          id: mediaId,
          album: album ?? '',
          title: title,
          artist: artist,
          artUri: artUri,
        ),
      );

      await _player.setAudioSource(source);
      if (generation != _loadGeneration) return;

      await _player.play();
    } catch (e) {
      if (generation != _loadGeneration) return;
      _error = e.toString();
      _isLoading = false;
      _isPlaying = false;
      notifyListeners();
    }
  }

  /// Stops playback if the active audio does not belong to [mediaId].
  ///
  /// Used when navigating to a different card's detail screen so the current
  /// card's audio keeps playing if the user opened its own detail screen, but
  /// stops if the user opened a different card.
  Future<void> stopIfDifferent(String? mediaId) async {
    if (_currentMediaId == null) return;
    if (mediaId != null && _currentMediaId == mediaId) return;
    await stop();
  }

  /// Stops playback and clears the current track state.
  Future<void> stop() async {
    _loadGeneration++;
    _currentMediaId = null;
    _currentAudioUrl = null;
    _position = Duration.zero;
    _duration = null;
    _isPlaying = false;
    _isLoading = false;
    _error = null;
    notifyListeners();
    try {
      await _player.stop();
    } catch (_) {
      // Ignore errors during stop.
    }
  }

  /// Only pause if the sheet's audio is the one currently playing
  Future<void> pauseIfCurrent(String mediaId) async {
    if (!isCurrent(mediaId) || !_isPlaying) return;
    await _player.pause();
  }

  @override
  void dispose() {
    _playerStateSub.cancel();
    _positionSub.cancel();
    _durationSub.cancel();
    if (_ownsPlayer) {
      _player.dispose();
    }
    super.dispose();
  }
}
