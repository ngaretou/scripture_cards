import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:scripture_cards/models/content_cards.dart';
import 'package:scripture_cards/services/theme_manager.dart';
import 'package:scripture_cards/widgets/detail_screen.dart';

void main() {
  CardInfo makeCard(String text) {
    return CardInfo(
      id: '1',
      title1: 'Title 1',
      title2: 'Title 2',
      title1Direction: TextDirection.ltr,
      title2Direction: TextDirection.rtl,
      cardContent: [
        Content(
          id: '1',
          text: text,
          textDirection: TextDirection.ltr,
        ),
      ],
    );
  }

  Widget buildHarness({
    required ThemeManager themeManager,
    required CardInfo cardInfo,
    required TextStyle title1Style,
  }) {
    return ChangeNotifierProvider<ThemeManager>.value(
      value: themeManager,
      child: Consumer<ThemeManager>(
        builder: (context, manager, _) {
          return MaterialApp(
            theme: ThemeData(
              colorSchemeSeed: Colors.deepPurple,
              useMaterial3: true,
            ),
            darkTheme: ThemeData(
              colorSchemeSeed: Colors.deepPurple,
              brightness: Brightness.dark,
              useMaterial3: true,
            ),
            themeMode: manager.themeMode,
            home: DetailScreen(
              cardInfo: cardInfo,
              title1Style: title1Style,
              title2Style: const TextStyle(),
            ),
          );
        },
      ),
    );
  }

  Color? renderedSpanColor(WidgetTester tester, String needle) {
    final richTexts = tester.widgetList<RichText>(find.byType(RichText));
    for (final richText in richTexts) {
      final span = richText.text;
      if (span is TextSpan && span.toPlainText().contains(needle)) {
        return span.style?.color ??
            span.children
                ?.whereType<TextSpan>()
                .firstOrNull
                ?.style
                ?.color;
      }
    }
    return null;
  }

  testWidgets(
    'DetailScreen body text updates color on light/dark mode switch when title1Style has null color',
    (tester) async {
      final themeManager = ThemeManager()..setThemeMode(ThemeMode.light);
      final card = makeCard(r'\p \v 1 In the beginning was the Word.');

      await tester.pumpWidget(
        buildHarness(
          themeManager: themeManager,
          cardInfo: card,
          title1Style: const TextStyle(fontFamily: 'Poppins'),
        ),
      );

      final lightColor = renderedSpanColor(tester, 'In the beginning');
      expect(lightColor, isNotNull);
      expect(lightColor!.computeLuminance(), lessThan(0.5));

      themeManager.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      final darkColor = renderedSpanColor(tester, 'In the beginning');
      expect(darkColor, isNotNull);
      expect(darkColor, isNot(equals(lightColor)));
      expect(darkColor!.computeLuminance(), greaterThan(0.5));
    },
  );

  testWidgets(
    'DetailScreen body text updates color on light/dark mode switch even if title1Style carries a stale color',
    (tester) async {
      final themeManager = ThemeManager()..setThemeMode(ThemeMode.light);
      final card = makeCard('Plain scripture text.');

      await tester.pumpWidget(
        buildHarness(
          themeManager: themeManager,
          cardInfo: card,
          title1Style: const TextStyle(color: Colors.black),
        ),
      );

      final lightColor = renderedSpanColor(tester, 'Plain scripture text.');
      expect(lightColor, isNotNull);
      expect(lightColor!.computeLuminance(), lessThan(0.5));

      themeManager.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      final darkColor = renderedSpanColor(tester, 'Plain scripture text.');
      expect(darkColor, isNotNull);
      expect(darkColor, isNot(equals(lightColor)));
      expect(darkColor!.computeLuminance(), greaterThan(0.5));
    },
  );
}
