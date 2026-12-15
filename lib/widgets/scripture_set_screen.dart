import 'package:provider/provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scripture_cards/widgets/detail_screen.dart';

import '../models/content_cards.dart';
import '../models/scripture_sets.dart';

import 'content_card.dart';

class ScriptureSetScreen extends StatelessWidget {
  final ScriptureSet set;

  const ScriptureSetScreen({super.key, required this.set});

  String? _imageUrlFor(Uri base, CardInfo card) {
    if (card.img == null) return null;
    return '${base}c/${set.assetFolder}/${card.img}';
  }

  @override
  Widget build(BuildContext context) {
    final setProvider = Provider.of<ScriptureSet>(context, listen: false);
    // double width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 500),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // In flexWeights [1, 3, 3, 1], flex: 1 cards are 1/8 of height
              // and flex: 3 cards are 3/8. Hide text below the 2/8 midpoint.
              final minHeightForText = constraints.maxHeight * 0.25;
              return CarouselView.weighted(
                scrollDirection: Axis.vertical,
                flexWeights: const [1, 3, 3, 1],
                itemSnapping: true,
                onTap: (index) {
                  final card = set.cards[index];
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailScreen(
                        cardInfo: card,
                        title1Style:
                            set.title1TextStyle() ??
                            DefaultTextStyle.of(context).style,
                        title2Style:
                            set.title2TextStyle() ??
                            DefaultTextStyle.of(context).style,
                        imageUrl: _imageUrlFor(setProvider.base, card),
                      ),
                    ),
                  );
                },
                children: set.cards.map((card) {
                  return ContentCard(
                    cardInfo: card,
                    title1Style:
                        set.title1TextStyle() ??
                        DefaultTextStyle.of(context).style,
                    title2Style:
                        set.title2TextStyle() ??
                        DefaultTextStyle.of(context).style,
                    imageUrl: _imageUrlFor(setProvider.base, card),
                    minHeightForText: minHeightForText,
                  );
                }).toList(),
              );
            },
          ),
        ),
      ),
    );
  }
}
