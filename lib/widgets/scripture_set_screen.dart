import 'package:provider/provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scripture_cards/widgets/detail_screen.dart';

import '../models/scripture_sets.dart';
import '../services/audio_manager.dart';
import 'app_bar.dart';

import 'content_card.dart';

class ScriptureSetScreen extends StatelessWidget {
  final ScriptureSet set;
  final VoidCallback? onHomePressed;

  const ScriptureSetScreen({
    super.key,
    required this.set,
    this.onHomePressed,
  });

  @override
  Widget build(BuildContext context) {
    final setProvider = Provider.of<ScriptureSet>(context, listen: false);
    setProvider.setCurrentSet(set);

    return SetScaffold(
      sliver: false,
      leading: onHomePressed != null
          ? IconButton(
              icon: const Icon(Icons.home),
              tooltip: 'Home',
              onPressed: onHomePressed,
            )
          : null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // In flexWeights [1, 3, 3, 1], flex: 1 cards are 1/8 of height
          // and flex: 3 cards are 3/8. Hide text below the 2/8 midpoint.
          final minHeightForText = constraints.maxHeight * 0.25;
          return CarouselView.weighted(
            padding: .symmetric(horizontal: 8, vertical: 4),
            enableSplash: false,
            scrollDirection: Axis.vertical,
            flexWeights: const [1, 3, 3, 1],
            itemSnapping: true,
            onTap: (index) {
              final card = set.cards[index];
              final mediaId = set.mediaIdFor(card);
              Provider.of<AudioManager>(
                context,
                listen: false,
              ).stopIfDifferent(mediaId);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailScreen(
                    cardInfo: card,
                    title1Style: set.title1TextStyle() ?? const TextStyle(),
                    title2Style: set.title2TextStyle() ?? const TextStyle(),
                    imageUrl: set.imageUrlFor(setProvider.base, card),
                    audioUrl: set.audioUrlFor(setProvider.base, card),
                    mediaId: mediaId,
                    album: set.title1,
                  ),
                ),
              );
            },
            children: set.cards.map((card) {
              return ContentCard(
                cardInfo: card,
                title1Style: set.title1TextStyle() ?? const TextStyle(),
                title2Style: set.title2TextStyle() ?? const TextStyle(),
                imageUrl: set.imageUrlFor(setProvider.base, card),
                audioUrl: set.audioUrlFor(setProvider.base, card),
                mediaId: set.mediaIdFor(card),
                album: set.title1,
                minHeightForText: minHeightForText,
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
