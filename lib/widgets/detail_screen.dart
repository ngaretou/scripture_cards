import 'dart:ui';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../utils/usfm_composer.dart';
import '../main.dart';
import '../models/content_cards.dart';
import '../models/scripture_sets.dart';
import '../services/audio_manager.dart';
import 'audio_play_button.dart';
import 'app_bar_menu.dart';
import 'app_bar.dart';

// TODO this hardcodes Harmattan for AS - make this a card level choice

class DetailScreen extends StatefulWidget {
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
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final PageController _pageController;
  late int _currentIndex;
  late final List<CardInfo> _cards;
  late final ScriptureSet _set;
  late final Uri _base;

  @override
  void initState() {
    super.initState();
    final setProvider = Provider.of<ScriptureSet>(context, listen: false);
    _set = setProvider.currentSet!;
    _base = setProvider.base;
    _cards = _set.cards.isNotEmpty ? _set.cards : [widget.cardInfo];
    final foundIndex = _cards.indexWhere((c) => c.id == widget.cardInfo.id);
    _currentIndex = foundIndex >= 0 ? foundIndex : 0;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
    });
    Provider.of<AudioManager>(context, listen: false).stop();
  }

  void _goToPage(int index) {
    if (index < 0 || index >= _cards.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  String? _imageUrlFor(CardInfo card) {
    if (card.id == widget.cardInfo.id && widget.imageUrl != null) {
      return widget.imageUrl;
    }
    return _set.imageUrlFor(_base, card);
  }

  String? _audioUrlFor(CardInfo card) {
    if (card.id == widget.cardInfo.id && widget.audioUrl != null) {
      return widget.audioUrl;
    }
    return _set.audioUrlFor(_base, card);
  }

  String _mediaIdFor(CardInfo card) {
    if (card.id == widget.cardInfo.id && widget.mediaId != null) {
      return widget.mediaId!;
    }
    return _set.mediaIdFor(card);
  }

  @override
  Widget build(BuildContext context) {
    final currentCard = _cards[_currentIndex];
    final currentAudioUrl = _audioUrlFor(currentCard);
    final hasAudio = currentAudioUrl != null && currentAudioUrl.isNotEmpty;
    final showToolbar = hasAudio || _cards.length > 1;

    return SetScaffold(
      sliver: true,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: _cards.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, index) {
              final card = _cards[index];
              return _DetailCardView(
                cardInfo: card,
                set: _set,
                title1Style: widget.title1Style,
                title2Style: widget.title2Style,
                imageUrl: _imageUrlFor(card),
              );
            },
          ),
          if (showToolbar)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Center(
                    child: _DetailFloatingToolbar(
                      canGoPrevious: _currentIndex > 0,
                      canGoNext: _currentIndex < _cards.length - 1,
                      onPrevious: () => _goToPage(_currentIndex - 1),
                      onNext: () => _goToPage(_currentIndex + 1),
                      audioButton: hasAudio
                          ? AudioPlayButton.fab(
                              mediaId: _mediaIdFor(currentCard),
                              audioUrl: currentAudioUrl,
                              title: currentCard.title1,
                              album: widget.album ?? _set.title1,
                              artist: currentCard.title2.isNotEmpty
                                  ? currentCard.title2
                                  : null,
                              artUrl: _imageUrlFor(currentCard),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailFloatingToolbar extends StatelessWidget {
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final Widget? audioButton;

  const _DetailFloatingToolbar({
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    this.audioButton,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasAudio = audioButton != null;

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),

            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  // color: colorScheme.surfaceContainerHigh.withValues(
                  //   alpha: 0.75,
                  // ),
                  color: colorScheme.surfaceContainer.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    // color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                    color: colorScheme.outlineVariant,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    IconButton(
                      onPressed: canGoPrevious ? onPrevious : null,
                      icon: const Icon(Icons.chevron_left),

                      constraints: const BoxConstraints(
                        minWidth: 48,
                        // minHeight: 44,
                      ),
                    ),
                    SizedBox(width: hasAudio ? 70 : 4),
                    IconButton(
                      onPressed: canGoNext ? onNext : null,
                      icon: const Icon(Icons.chevron_right),

                      constraints: const BoxConstraints(
                        minWidth: 48,
                        // minHeight: 44,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (hasAudio) audioButton!,
      ],
    );
  }
}

class _DetailCardView extends StatelessWidget {
  final CardInfo cardInfo;
  final ScriptureSet set;
  final TextStyle title1Style;
  final TextStyle title2Style;
  final String? imageUrl;

  const _DetailCardView({
    required this.cardInfo,
    required this.set,
    required this.title1Style,
    required this.title2Style,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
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
          : set.direction2 ?? TextDirection.ltr;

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
    bodyWidgets.add(const SizedBox(height: 20));

    final double titleBaseTextSize = 18;
    return CustomScrollView(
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
                        Image.network(
                          imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Image.network(
                              'https://picsum.photos/id/${Random(int.parse(cardInfo.id)).nextInt(1000)}/400/600',
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: randomColor(cardInfo.id),
                                );
                              },
                            );
                          },
                        ),
                      if (imageUrl == null) Container(color: Colors.amber),

                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors:
                                Theme.brightnessOf(context) == Brightness.dark
                                ? [Colors.black54, Colors.black12]
                                : [Colors.white70, Colors.black12],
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
            height: 10,
            width: double.infinity,

            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              // borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)              ),
            ),
          ),
        ),
      ],
    );
  }
}
