import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scripture_cards/models/scripture_sets.dart';

void main() {
  test(
    'initialiseScriptureSets loads sets, cards, and matching content from CSVs',
    () async {
      final setsBytes = await File('web/c/sets.csv').readAsBytes();
      final cardsBytes = await File('web/c/waxi/cards.csv').readAsBytes();
      final contentBytes = await File('web/c/waxi/content.csv').readAsBytes();

      final baseUri = Uri.parse('https://example.com/');
      final mockClient = MockClient((request) async {
        final path = request.url.toString();
        if (path == 'https://example.com/c/sets.csv') {
          return http.Response.bytes(setsBytes, 200);
        } else if (path == 'https://example.com/c/waxi/cards.csv') {
          return http.Response.bytes(cardsBytes, 200);
        } else if (path == 'https://example.com/c/waxi/content.csv') {
          return http.Response.bytes(contentBytes, 200);
        }
        return http.Response('Not found: $path', 404);
      });

      final scriptureSets = ScriptureSet();
      await scriptureSets.initialiseScriptureSets(
        client: mockClient,
        baseUri: baseUri,
      );

      expect(scriptureSets.isLoading, isFalse);
      expect(scriptureSets.error, isNull);
      expect(scriptureSets.sets, hasLength(1));

      final waxiSet = scriptureSets.sets.first;
      expect(waxiSet.id, '1');
      expect(waxiSet.assetFolder, 'waxi');
      expect(waxiSet.title1, contains('Waxi yonent yi'));
      expect(waxiSet.title2, isNotEmpty);
      expect(waxiSet.direction1, TextDirection.ltr);
      expect(waxiSet.direction2, TextDirection.rtl);
      expect(waxiSet.img, isNull);

      expect(waxiSet.cards, hasLength(18));

      final card1 = waxiSet.cards.first;
      expect(card1.id, '1');
      expect(card1.title1, startsWith('Almasi bi mooy yonent bi'));
      
      expect(card1.img, isNull);
      expect(card1.audio, '1.mp3');
      expect(card1.cardContent, hasLength(4));
      expect(card1.cardContent.every((c) => c.id == '1'), isTrue);
      
      expect(card1.cardContent[0].subtitle1, isNull);
      expect(card1.cardContent[0].subtitle2, '1 406 at yu jiitu Almasi bi');
      expect(
        card1.cardContent[0].subtitle3,
        'Musaa ci Baamtug Yoon wi 18:15 :',
      );

      final card3 = waxiSet.cards[2];
      expect(card3.id, '3');
      expect(card3.cardContent, hasLength(4));
      expect(card3.cardContent.first.text, contains('\n'));

      final card4 = waxiSet.cards[3];
      expect(card4.id, '4');
      expect(card4.cardContent, isEmpty);

      // Verify UTF-8 round-trip integrity
      expect(utf8.decode(setsBytes), contains(waxiSet.title2!));
    },
  );

  test('initialiseScriptureSets parses title1Font and title2Font and handles missing or invalid fonts', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFontsLite.config.allowRuntimeFetching = false;
    const setsCsv =
        'id,assetFolder,title1,title2,title1Font,title2Font,title1Direction,title2Direction,img\n'
        '1,waxi,Title One,Title Two, Lato ,Noto Naskh Arabic,LTR,RTL,\n'
        '2,empty,No Font,Whitespace Font,,   ,LTR,RTL,\n';
    const cardsCsv =
        'id,title,title2,title1Direction,title2Direction,img,audio\n';
    const contentCsv = 'id,text,textDirection,subtitle1,subtitle2,subtitle3\n';

    final baseUri = Uri.parse('https://example.com/');
    final mockClient = MockClient((request) async {
      final path = request.url.toString();
      if (path == 'https://example.com/c/sets.csv') {
        return http.Response.bytes(utf8.encode(setsCsv), 200);
      } else if (path.endsWith('/cards.csv')) {
        return http.Response.bytes(utf8.encode(cardsCsv), 200);
      } else if (path.endsWith('/content.csv')) {
        return http.Response.bytes(utf8.encode(contentCsv), 200);
      }
      return http.Response('Not found: $path', 404);
    });

    final scriptureSets = ScriptureSet();
    await scriptureSets.initialiseScriptureSets(
      client: mockClient,
      baseUri: baseUri,
    );

    expect(scriptureSets.isLoading, isFalse);
    expect(scriptureSets.error, isNull);
    expect(scriptureSets.sets, hasLength(2));

    final set1 = scriptureSets.sets[0];
    expect(set1.font1, 'Lato');
    expect(set1.font2, 'Noto Naskh Arabic');
    expect(set1.title1TextStyle(), isNotNull);
    expect(set1.title2TextStyle(), isNotNull);

    final set2 = scriptureSets.sets[1];
    expect(set2.font1, isNull);
    expect(set2.font2, isNull);
    expect(set2.title1TextStyle(), isNull);
    expect(ScriptureSet.fontStyle('NonExistentFontXYZ'), isNull);
  });

  test('parseRequestedSetKey extracts set key from query and fragment URLs', () {
    expect(
      ScriptureSet.parseRequestedSetKey(Uri.parse('https://example.com/?=waxi')),
      'waxi',
    );
    expect(
      ScriptureSet.parseRequestedSetKey(
        Uri.parse('https://example.com/kart/?=waxi'),
      ),
      'waxi',
    );
    expect(
      ScriptureSet.parseRequestedSetKey(
        Uri.parse('https://example.com/?set=waxi'),
      ),
      'waxi',
    );
    expect(
      ScriptureSet.parseRequestedSetKey(Uri.parse('https://example.com/?waxi')),
      'waxi',
    );
    expect(
      ScriptureSet.parseRequestedSetKey(
        Uri.parse('https://example.com/#/?=waxi'),
      ),
      'waxi',
    );
    expect(
      ScriptureSet.parseRequestedSetKey(Uri.parse('https://example.com/')),
      isNull,
    );
    expect(
      ScriptureSet.parseRequestedSetKey(Uri.parse('https://example.com/?=')),
      isNull,
    );
  });

  test('findSetByKey matches assetFolder or id case-insensitively', () {
    final container = ScriptureSet();
    container.sets = [
      ScriptureSet(id: '1', assetFolder: 'waxi', title1: 'Waxi'),
      ScriptureSet(id: '2', assetFolder: 'other', title1: 'Other'),
    ];

    expect(container.findSetByKey('waxi')?.id, '1');
    expect(container.findSetByKey('WAXI')?.id, '1');
    expect(container.findSetByKey('2')?.assetFolder, 'other');
    expect(container.findSetByKey('missing'), isNull);
    expect(container.findSetByKey(null), isNull);
  });

  test('initialiseScriptureSets strips query from baseUri for imageUrlFor', () async {
    const setsCsv =
        'id,assetFolder,title1,title2,font1,font2,direction1,direction2,img\n'
        '1,waxi,Waxi,,, ,LTR,RTL,\n';
    const cardsCsv =
        'id,title1,title2,direction1,direction2,img,audio\n'
        '1,Card 1,,LTR,,01.jpg,01.mp3\n';
    const contentCsv = 'id,text,direction,subtitle1,subtitle2,subtitle3\n';

    final mockClient = MockClient((request) async {
      final path = request.url.toString();
      if (path == 'https://example.com/kart/c/sets.csv') {
        return http.Response.bytes(utf8.encode(setsCsv), 200);
      } else if (path == 'https://example.com/kart/c/waxi/cards.csv') {
        return http.Response.bytes(utf8.encode(cardsCsv), 200);
      } else if (path == 'https://example.com/kart/c/waxi/content.csv') {
        return http.Response.bytes(utf8.encode(contentCsv), 200);
      }
      return http.Response('Not found: $path', 404);
    });

    final scriptureSets = ScriptureSet();
    await scriptureSets.initialiseScriptureSets(
      client: mockClient,
      baseUri: Uri.parse('https://example.com/kart/?=waxi'),
    );

    final set = scriptureSets.sets.first;
    expect(
      set.imageUrlFor(scriptureSets.base, set.cards.first),
      'https://example.com/kart/c/waxi/01.jpg',
    );
    expect(
      set.audioUrlFor(scriptureSets.base, set.cards.first),
      'https://example.com/kart/c/waxi/01.mp3',
    );
  });
}
