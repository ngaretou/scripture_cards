import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';
import 'package:scripture_cards/models/content_cards.dart';
import 'package:scripture_cards/services/audio_manager.dart';
import 'package:scripture_cards/services/theme_manager.dart';
import 'package:scripture_cards/widgets/audio_play_button.dart';
import 'package:scripture_cards/widgets/content_card.dart';
import 'package:scripture_cards/widgets/detail_screen.dart';

class FakeAudioPlayer implements AudioPlayer {
  final _playerStateController = StreamController<PlayerState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();

  AudioSource? lastAudioSource;
  int playCount = 0;
  int pauseCount = 0;
  int stopCount = 0;
  int seekCount = 0;
  Duration? lastSeekPosition;

  ProcessingState _processingState = ProcessingState.idle;
  bool _playing = false;

  void emitPlayerState(bool playing, ProcessingState processingState) {
    _playing = playing;
    _processingState = processingState;
    _playerStateController.add(PlayerState(playing, processingState));
  }

  void emitPosition(Duration position) {
    _positionController.add(position);
  }

  void emitDuration(Duration? duration) {
    _durationController.add(duration);
  }

  @override
  Stream<PlayerState> get playerStateStream => _playerStateController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<Duration?> get durationStream => _durationController.stream;

  @override
  ProcessingState get processingState => _processingState;

  @override
  bool get playing => _playing;

