import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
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
      expect(waxiSet.title1Direction, TextDirection.ltr);
      expect(waxiSet.title2Direction, TextDirection.rtl);
      expect(waxiSet.img, isNull);

      expect(waxiSet.cards, hasLength(18));

      final card1 = waxiSet.cards.first;
      expect(card1.id, '1');
      expect(card1.title1, startsWith('Almasi bi mooy yonent bi'));
      expect(card1.title1Direction, TextDirection.rtl);
      expect(card1.title2Direction, TextDirection.ltr);
      expect(card1.img, isNull);
      expect(card1.audio, '1.mp3');
      expect(card1.cardContent, hasLength(4));
      expect(card1.cardContent.every((c) => c.id == '1'), isTrue);
      expect(card1.cardContent[0].textDirection, TextDirection.ltr);
      expect(card1.cardContent[2].textDirection, TextDirection.rtl);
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
}
