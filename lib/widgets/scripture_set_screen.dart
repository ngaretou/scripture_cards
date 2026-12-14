import 'package:material_ui/material_ui.dart';
import 'package:scripture_cards/widgets/detail_screen.dart';

import '../models/scripture_sets.dart';

import 'content_card.dart';

class ScriptureSetScreen extends StatelessWidget {
  final ScriptureSet set;

  const ScriptureSetScreen({super.key, required this.set});

  @override
  Widget build(BuildContext context) {
    return CarouselView.weighted(
      scrollDirection: Axis.vertical,
      flexWeights: const [1, 3, 3, 1],
      itemSnapping: true,
      onTap: (index) {
        final card = set.cards[index];
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DetailScreen(cardInfo: card)),
        );
      },
      children: set.cards.map((card) {
        return ContentCard(cardInfo: card);
      }).toList(),
    );
  }
}
