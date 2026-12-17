import 'package:material_ui/material_ui.dart';

import '../models/content_cards.dart';

/// Converts plain text or USFM-formatted scripture text into a list of
/// [InlineSpan]s suitable for [Text.rich] or [RichText].
///
/// Stateless utility: handles both plain text (fast path) and USFM block/inline
/// markers (verses, headings, poetry, paragraphs, character styles, footnotes,
/// and cross-references).
class UsfmComposer {
  UsfmComposer._();

  static const Map<String, String> _supMap = {
    '0': '⁰',
    '1': '¹',
    '2': '²',
    '3': '³',
    '4': '⁴',
    '5': '⁵',
    '6': '⁶',
    '7': '⁷',
    '8': '⁸',
    '9': '⁹',
    '-': '⁻',
    '–': '⁻',
  };

  /// Converts digits and hyphens in [input] to Unicode superscript characters.
  static String toSuperscript(String input) =>
      input.split('').map((c) => _supMap[c] ?? c).join();

  /// Composes [InlineSpan]s from a [Content] item, respecting its
  /// [Content.textDirection].
  ///
  /// Note: Flutter's [TextStyle] does not carry a `textDirection` property;
  /// pass `content.textDirection` to [Text.rich] / [RichText] alongside these
  /// spans. [textDirection] is also used here for directional formatting
  /// adjustments (such as [rtlFontSizeDelta]).
  static List<InlineSpan> compose(
    Content content, {
    required TextDirection direction,
    required TextStyle baseStyle,
    Color? accentColor,
    Color? wjColor,
    bool showVerseNumbers = true,
    bool showFootnotes = false,
    double rtlFontSizeDelta = 0,
  }) {
    return composeFromText(
      content.text,
      textDirection: direction,
      baseStyle: baseStyle,
      accentColor: accentColor,
      wjColor: wjColor,
      showVerseNumbers: showVerseNumbers,
      showFootnotes: showFootnotes,
      rtlFontSizeDelta: rtlFontSizeDelta,
    );
  }

  /// Composes [InlineSpan]s from raw [text] (plain text or USFM).
  static List<InlineSpan> composeFromText(
    String text, {
    TextDirection textDirection = TextDirection.ltr,
    required TextStyle baseStyle,
    Color? accentColor,
    Color? wjColor,
    bool showVerseNumbers = true,
    bool showFootnotes = false,
    double rtlFontSizeDelta = 0,
  }) {
    if (text.isEmpty) return const [];

    final effectiveBaseStyle =
        (textDirection == TextDirection.rtl &&
            rtlFontSizeDelta != 0 &&
            baseStyle.fontSize != null)
        ? baseStyle.copyWith(fontSize: baseStyle.fontSize! + rtlFontSizeDelta)
        : baseStyle;

    // handle spaces before/after fancy french quote marks
    text = text.replaceAll('« ', '«\u00A0');
    text = text.replaceAll(' »', '\u00A0»');
    // Fast path for plain text with no USFM backslash markers.
    if (!text.contains('\\')) {
      return [TextSpan(text: text, style: effectiveBaseStyle)];
    }

    final resolvedAccent = accentColor ?? effectiveBaseStyle.color;
    final resolvedWjColor = wjColor ?? resolvedAccent;
    final spans = <InlineSpan>[];

    final lines = text
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n');

    bool pendingParagraphIndent = false;
    bool hasRenderedContent = false;

    for (var rawLine in lines) {
      final line = rawLine.trimRight();
      if (line.trim().isEmpty) {
        if (hasRenderedContent) {
          _appendText(spans, '\n', effectiveBaseStyle);
        }
        continue;
      }

      final block = _extractLeadingBlockMarker(line);
      final marker = block.marker;
      var body = block.remainder;

      if (marker != null) {
        // Skip non-body USFM header/metadata markers.
        if (_isMetadataMarker(marker)) {
          continue;
        }

        // Chapter marker (\c 3): skip rendering raw marker text.
        if (marker == 'c') {
          continue;
        }

        // Blank line / stanza break (\b).
        if (marker == 'b') {
          if (hasRenderedContent) {
            _appendText(spans, '\n', effectiveBaseStyle);
          }
          pendingParagraphIndent = false;
          continue;
        }

        // Paragraph / intro-paragraph markers that may appear on their own line
        // before \v lines.
        if (_isIndentedParagraphMarker(marker)) {
          if (body.isEmpty) {
            if (hasRenderedContent) {
              _appendText(spans, '\n', effectiveBaseStyle);
            }
            pendingParagraphIndent = true;
            continue;
          }
        } else if (_isFlushParagraphMarker(marker)) {
          pendingParagraphIndent = false;
          if (body.isEmpty) {
            if (hasRenderedContent) {
              _appendText(spans, '\n', effectiveBaseStyle);
            }
            continue;
          }
        }
      }

      if (hasRenderedContent) {
        _appendText(spans, '\n', effectiveBaseStyle);
      }

      final lineStyle = _styleForBlockMarker(marker, effectiveBaseStyle);
      final prefix = _prefixForBlockMarker(
        marker,
        pendingParagraphIndent: pendingParagraphIndent,
      );
      pendingParagraphIndent = false;

      if (prefix.isNotEmpty) {
        _appendText(spans, prefix, lineStyle);
      }

      if (body.isNotEmpty) {
        _parseInlineMarkers(
          body,
          spans: spans,
          baseStyle: lineStyle,
          accentColor: resolvedAccent,
          wjColor: resolvedWjColor,
          showVerseNumbers: showVerseNumbers,
          showFootnotes: showFootnotes,
        );
      }

      hasRenderedContent = true;
    }

    return spans;
  }

