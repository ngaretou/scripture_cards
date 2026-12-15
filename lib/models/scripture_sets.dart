import 'dart:convert';

import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../utils/csv_to_json.dart';
import 'content_cards.dart';

TextDirection? _parseNullableTextDirection(dynamic value) {
  if (value is TextDirection) return value;
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'rtl':
        return TextDirection.rtl;
      case 'ltr':
        return TextDirection.ltr;
    }
  }
  return null;
}

String? _nullIfEmpty(dynamic value) {
  if (value == null) return null;
  final str = value.toString();
  return str.isEmpty ? null : str;
}

String? _nullIfEmptyTrimmed(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  return str.isEmpty ? null : str;
}

class ScriptureSet extends ChangeNotifier {
  final String id;
  final String assetFolder;
  final String title1;
  final String? title2;
  final String? title1Font; 
  final String? title2Font; 
  final TextDirection title1Direction;
  final TextDirection? title2Direction;
  final String? img;
  final List<CardInfo> cards;

  List<ScriptureSet> sets = [];
  Uri base = Uri.base;
  bool isLoading = false;
  String? error;

  ScriptureSet({
    this.id = '',
    this.assetFolder = '',
    this.title1 = '',
    this.title2,
    this.title1Font,
    this.title2Font,
    this.title1Direction = TextDirection.ltr,
    this.title2Direction,
    this.img,
    this.cards = const [],
  });

  factory ScriptureSet.fromJson(
    Map<String, dynamic> json, {
    List<CardInfo> cards = const [],
  }) {
    return ScriptureSet(
      id: (json['id'] ?? '').toString(),
      assetFolder: (json['assetFolder'] ?? '').toString(),
      title1: (json['title1'] ?? '').toString(),
      title2: _nullIfEmpty(json['title2']),
      title1Font: _nullIfEmptyTrimmed(json['title1Font']),
      title2Font: _nullIfEmptyTrimmed(json['title2Font']),
      title1Direction:
          _parseNullableTextDirection(json['title1Direction']) ??
          TextDirection.ltr,
      title2Direction: _parseNullableTextDirection(json['title2Direction']),
      img: _nullIfEmpty(json['img']),
      cards: cards.isNotEmpty
          ? cards
          : (json['cards'] as List<dynamic>?)
                    ?.map(
                      (e) => e is CardInfo
                          ? e
                          : CardInfo.fromJson(e as Map<String, dynamic>),
                    )
                    .toList() ??
                const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assetFolder': assetFolder,
      'title1': title1,
      'title2': title2,
      'title1Font': title1Font,
      'title2Font': title2Font,
      'title1Direction': title1Direction == TextDirection.rtl ? 'RTL' : 'LTR',
      'title2Direction': title2Direction == null
          ? null
          : (title2Direction == TextDirection.rtl ? 'RTL' : 'LTR'),
      'img': img,
      'cards': cards.map((e) => e.toJson()).toList(),
    };
  }

  /// Fetches `c/sets.csv` from [baseUri] (defaults to [Uri.base]), converts it
  /// to JSON and [ScriptureSet], then for each set fetches
  /// `c/{assetFolder}/cards.csv` and `c/{assetFolder}/content.csv`, hydrating
  /// [Content] and [CardInfo] and matching [Content] to [CardInfo] by `id`.
  Future<void> initialiseScriptureSets({
    http.Client? client,
    Uri? baseUri,
  }) async {
    final ownsClient = client == null;
    final httpClient = client ?? http.Client();
    base = baseUri ?? Uri.base;

    isLoading = true;
    error = null;
    //notifyListeners();

    try {
      final setsUri = base.resolve('c/sets.csv');
      final setsResponse = await httpClient.get(setsUri);
      if (setsResponse.statusCode != 200) {
        throw Exception(
          'Failed to load c/sets.csv (${setsResponse.statusCode}) from $setsUri',
        );
      }

      final setsCsv = utf8.decode(setsResponse.bodyBytes);
      final setsJson = csvToJson(setsCsv);

      final loadedSets = <ScriptureSet>[];
      for (final setJson in setsJson) {
        final assetFolder = (setJson['assetFolder'] ?? '').toString();
        final cardsUri = base.resolve('c/$assetFolder/cards.csv');
        final contentUri = base.resolve('c/$assetFolder/content.csv');

        final responses = await Future.wait([
          httpClient.get(cardsUri),
          httpClient.get(contentUri),
        ]);

        final cardsResponse = responses[0];
        final contentResponse = responses[1];

        if (cardsResponse.statusCode != 200) {
          throw Exception(
            'Failed to load cards.csv (${cardsResponse.statusCode}) from $cardsUri',
          );
        }
        if (contentResponse.statusCode != 200) {
          throw Exception(
            'Failed to load content.csv (${contentResponse.statusCode}) from $contentUri',
          );
        }

        final cardsJson = csvToJson(utf8.decode(cardsResponse.bodyBytes));
        final contentJson = csvToJson(utf8.decode(contentResponse.bodyBytes));

        final contents = contentJson.map(Content.fromJson).toList();
        final contentById = <String, List<Content>>{};
        for (final content in contents) {
          contentById.putIfAbsent(content.id, () => []).add(content);
        }

        final cards = cardsJson.map((cardJson) {
          final cardId = (cardJson['id'] ?? '').toString();
          return CardInfo.fromJson({
            ...cardJson,
            'cards': contentById[cardId] ?? const <Content>[],
          });
        }).toList();

        loadedSets.add(ScriptureSet.fromJson(setJson, cards: cards));
      }

      sets = loadedSets;
      await _preloadFonts(loadedSets);
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      isLoading = false;

      if (ownsClient) {
        httpClient.close();
      }
    }
  }

  /// Returns a [TextStyle] using [fontFamily] from Google Fonts merged onto
  /// [baseStyle], or [baseStyle] if [fontFamily] is null or not a known
  /// Google Font.
  static TextStyle? fontStyle(String? fontFamily, [TextStyle? baseStyle]) {
    if (fontFamily == null ||
        !GoogleFontsLite.fontsMap.containsKey(fontFamily)) {
      return baseStyle;
    }
    return GoogleFontsLite.getFont(fontFamily, textStyle: baseStyle);
  }

  /// Returns a [TextStyle] with [title1Font] applied to [baseStyle], or
  /// [baseStyle] if [title1Font] is null or unavailable.
  TextStyle? title1TextStyle([TextStyle? baseStyle]) =>
      fontStyle(title1Font, baseStyle);

  /// Returns a [TextStyle] with [title2Font] applied to [baseStyle], or
  /// [baseStyle] if [title2Font] is null or unavailable.
  TextStyle? title2TextStyle([TextStyle? baseStyle]) =>
      fontStyle(title2Font, baseStyle);

  Future<void> _preloadFonts(List<ScriptureSet> loadedSets) async {
    final fontNames = <String>{};
    for (final set in loadedSets) {
      if (set.title1Font != null) fontNames.add(set.title1Font!);
      if (set.title2Font != null) fontNames.add(set.title2Font!);
    }
    if (fontNames.isEmpty) return;

    try {
      var hasPending = false;
      for (final fontName in fontNames) {
        if (GoogleFontsLite.fontsMap.containsKey(fontName)) {
          GoogleFontsLite.getFont(fontName);
          GoogleFontsLite.getFont(fontName, fontWeight: FontWeight.bold);
          hasPending = true;
        }
      }
      if (hasPending) {
        await GoogleFontsLite.pendingFonts();
      }
    } catch (_) {
      // Allow initialization to succeed offline or in non-widget tests;
      // widgets will fall back to the default font if loading failed.
    }
  }
}
