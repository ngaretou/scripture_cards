import 'package:material_ui/material_ui.dart';

import 'dart:math';

import '../models/content_cards.dart';

class ContentCard extends StatelessWidget {
  final CardInfo cardInfo;

  const ContentCard({required this.cardInfo, super.key});

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: cardInfo.id,
      child: Material(
        color: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cardInfo.img != null)
                Image.network(cardInfo.img!, fit: BoxFit.cover),
              if (cardInfo.img == null) Container(color: randomColor()),

              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.center,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
              ),

              Positioned(
                left: 24,
                right: 24,
                bottom: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cardInfo.title1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tap to explore',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color randomColor() =>
    Color((Random().nextDouble() * 0xFFFFFF).toInt()).withAlpha(255);
