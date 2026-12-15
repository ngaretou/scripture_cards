import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:scripture_cards/models/content_cards.dart';

void main() {
  group('Content JSON serialization', () {
    test('fromJson sets title to null when missing, null, or empty', () {
      expect(
        Content.fromJson({'id': '1', 'text': 'Body'}).title,
        isNull,
      );
      expect(
        Content.fromJson({'id': '1', 'title': null, 'text': 'Body'}).title,
        isNull,
      );
      expect(
        Content.fromJson({'id': '1', 'title': '', 'text': 'Body'}).title,
        isNull,
      );
    });

    test('fromJson preserves non-empty title and round-trips through toJson', () {
      final content = Content.fromJson({
        'id': '1',
        'title': 'Section Heading',
        'subtitle1': '',
        'text': 'Body text',
        'textDirection': 'RTL',
      });

      expect(content.title, 'Section Heading');
      expect(content.subtitle1, isNull);
      expect(content.textDirection, TextDirection.rtl);

      final json = content.toJson();
      expect(json['title'], 'Section Heading');
      expect(json['subtitle1'], isNull);
      expect(json['textDirection'], 'RTL');

      final roundTripped = Content.fromJson(json);
      expect(roundTripped.title, 'Section Heading');
      expect(roundTripped.subtitle1, isNull);
      expect(roundTripped.textDirection, TextDirection.rtl);
    });

    test('toJson preserves null title and round-trips as null', () {
      final content = Content(id: '2', text: 'Only text');

      final json = content.toJson();
      expect(json.containsKey('title'), isTrue);
      expect(json['title'], isNull);

      final roundTripped = Content.fromJson(json);
      expect(roundTripped.title, isNull);
      expect(roundTripped.text, 'Only text');
    });
  });
}
