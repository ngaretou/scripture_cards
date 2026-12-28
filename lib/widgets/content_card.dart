import 'package:material_ui/material_ui.dart';

import 'dart:math';

import 'package:provider/provider.dart';

import '../main.dart';
import '../models/content_cards.dart';
import 'audio_play_button.dart';
import '../models/scripture_sets.dart';

class ContentCard extends StatelessWidget {
  final CardInfo cardInfo;
  final TextStyle title1Style;
  final TextStyle title2Style;
  final String? imageUrl;
  final String? audioUrl;
  final String? mediaId;
  final String? album;
  final double minHeightForText;

  const ContentCard({
    required this.cardInfo,
    required this.title1Style,
    required this.title2Style,
    required this.imageUrl,
    this.audioUrl,
    this.mediaId,
    this.album,
    this.minHeightForText = 0,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final setProvider = Provider.of<ScriptureSet>(context, listen: false);
    ScriptureSet set = setProvider.currentSet!;
    Brightness currentBrightness = Theme.of(context).brightness;
    return Hero(
      tag: cardInfo.id,
      child: Material(
        color: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showText = constraints.maxHeight >= minHeightForText;
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (imageUrl != null)
                    Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.network(
                          'https://picsum.photos/id/${Random(int.parse(cardInfo.id)).nextInt(1000)}/400/600',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(color: randomColor(cardInfo.id));
                          },
                        );
                      },
                    ),
                  if (imageUrl == null)
                    Image.network(
                      'https://picsum.photos/id/${Random(cardInfo.id.hashCode).nextInt(1000)}/400/600',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.network(
                          'https://picsum.photos/id/${Random(int.parse(cardInfo.id)).nextInt(1000)}/400/600',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(color: randomColor(cardInfo.id));
                          },
                        );
                      },
                    ),

                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: currentBrightness == Brightness.dark
                            ? [Colors.black54, Colors.black26]
                            : [Colors.black38, Colors.white70],
                      ),
                    ),
                  ),

                  Positioned(
                    top: 24,
                    left: 24,
                    right: 24,
                    child: AnimatedOpacity(
                      opacity: showText ? 1 : 0,
                      duration: Durations.short4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Text(
                            cardInfo.title1,
                            style: title1Style.copyWith(
                              fontSize: set.direction1 == TextDirection.ltr
                                  ? 20
                                  : 30,
                              // color: Colors.white,
                              fontWeight: .bold,
                            ),
                            textDirection: set.direction1,
                            textAlign: set.direction1 == TextDirection.ltr
                                ? TextAlign.left
                                : TextAlign.right,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            cardInfo.title2,
                            style: title2Style.copyWith(
                              fontSize: set.direction2 == TextDirection.ltr
                                  ? 20
                                  : 30,
                              // color: Colors.white,
                              fontWeight: .bold,
                            ),
                            textDirection: set.direction2,
                            textAlign: set.direction2 == TextDirection.rtl
                                ? TextAlign.right
                                : TextAlign.left,
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (audioUrl != null && audioUrl!.isNotEmpty)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: AnimatedOpacity(
                        opacity: showText ? 1 : 0,
                        duration: Durations.short4,
                        child: AudioPlayButton(
                          mediaId: mediaId ?? cardInfo.id,
                          audioUrl: audioUrl,
                          title: cardInfo.title1,
                          album: album,
                          artist: cardInfo.title2.isNotEmpty
                              ? cardInfo.title2
                              : null,
                          artUrl: imageUrl,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