  static _BlockSplit _extractLeadingBlockMarker(String line) {
    final trimmed = line.trimLeft();
    if (!trimmed.startsWith('\\')) {
      return _BlockSplit(null, line);
    }

    final match = RegExp(r'^\\([a-zA-Z]+\d*)(?:\s+(.*))?$').firstMatch(trimmed);
    if (match == null) {
      return _BlockSplit(null, line);
    }

    final marker = match.group(1)!;
    final remainder = (match.group(2) ?? '').trimLeft();

    // Only treat known block/paragraph markers as line-level markers.
    // Inline markers like \v, \it, \wj at the start of a line stay in `body`.
    if (_isBlockMarker(marker)) {
      return _BlockSplit(marker, remainder);
    }

    return _BlockSplit(null, trimmed);
  }

  static bool _isBlockMarker(String m) {
    return _isMetadataMarker(m) ||
        m == 'c' ||
        m == 'b' ||
        _isIndentedParagraphMarker(m) ||
        _isFlushParagraphMarker(m) ||
        _isHeadingMarker(m) ||
        _isPoetryMarker(m) ||
        _isListMarker(m) ||
        m == 'd' ||
        m == 'r';
  }

  static bool _isMetadataMarker(String m) {
    return m == 'id' ||
        m == 'ide' ||
        m == 'rem' ||
        m == 'sts' ||
        m == 'h' ||
        m.startsWith('toc');
  }

  static bool _isIndentedParagraphMarker(String m) {
    return m == 'p' ||
        m == 'po' ||
        m == 'pr' ||
        m == 'cls' ||
        m == 'pmo' ||
        m == 'pm' ||
        m == 'pmc' ||
        m == 'pmr' ||
        m == 'mi' ||
        m == 'pc' ||
        m == 'ip' ||
        m == 'im' ||
        m == 'ie' ||
        m.startsWith('pi') ||
        m.startsWith('ph');
  }

  static bool _isFlushParagraphMarker(String m) {
    return m == 'm' || m == 'nb';
  }

  static bool _isHeadingMarker(String m) {
    return m.startsWith('mt') ||
        m.startsWith('mte') ||
        m.startsWith('ms') ||
        m == 'mr' ||
        m == 'sr' ||
        m == 'sp' ||
        m.startsWith('sd') ||
        RegExp(r'^s\d*$').hasMatch(m);
  }

  static bool _isPoetryMarker(String m) {
    return RegExp(r'^q\d*$').hasMatch(m) ||
        m == 'qr' ||
        m == 'qc' ||
        m == 'qa' ||
        m == 'qd' ||
        m.startsWith('qm');
  }

  static bool _isListMarker(String m) {
    return m == 'lh' ||
        m == 'lf' ||
        m.startsWith('li') ||
        m.startsWith('lim') ||
        m.startsWith('ili');
  }

  static TextStyle _styleForBlockMarker(String? marker, TextStyle base) {
    if (marker == null) return base;

    final baseSize = base.fontSize ?? 16.0;

    if (marker.startsWith('mt') || marker.startsWith('mte')) {
      return base.copyWith(
        fontSize: baseSize * 1.5,
        fontWeight: FontWeight.bold,
      );
    }
    if (RegExp(r'^s\d*$').hasMatch(marker) || marker.startsWith('ms')) {
      return base.copyWith(
        fontSize: baseSize * 1.2,
        fontWeight: FontWeight.bold,
      );
    }
    if (marker == 'mr' || marker == 'r' || marker == 'sr') {
      return base.copyWith(
        fontSize: baseSize * 0.9,
        fontStyle: FontStyle.italic,
      );
    }
    if (marker == 'd' || marker == 'sp') {
      return base.copyWith(fontStyle: FontStyle.italic);
    }
    return base;
  }

  static String _prefixForBlockMarker(
    String? marker, {
    required bool pendingParagraphIndent,
  }) {
    if (marker == null) {
      return pendingParagraphIndent ? '    ' : '';
    }
    if (_isListMarker(marker)) {
      return '•\t';
    }
    if (marker == 'q2' || marker == 'qm2') {
      return '        ';
    }
    if (marker == 'q3' || marker == 'qm3') {
      return '            ';
    }
    if (_isPoetryMarker(marker)) {
      return '    ';
    }
    if (marker == 'pi2') {
      return '        ';
    }
    if (_isIndentedParagraphMarker(marker)) {
      return '    ';
    }
    return pendingParagraphIndent ? '    ' : '';
  }

