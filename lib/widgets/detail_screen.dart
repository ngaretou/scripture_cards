import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/content_cards.dart';

class DetailScreen extends StatelessWidget {
  final CardInfo cardInfo;
  final String? imageUrl;

  const DetailScreen({super.key, required this.cardInfo, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    List<Content> contents = cardInfo.cardContent
        .where((e) => e.id == cardInfo.id)
        .toList();
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent,),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 500),
          child: Scaffold(
            body: CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 450,
                  pinned: true,

                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(cardInfo.title1),

                    background: Hero(
                      tag: cardInfo.id,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (imageUrl != null)
                            Image.network(imageUrl!, fit: BoxFit.cover),
                          if (imageUrl == null) Container(color: Colors.amber),

                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Colors.black54, Colors.transparent],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cardInfo.title1,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          contents[0].text,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),

                        const SizedBox(height: 24),

                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
