import 'package:material_ui/material_ui.dart';
import 'package:scripture_cards/widgets/app_bar.dart';

import '../models/content_cards.dart';
import 'audio_play_button.dart';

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
    return SetScaffold(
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
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 500),
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 450,
                pinned: true,

                flexibleSpace: FlexibleSpaceBar(
                  title: Text(cardInfo.title1, style: title1Style),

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
                      Text(cardInfo.title1, style: title1Style),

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
    );
  }
}