  static void _parseInlineMarkers(
    String input, {
    required List<InlineSpan> spans,
    required TextStyle baseStyle,
    required Color? accentColor,
    required Color? wjColor,
    required bool showVerseNumbers,
    required bool showFootnotes,
  }) {
    final styleStack = <String>[];
    var i = 0;
    final buffer = StringBuffer();

    void flushBuffer() {
      if (buffer.isEmpty) return;
      _appendText(
        spans,
        buffer.toString(),
        _applyInlineStack(baseStyle, styleStack, wjColor: wjColor),
      );
      buffer.clear();
    }

    while (i < input.length) {
      if (input[i] != '\\') {
        buffer.write(input[i]);
        i++;
        continue;
      }

      // Check for verse marker: \v <number>
      final verseMatch = RegExp(r'^\\v\s+([^\s\\]+)\s*')
          .firstMatch(input.substring(i));
      if (verseMatch != null) {
        flushBuffer();
        if (showVerseNumbers) {
          final verseNum = verseMatch.group(1)!;
          _appendText(
            spans,
            '${toSuperscript(verseNum)}\u00A0',
            baseStyle.copyWith(
              color: accentColor,
              decoration: TextDecoration.none,
            ),
          );
        }
        i += verseMatch.end;
        continue;
      }

      // Check for footnote or cross-reference block: \f ... \f*, \fe ... \fe*, \x ... \x*
      final noteMatch = RegExp(r'^\\(fe|f|x)\s[\s\S]*?\\\1\*')
          .firstMatch(input.substring(i));
      if (noteMatch != null) {
        flushBuffer();
        if (showFootnotes) {
          _appendText(
            spans,
            '*',
            baseStyle.copyWith(
              color: accentColor,
              decoration: TextDecoration.none,
            ),
          );
        }
        i += noteMatch.end;
        continue;
      }

      // Check for closing character marker: \tag* or \+tag*
      final closeMatch = RegExp(r'^\\\+?([a-zA-Z]+\d*)\*')
          .firstMatch(input.substring(i));
      if (closeMatch != null) {
        flushBuffer();
        final tag = closeMatch.group(1)!;
        final idx = styleStack.lastIndexOf(tag);
        if (idx != -1) {
          styleStack.removeAt(idx);
        }
        i += closeMatch.end;
        continue;
      }

      // Check for opening character marker: \tag or \+tag followed by space
      final openMatch = RegExp(r'^\\\+?([a-zA-Z]+\d*)\s+')
          .firstMatch(input.substring(i));
      if (openMatch != null) {
        flushBuffer();
        final tag = openMatch.group(1)!;
        styleStack.add(tag);
        i += openMatch.end;
        continue;
      }

      // Unknown backslash sequence: emit literal character to avoid infinite loop.
      buffer.write(input[i]);
      i++;
    }

    flushBuffer();
  }

  static TextStyle _applyInlineStack(
    TextStyle base,
    List<String> stack, {
    required Color? wjColor,
  }) {
    if (stack.isEmpty) return base;

    var style = base;
    for (final tag in stack) {
      switch (tag) {
        case 'it':
        case 'add':
        case 'tl':
        case 'bk':
        case 'qs':
        case 'qt':
        case 'em':
          style = style.copyWith(fontStyle: FontStyle.italic);
          break;
        case 'bd':
        case 'qac':
          style = style.copyWith(fontWeight: FontWeight.bold);
          break;
        case 'bdit':
          style = style.copyWith(
            fontWeight: FontWeight.bold,
            fontStyle: FontStyle.italic,
          );
          break;
        case 'wj':
          style = style.copyWith(color: wjColor);
          break;
        case 'nd':
        case 'sc':
          style = style.copyWith(
            fontFeatures: const [FontFeature.enable('smcp')],
          );
          break;
        case 'sup':
          final size = style.fontSize;
          style = style.copyWith(
            fontSize: size != null ? size * 0.75 : null,
            fontFeatures: const [FontFeature.superscripts()],
          );
          break;
        default:
          break;
      }
    }
    return style;
  }

  static void _appendText(
    List<InlineSpan> spans,
    String text,
    TextStyle style,
  ) {
    if (text.isEmpty) return;
    if (spans.isNotEmpty) {
      final last = spans.last;
      if (last is TextSpan && last.style == style && last.recognizer == null) {
        spans[spans.length - 1] = TextSpan(
          text: '${last.text ?? ''}$text',
          style: style,
        );
        return;
      }
    }
    spans.add(TextSpan(text: text, style: style));
  }
}

class _BlockSplit {
  final String? marker;
  final String remainder;

  const _BlockSplit(this.marker, this.remainder);
}