  @override
  Future<Duration?> setAudioSource(
    AudioSource audioSource, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
  }) async {
    lastAudioSource = audioSource;
    emitPlayerState(_playing, ProcessingState.ready);
    return const Duration(seconds: 10);
  }

  @override
  Future<void> play() async {
    playCount++;
    emitPlayerState(true, ProcessingState.ready);
  }

  @override
  Future<void> pause() async {
    pauseCount++;
    emitPlayerState(false, _processingState);
  }

  @override
  Future<void> stop() async {
    stopCount++;
    emitPlayerState(false, ProcessingState.idle);
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    seekCount++;
    lastSeekPosition = position;
    if (position != null) {
      emitPosition(position);
    }
  }

  @override
  Future<void> dispose() async {
    await _playerStateController.close();
    await _positionController.close();
    await _durationController.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('AudioManager', () {
    late FakeAudioPlayer fakePlayer;
    late AudioManager manager;

    setUp(() {
      fakePlayer = FakeAudioPlayer();
      manager = AudioManager(player: fakePlayer);
    });

    tearDown(() async {
      manager.dispose();
      await fakePlayer.dispose();
    });

    test('plays new audio with MediaItem metadata', () async {
      await manager.togglePlay(
        mediaId: 'set1:card1',
        audioUrl: 'https://example.com/c/folder/audio1.mp3',
        title: 'Card One',
        album: 'Set One',
        artist: 'Subtitle One',
        artUrl: 'https://example.com/c/folder/img1.jpg',
      );

      expect(manager.currentMediaId, 'set1:card1');
      expect(manager.isPlayingMedia('set1:card1'), isTrue);
      expect(fakePlayer.playCount, 1);

      final source = fakePlayer.lastAudioSource as UriAudioSource;
      expect(
        source.uri.toString(),
        'https://example.com/c/folder/audio1.mp3',
      );
      final tag = source.tag as MediaItem;
      expect(tag.id, 'set1:card1');
      expect(tag.title, 'Card One');
      expect(tag.album, 'Set One');
      expect(tag.artist, 'Subtitle One');
      expect(tag.artUri.toString(), 'https://example.com/c/folder/img1.jpg');
    });

    test('toggles pause and play on the same card', () async {
      await manager.togglePlay(
        mediaId: 'set1:card1',
        audioUrl: 'https://example.com/c/folder/audio1.mp3',
        title: 'Card One',
      );
      expect(manager.isPlayingMedia('set1:card1'), isTrue);

      await manager.togglePlay(
        mediaId: 'set1:card1',
        audioUrl: 'https://example.com/c/folder/audio1.mp3',
        title: 'Card One',
      );
      expect(fakePlayer.pauseCount, 1);
      expect(manager.isPlayingMedia('set1:card1'), isFalse);

      await manager.togglePlay(
        mediaId: 'set1:card1',
        audioUrl: 'https://example.com/c/folder/audio1.mp3',
        title: 'Card One',
      );
      expect(fakePlayer.playCount, 2);
      expect(manager.isPlayingMedia('set1:card1'), isTrue);
    });

    test('stops previous audio when playing another card', () async {
      await manager.togglePlay(
        mediaId: 'set1:card1',
        audioUrl: 'https://example.com/c/folder/audio1.mp3',
        title: 'Card One',
      );
      await manager.togglePlay(
        mediaId: 'set1:card2',
        audioUrl: 'https://example.com/c/folder/audio2.mp3',
        title: 'Card Two',
      );

      expect(manager.currentMediaId, 'set1:card2');
      expect(manager.isPlayingMedia('set1:card1'), isFalse);
      expect(manager.isPlayingMedia('set1:card2'), isTrue);
      expect(fakePlayer.stopCount, 2);
    });

    test('stopIfDifferent keeps playing same card and stops different card', () async {
      await manager.togglePlay(
        mediaId: 'set1:card1',
        audioUrl: 'https://example.com/c/folder/audio1.mp3',
        title: 'Card One',
      );

      await manager.stopIfDifferent('set1:card1');
      expect(manager.currentMediaId, 'set1:card1');
      expect(manager.isPlayingMedia('set1:card1'), isTrue);

      await manager.stopIfDifferent('set1:card2');
      expect(manager.currentMediaId, isNull);
      expect(manager.isPlaying, isFalse);
    });

    test('tracks progress and resets on completion', () async {
      await manager.togglePlay(
        mediaId: 'set1:card1',
        audioUrl: 'https://example.com/c/folder/audio1.mp3',
        title: 'Card One',
      );

      fakePlayer.emitDuration(const Duration(seconds: 10));
      fakePlayer.emitPosition(const Duration(seconds: 4));
      await Future<void>.delayed(Duration.zero);

      expect(manager.progressFor('set1:card1'), closeTo(0.4, 0.001));
      expect(manager.progressFor('set1:card2'), 0.0);

      fakePlayer.emitPlayerState(true, ProcessingState.completed);
      await Future<void>.delayed(Duration.zero);

      expect(manager.isPlayingMedia('set1:card1'), isFalse);
      expect(manager.progressFor('set1:card1'), 0.0);
    });
  });

  group('AudioPlayButton & screens', () {
    late FakeAudioPlayer fakePlayer;
    late AudioManager manager;

    setUp(() {
      fakePlayer = FakeAudioPlayer();
      manager = AudioManager(player: fakePlayer);
    });

    tearDown(() async {
      manager.dispose();
      await fakePlayer.dispose();
    });

    CardInfo makeCard({String? audio}) => CardInfo(
          id: 'c1',
          title1: 'Title 1',
          title2: 'Title 2',
          title1Direction: TextDirection.ltr,
          title2Direction: TextDirection.ltr,
          audio: audio,
          cardContent: [
            Content(id: 'c1', title: 'Title 1', text: 'Body text'),
          ],
        );

    testWidgets('ContentCard hides play button when audioUrl is null', (
      tester,
    ) async {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: manager,
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 400,
                width: 300,
                child: ContentCard(
                  cardInfo: makeCard(audio: null),
                  title1Style: const TextStyle(),
                  title2Style: const TextStyle(),
                  imageUrl: null,
                  audioUrl: null,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(AudioPlayButton), findsNothing);
      expect(find.byIcon(Icons.play_arrow), findsNothing);
    });

    testWidgets('ContentCard shows play button and progress when active', (
      tester,
    ) async {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: manager,
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 400,
                width: 300,
                child: ContentCard(
                  cardInfo: makeCard(audio: 'a.mp3'),
                  title1Style: const TextStyle(),
                  title2Style: const TextStyle(),
                  imageUrl: null,
                  audioUrl: 'https://example.com/c/set/a.mp3',
                  mediaId: 'set:c1',
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(AudioPlayButton), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);

      await tester.tap(find.byIcon(Icons.play_arrow));
      await tester.pump();

      expect(find.byIcon(Icons.pause), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('DetailScreen hides FAB when no audioUrl and shows FAB when audioUrl is set', (
      tester,
    ) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: manager),
            ChangeNotifierProvider(create: (_) => ThemeManager()),
          ],
          child: MaterialApp(
            home: DetailScreen(
              cardInfo: makeCard(audio: null),
              title1Style: const TextStyle(),
              title2Style: const TextStyle(),
              audioUrl: null,
            ),
          ),
        ),
      );

      expect(find.byType(FloatingActionButton), findsNothing);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: manager),
            ChangeNotifierProvider(create: (_) => ThemeManager()),
          ],
          child: MaterialApp(
            home: DetailScreen(
              cardInfo: makeCard(audio: 'a.mp3'),
              title1Style: const TextStyle(),
              title2Style: const TextStyle(),
              audioUrl: 'https://example.com/c/set/a.mp3',
              mediaId: 'set:c1',
            ),
          ),
        ),
      );

      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    });
  });
}
