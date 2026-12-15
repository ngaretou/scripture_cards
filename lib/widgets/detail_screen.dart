import 'package:material_ui/material_ui.dart';

import '../utils/usfm_composer.dart';

import '../models/content_cards.dart';
import 'audio_play_button.dart';
import 'app_bar_menu.dart';
import 'app_bar.dart';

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
    List<Content> contents = cardInfo.cardContent
        .where((e) => e.id == cardInfo.id)
        .toList();

    List<Widget> bodyWidgets = [];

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
            style: textStyle,
            textDirection: content.textDirection,
            textAlign: TextAlign.center,
            // centered != null
            //     ? TextAlign.center
            //     : cardInfo.title1Direction == TextDirection.ltr
            //     ? TextAlign.left
            //     : TextAlign.right,
          ),
        );
      }
    }

    final theme = Theme.of(context);
    final bodyBaseStyle =
        (theme.textTheme.bodyLarge ?? DefaultTextStyle.of(context).style)
            .merge(title1Style)
            .copyWith(
              color:
                  theme.textTheme.bodyLarge?.color ??
                  theme.colorScheme.onSurface,
            );
    final rtlSize = bodyBaseStyle.fontSize! * 1.2;

    for (Content content in contents) {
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
      bodyWidgets.add(Divider(indent: 100, endIndent: 100));
      bodyWidgets.add(
        Text.rich(
          TextSpan(
            style: bodyBaseStyle,
            children: UsfmComposer.compose(
              content,
              baseStyle: content.textDirection == TextDirection.ltr
                  ? bodyBaseStyle
                  : bodyBaseStyle.copyWith(fontSize: rtlSize),
            ),
          ),
          textDirection: content.textDirection,
        ),
      );
      testAndAdd(content.reference, content, cardInfo);
      bodyWidgets.add(
        Divider(
          thickness: 2,
          indent: 40,
          endIndent: 40,
          color: Theme.brightnessOf(context) == Brightness.light
              ? Colors.black45
              : Colors.white54,
        ),
      );
      bodyWidgets.add(const SizedBox(height: 24));
    }
    bodyWidgets.add(SizedBox(height: 60));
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

            flexibleSpace: FlexibleSpaceBar(
              expandedTitleScale: 1.0,

              titlePadding: .only(left: 24, right: 24, bottom: 12),
              title: Text(
                cardInfo.title1,
                style: title1Style.copyWith(
                  fontSize: 20,
                  // color: Colors.white,
                  fontWeight: .bold,
                ),
                textDirection: cardInfo.title1Direction,
                textAlign: TextAlign.center,
                // maxLines: 1,
                overflow: .fade,
              ),
              // title: Text(
              //   cardInfo.title1,
              //   style: title1Style.copyWith(
              //     fontSize: 20,
              //     color: Colors.white,
              //     fontWeight: .bold,
              //   ),
              //   textDirection: cardInfo.title1Direction,
              //   textAlign: cardInfo.title1Direction == TextDirection.ltr
              //       ? TextAlign.left
              //       : TextAlign.right,
              //   // overflow: .ellipsis,
              // ),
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
                          colors: Theme.brightnessOf(context) == Brightness.dark
                              ? [Colors.black54, Colors.black12]
                              : [Colors.white54, Colors.white12],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [AppBarMenu()],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    cardInfo.title2,
                    style: title2Style.copyWith(
                      fontSize: 28,
                      // color: Colors.white,
                      fontWeight: .bold,
                    ),
                    textDirection: cardInfo.title2Direction,
                    textAlign: TextAlign.center,
                  ),
                  Divider(),
                  ...bodyWidgets,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
