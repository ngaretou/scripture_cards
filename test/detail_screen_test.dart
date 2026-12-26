import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:scripture_cards/models/content_cards.dart';
import 'package:scripture_cards/models/scripture_sets.dart';
import 'package:scripture_cards/services/audio_manager.dart';
import 'package:scripture_cards/services/theme_manager.dart';
import 'package:scripture_cards/widgets/audio_play_button.dart';
import 'package:scripture_cards/widgets/detail_screen.dart';

class _StubAudioPlayer implements AudioPlayer {
  final _playerStateController = StreamController<PlayerState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();

  @override
  Stream<PlayerState> get playerStateStream => _playerStateController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<Duration?> get durationStream => _durationController.stream;

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {
    await _playerStateController.close();
    await _positionController.close();
    await _durationController.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAudioManager extends AudioManager {
  int stopCount = 0;

  _FakeAudioManager() : super(player: _StubAudioPlayer());

  @override
  Future<void> stop() async {
    stopCount++;
  }
}

CardInfo _makeCard(String id, String title1, {String? audio}) {
  return CardInfo(
    id: id,
    title1: title1,
    title2: 'Subtitle $id',
    audio: audio,
    cardContent: [
      Content(
        id: id,
        formattingId: '1',
        title: title1,
        text: 'Sample scripture text for $title1',
      ),
    ],
  );
}

Widget _wrapDetailScreen({
  required ScriptureSet setProvider,
  required AudioManager audioManager,
  required CardInfo cardInfo,
  String? audioUrl,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ScriptureSet>.value(value: setProvider),
      ChangeNotifierProvider<AudioManager>.value(value: audioManager),
      ChangeNotifierProvider(create: (_) => ThemeManager()),
    ],
    child: MaterialApp(
      home: DetailScreen(
        key: ValueKey(cardInfo.id),
        cardInfo: cardInfo,
        title1Style: const TextStyle(),
        title2Style: const TextStyle(),
        audioUrl: audioUrl,
        mediaId: setProvider.currentSet!.mediaIdFor(cardInfo),
        album: setProvider.currentSet!.title1,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'DetailScreen omits AudioPlayButton when no audioUrl and shows it in floating toolbar when audioUrl is set',
    (tester) async {
      final cardNoAudio = _makeCard('c1', 'Card One', audio: null);
      final cardWithAudio = _makeCard('c2', 'Card Two', audio: 'a.mp3');
      final set = ScriptureSet(
        id: 's1',
        assetFolder: 'set1',
        title1: 'Test Set',
        cards: [cardNoAudio, cardWithAudio],
      )..setCurrentSet(
          ScriptureSet(
            id: 's1',
            assetFolder: 'set1',
            title1: 'Test Set',
            cards: [cardNoAudio, cardWithAudio],
          ),
        );
      final audioManager = _FakeAudioManager();

      await tester.pumpWidget(
        _wrapDetailScreen(
          setProvider: set,
          audioManager: audioManager,
          cardInfo: cardNoAudio,
          audioUrl: null,
        ),
      );

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(AudioPlayButton), findsNothing);
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);

      await tester.pumpWidget(
        _wrapDetailScreen(
          setProvider: set,
          audioManager: audioManager,
          cardInfo: cardWithAudio,
          audioUrl: 'https://example.com/c/set1/a.mp3',
        ),
      );

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(AudioPlayButton), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    },
  );

  testWidgets(
    'DetailScreen navigates prev/next via toolbar and PageView swipe and stops audio',
    (tester) async {
      final c1 = _makeCard('c1', 'Card One', audio: 'a1.mp3');
      final c2 = _makeCard('c2', 'Card Two', audio: null);
      final c3 = _makeCard('c3', 'Card Three', audio: 'a3.mp3');
      final activeSet = ScriptureSet(
        id: 's1',
        assetFolder: 'set1',
        title1: 'Test Set',
        cards: [c1, c2, c3],
      );
      final setProvider = ScriptureSet()..setCurrentSet(activeSet);
      final audioManager = _FakeAudioManager();

      await tester.pumpWidget(
        _wrapDetailScreen(
          setProvider: setProvider,
          audioManager: audioManager,
          cardInfo: c1,
          audioUrl: 'https://example.com/c/set1/a1.mp3',
        ),
      );

      // On first card: previous is disabled, next is enabled, audio button is shown.
      final prevBtn1 = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_left),
      );
      final nextBtn1 = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right),
      );
      expect(prevBtn1.onPressed, isNull);
      expect(nextBtn1.onPressed, isNotNull);
      expect(find.byType(AudioPlayButton), findsOneWidget);

      // Tap next -> moves to c2 (no audio), stops audio.
      await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_right));
      await tester.pumpAndSettle();

      expect(audioManager.stopCount, 1);
      expect(find.byType(AudioPlayButton), findsNothing);

      // Swipe left -> moves to c3 (has audio), stops audio again.
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(audioManager.stopCount, 2);
      expect(find.byType(AudioPlayButton), findsOneWidget);

      final prevBtn3 = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_left),
      );
      final nextBtn3 = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right),
      );
      expect(prevBtn3.onPressed, isNotNull);
      expect(nextBtn3.onPressed, isNull);
    },
  );
}
