import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../utils/usfm_composer.dart';

import '../models/content_cards.dart';
import '../models/scripture_sets.dart';
import 'audio_play_button.dart';
import 'app_bar_menu.dart';
import 'app_bar.dart';

// TODO this hardcodes Harmattan for AS - make this a card level choice

class DetailScreen extends StatelessWidget {
  final CardInfo cardInfo;
  final TextStyle title1Style;
  final TextStyle title2Style;
  final String? imageUrl;
  final String? audioUrl;
  final String? mediaId;
  final String? album;

  const DetailScreen({
    super.key,
    required this.cardInfo,
    required this.title1Style,
    required this.title2Style,
    this.imageUrl,
    this.audioUrl,
    this.mediaId,
    this.album,
  });

  @override
  Widget build(BuildContext context) {
    final setProvider = Provider.of<ScriptureSet>(context, listen: false);
    ScriptureSet set = setProvider.currentSet!;

    List<Content> contents = cardInfo.cardContent
        .where((e) => e.id == cardInfo.id)
        .toList();

    List<Widget> bodyWidgets = [];

    final theme = Theme.of(context);
    final bodyBaseStyle =
        (theme.textTheme.bodyLarge ?? DefaultTextStyle.of(context).style)
            .merge(title1Style)
            .copyWith(
              color:
                  theme.textTheme.bodyLarge?.color ??
                  theme.colorScheme.onSurface,
            );
    final rtlSize = bodyBaseStyle.fontSize! * 1.5;

    for (Content content in contents) {
      final TextDirection direction = content.formattingId == '1'
          ? set.direction1
          : set.direction2!;

      void testAndAdd(
        String? text,
        Content content,
        CardInfo cardInfo, {
        TextStyle? textStyle,
        bool? centered,
      }) {
        textStyle = textStyle ?? Theme.of(context).textTheme.bodyMedium;
        if (text != null) {
          bodyWidgets.add(
            Text(
              text,
              style: direction == .rtl
                  ? GoogleFonts.harmattan(textStyle: textStyle)
                  : textStyle,
              textDirection: direction,
              textAlign: TextAlign.center,
            ),
          );
        }
      }

      testAndAdd(
        content.title,
        content,
        cardInfo,
        textStyle: Theme.of(context).textTheme.headlineLarge,
        centered: true,
      );

      testAndAdd(
        content.subtitle1,
        content,
        cardInfo,
        textStyle: Theme.of(context).textTheme.headlineMedium,
        centered: true,
      );
      testAndAdd(
        content.subtitle2,
        content,
        cardInfo,
        textStyle: Theme.of(context).textTheme.titleLarge,
        centered: true,
      );
      testAndAdd(
        content.subtitle3,
        content,
        cardInfo,
        textStyle: Theme.of(context).textTheme.titleLarge,
        centered: true,
      );
      testAndAdd(
        content.subtitle4,
        content,
        cardInfo,
        textStyle: Theme.of(context).textTheme.labelLarge,
        centered: true,
      );
      bodyWidgets.add(SizedBox(height: 12));
      bodyWidgets.add(
        Card(
          // color: Colors.red,
          surfaceTintColor: Theme.of(context).colorScheme.primary,
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Text.rich(
              TextSpan(
                style: bodyBaseStyle,
                children: UsfmComposer.compose(
                  content,
                  direction: direction,
                  baseStyle: direction == .ltr
                      ? bodyBaseStyle
                      : GoogleFonts.harmattan(
                          textStyle: bodyBaseStyle.copyWith(fontSize: rtlSize),
                        ),
                ),
              ),
              textDirection: direction,
            ),
          ),
        ),
      );
      testAndAdd(content.reference, content, cardInfo);
      bodyWidgets.add(const SizedBox(height: 12));

      bodyWidgets.add(const SizedBox(height: 24));
    }
    bodyWidgets.add(SizedBox(height: 60));

    final double titleBaseTextSize = 18;
    return SetScaffold(
      sliver: true,
      floatingActionButton: (audioUrl == null || audioUrl!.isEmpty)
          ? null
          : AudioPlayButton.fab(
              mediaId: mediaId ?? cardInfo.id,
              audioUrl: audioUrl,
              title: cardInfo.title1,
              album: album,
              artist: cardInfo.title2.isNotEmpty ? cardInfo.title2 : null,
              artUrl: imageUrl,
            ),
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            automaticallyImplyLeading: true,
            expandedHeight: 450,
            pinned: true,

            flexibleSpace: LayoutBuilder(
              builder: (context, constraints) {
                final totalTopSpace =
                    kToolbarHeight + MediaQuery.of(context).padding.top;
                final percent =
                    ((constraints.maxHeight - totalTopSpace) /
                    (200 - totalTopSpace));

                final isCollapsed = percent < 0.3; // 80% collapsed

                return FlexibleSpaceBar(
                  expandedTitleScale: 1.3,

                  titlePadding: isCollapsed
                      ? .only(left: 56, right: 56, bottom: 12)
                      : .only(left: 12, right: 12, bottom: 12),
                  centerTitle: true,
                  // these are the two different formats that appear when the
                  // scroll is at full extent and then scrolled up into the app bar
                  title: isCollapsed
                      ? Text(
                          key: ValueKey('collapsed'),
                          cardInfo.title1,
                          style: title1Style.copyWith(
                            fontSize: set.direction1 == .ltr
                                ? titleBaseTextSize
                                : titleBaseTextSize * 1.67,
                            // color: Colors.white,
                            fontWeight: .bold,
                          ),
                          textDirection: set.direction1,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: .ellipsis,
                        )
                      : Text(
                          key: ValueKey('full title'),
                          cardInfo.title1,
                          style: title1Style.copyWith(
                            fontSize: set.direction1 == .ltr
                                ? titleBaseTextSize
                                : titleBaseTextSize * 1.67,
                            // color: Colors.white,
                            fontWeight: .bold,
                          ),
                          textDirection: set.direction1,
                          textAlign: TextAlign.center,
                        ),

                  background: Hero(
                    tag: cardInfo.id,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (imageUrl != null)
                          Image.network(imageUrl!, fit: BoxFit.cover),
                        if (imageUrl == null) Container(color: Colors.amber),

                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors:
                                  Theme.brightnessOf(context) == Brightness.dark
                                  ? [Colors.black54, Colors.black12]
                                  : [Colors.white54, Colors.white12],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            actions: [AppBarMenu()],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // this is the below hero header title2. It's a bit bigger than 1.5 as the hero grows the title as well
                  Text(
                    cardInfo.title2,
                    style: title2Style.copyWith(
                      fontSize: set.direction2 == TextDirection.ltr
                          ? titleBaseTextSize
                          : titleBaseTextSize * 1.67,
                      // color: Colors.white,
                      fontWeight: .bold,
                    ),
                    textDirection: set.direction2,
                    textAlign: TextAlign.center,
                  ),
                  Divider(
                    color: Theme.of(context).colorScheme.primary,
                    indent: 24,
                    endIndent: 24,
                  ),
                  ...bodyWidgets,
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              height: 20,
              width: double.infinity,

              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
