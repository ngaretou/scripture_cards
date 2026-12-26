import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:scripture_cards/main.dart';
import 'package:scripture_cards/models/scripture_sets.dart';
import 'package:scripture_cards/services/app_settings.dart';
import 'package:scripture_cards/services/audio_manager.dart';
import 'package:scripture_cards/services/theme_manager.dart';
import 'package:scripture_cards/widgets/scripture_set_screen.dart';

MockClient _createMockClient({required bool multipleSets}) {
  final setsCsv = multipleSets
      ? 'id,assetFolder,title1,title2,font1,font2,direction1,direction2,img\n'
          '1,waxi,Waxi Set,, , ,LTR,RTL,\n'
          '2,second,Second Set,, , ,LTR,RTL,\n'
      : 'id,assetFolder,title1,title2,font1,font2,direction1,direction2,img\n'
          '1,waxi,Waxi Set,, , ,LTR,RTL,\n';

  const waxiCardsCsv =
      'id,title1,title2,direction1,direction2,img,audio\n'
      '1,Waxi Card 1,,LTR,,,\n';
  const secondCardsCsv =
      'id,title1,title2,direction1,direction2,img,audio\n'
      '1,Second Card 1,,LTR,,,\n';
  const contentCsv = 'id,text,direction,subtitle1,subtitle2,subtitle3\n';

  return MockClient((request) async {
    final path = request.url.toString();
    if (path == 'https://example.com/c/sets.csv') {
      return http.Response.bytes(utf8.encode(setsCsv), 200);
    } else if (path == 'https://example.com/c/waxi/cards.csv') {
      return http.Response.bytes(utf8.encode(waxiCardsCsv), 200);
    } else if (path == 'https://example.com/c/second/cards.csv') {
      return http.Response.bytes(utf8.encode(secondCardsCsv), 200);
    } else if (path.endsWith('/content.csv')) {
      return http.Response.bytes(utf8.encode(contentCsv), 200);
    }
    return http.Response('Not found: $path', 404);
  });
}

Widget _buildApp({
  required Uri initialUri,
  required http.Client client,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ScriptureSet()),
      ChangeNotifierProvider(create: (_) => AudioManager()),
      ChangeNotifierProvider(create: (_) => ThemeManager()),
      ChangeNotifierProvider(create: (_) => AppSettings()),
    ],
    child: MaterialApp(
      home: HomeScreen(
        initialUri: initialUri,
        baseUri: Uri.parse('https://example.com/'),
        httpClient: client,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'URL ?=waxi opens waxi set directly with Home button when multiple sets exist, and Home returns to all sets',
    (tester) async {
      await tester.pumpWidget(
        _buildApp(
          initialUri: Uri.parse('https://example.com/?=waxi'),
          client: _createMockClient(multipleSets: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ScriptureSetScreen), findsOneWidget);
      expect(find.text('Waxi Card 1'), findsOneWidget);
      expect(find.byIcon(Icons.home), findsOneWidget);

      await tester.tap(find.byIcon(Icons.home));
      await tester.pumpAndSettle();

      expect(find.byType(ScriptureSetScreen), findsNothing);
      expect(find.text('Waxi Set'), findsOneWidget);
      expect(find.text('Second Set'), findsOneWidget);
    },
  );

  testWidgets(
    'Without URL parameter and with multiple sets, shows all sets carousel and tapping a set shows Home button',
    (tester) async {
      await tester.pumpWidget(
        _buildApp(
          initialUri: Uri.parse('https://example.com/'),
          client: _createMockClient(multipleSets: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ScriptureSetScreen), findsNothing);
      expect(find.text('Waxi Set'), findsOneWidget);
      expect(find.text('Second Set'), findsOneWidget);

      await tester.tap(find.text('Second Set'));
      await tester.pumpAndSettle();

      expect(find.byType(ScriptureSetScreen), findsOneWidget);
      expect(find.text('Second Card 1'), findsOneWidget);
      expect(find.byIcon(Icons.home), findsOneWidget);

      await tester.tap(find.byIcon(Icons.home));
      await tester.pumpAndSettle();

      expect(find.byType(ScriptureSetScreen), findsNothing);
      expect(find.text('Waxi Set'), findsOneWidget);
    },
  );

  testWidgets(
    'With only a single set, opens ScriptureSetScreen without Home button',
    (tester) async {
      await tester.pumpWidget(
        _buildApp(
          initialUri: Uri.parse('https://example.com/'),
          client: _createMockClient(multipleSets: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ScriptureSetScreen), findsOneWidget);
      expect(find.text('Waxi Card 1'), findsOneWidget);
      expect(find.byIcon(Icons.home), findsNothing);
    },
  );
}
