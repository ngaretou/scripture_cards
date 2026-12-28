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
  final String? font1;
  final String? font2;
  final TextDirection direction1;
  final TextDirection? direction2;
  final String? introTitle1;
  final String? introTitle2;
  final String? introText1;
  final String? introText2;
  final String? introAudio;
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
    this.font1,
    this.font2,
    this.direction1 = TextDirection.ltr,
    this.direction2,
    this.introTitle1,
    this.introTitle2,
    this.introText1,
    this.introText2,
    this.introAudio,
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
      font1: _nullIfEmptyTrimmed(json['font1']),
      font2: _nullIfEmptyTrimmed(json['font2']),
      direction1:
          _parseNullableTextDirection(json['direction1']) ?? TextDirection.ltr,
      direction2: _parseNullableTextDirection(json['direction2']),
      introTitle1: _nullIfEmpty(json['introTitle1']),
      introTitle2: _nullIfEmpty(json['introTitle2']),
      introText1: _nullIfEmpty(json['introText1']),
      introText2: _nullIfEmpty(json['introText2']),
      introAudio: _nullIfEmpty(json['introAudio']),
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
      'font1': font1,
      'font2': font2,
      'direction1': direction1 == TextDirection.rtl ? 'RTL' : 'LTR',
      'direction2': direction2 == null
          ? null
          : (direction2 == TextDirection.rtl ? 'RTL' : 'LTR'),
      'introTitle1': introTitle1,
      'introTitle2': introTitle2,
      'introText1': introText1,
      'introText2': introText2,
      'introAudio': introAudio,
      'img': img,
      'cards': cards.map((e) => e.toJson()).toList(),
    };
  }

  ScriptureSet? currentSet;

  void setCurrentSet(ScriptureSet? set) {
    currentSet = set;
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
    base = (baseUri ?? Uri.base).resolve('.');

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

  /// Returns a [TextStyle] with [font1] applied to [baseStyle], or
  /// [baseStyle] if [font1] is null or unavailable.
  TextStyle? title1TextStyle([TextStyle? baseStyle]) =>
      fontStyle(font1, baseStyle);

  /// Returns a [TextStyle] with [font2] applied to [baseStyle], or
  /// [baseStyle] if [font2] is null or unavailable.
  TextStyle? title2TextStyle([TextStyle? baseStyle]) =>
      fontStyle(font2, baseStyle);

  /// Extracts a requested set key from [uri] query parameters.
  ///
  /// Supports `...?=waxi` (empty key), `...?set=waxi`, or a single bare
  /// parameter like `...?waxi`, as well as query parameters inside a hash
  /// fragment (e.g. `.../#/?=waxi`).
  static String? parseRequestedSetKey(Uri uri) {
    String? fromQueryString(String query) {
      if (query.isEmpty) return null;
      final parts = query.split('&').where((p) => p.isNotEmpty).toList();
      for (final part in parts) {
        final eqIndex = part.indexOf('=');
        if (eqIndex >= 0) {
          final key = Uri.decodeQueryComponent(part.substring(0, eqIndex))
              .trim();
          final value = Uri.decodeQueryComponent(part.substring(eqIndex + 1))
              .trim();
          if ((key.isEmpty || key == 'set') && value.isNotEmpty) {
            return value;
          }
        } else if (parts.length == 1) {
          final key = Uri.decodeQueryComponent(part).trim();
          if (key.isNotEmpty) return key;
        }
      }
      return null;
    }

    final fromQuery = fromQueryString(uri.query);
    if (fromQuery != null) return fromQuery;

    final qIndex = uri.fragment.indexOf('?');
    if (qIndex >= 0) {
      return fromQueryString(uri.fragment.substring(qIndex + 1));
    }
    return null;
  }

  /// Finds a loaded [ScriptureSet] matching [key] by `assetFolder` (primary)
  /// or `id` (fallback), case-insensitively.
  ScriptureSet? findSetByKey(String? key) {
    if (key == null) return null;
    final normalized = key.trim().toLowerCase();
    if (normalized.isEmpty) return null;

    for (final s in sets) {
      if (s.assetFolder.trim().toLowerCase() == normalized) {
        return s;
      }
    }
    for (final s in sets) {
      if (s.id.trim().toLowerCase() == normalized) {
        return s;
      }
    }
    return null;
  }

  /// Returns the resolved image URL for [card] relative to [base], or null if
  /// the card has no image.
  String? imageUrlFor(Uri base, CardInfo card) {
    if (card.img == null) return null;
    return base.resolve('c/$assetFolder/${card.img}').toString();
  }

  /// Returns the resolved audio URL for [card] relative to [base], or null if
  /// the card has no audio.
  String? audioUrlFor(Uri base, CardInfo card) {
    if (card.audio == null || card.audio!.isEmpty) return null;
    return base.resolve('c/$assetFolder/${card.audio}').toString();
  }

  /// Returns the unique media identifier for [card] within this set.
  String mediaIdFor(CardInfo card) => '$id:${card.id}';

  Future<void> _preloadFonts(List<ScriptureSet> loadedSets) async {
    final fontNames = <String>{};
    for (final set in loadedSets) {
      if (set.font1 != null) fontNames.add(set.font1!);
      if (set.font2 != null) fontNames.add(set.font2!);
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
