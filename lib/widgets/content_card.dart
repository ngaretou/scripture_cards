import 'package:material_ui/material_ui.dart';

import 'dart:math';

import '../models/content_cards.dart';

class ContentCard extends StatelessWidget {
  final CardInfo cardInfo;
  final String? imageUrl;
  final double minHeightForText;

  const ContentCard({
    required this.cardInfo,
    required this.imageUrl,
    this.minHeightForText = 0,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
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
                    Image.network(imageUrl!, fit: BoxFit.cover),
                  if (imageUrl == null)
                    Container(color: randomColor(cardInfo.id)),

                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.center,
                        colors: [Colors.black87, Colors.black12],
                      ),
                    ),
                  ),

                  Positioned(
                    top: 12,
                    left: 24,
                    right: 24,
                    child: AnimatedOpacity(
                      opacity: showText ? 1 : 0,
                      duration: Durations.short4,
                      child: Column(
                        crossAxisAlignment: .start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            cardInfo.title1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: .bold,
                            ),
                            textDirection: cardInfo.title1Direction,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            cardInfo.title2,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                            textDirection: cardInfo.title2Direction,
                          ),
                        ],
                      ),
                    ),
                  ),

                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: AnimatedOpacity(
                      opacity: showText ? 1 : 0,
                      duration: Durations.short4,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          color: Theme.of(context).colorScheme.primaryContainer,
                        ),
                        child: IconButton(
                          onPressed: () {},
                          icon: Icon(Icons.play_arrow),
                        ),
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

Color randomColor(String seed) =>
    Color((Random(seed.hashCode).nextDouble() * 0xFFFFFF).toInt())
        .withAlpha(255);
