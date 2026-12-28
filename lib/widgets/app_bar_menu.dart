import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/audio_manager.dart';
import '../utils/usfm_composer.dart';
import '../models/scripture_sets.dart';
import '../services/app_settings.dart';
import '../services/theme_manager.dart';
import 'audio_play_button.dart';
import 'qr_share.dart';

class AppBarMenu extends StatelessWidget {
  const new({super.key});

  Future<void> _showAboutPopup(BuildContext context) async {
    final info = await PackageInfo.fromPlatform();
    if (!context.mounted) return;

    final appName = info.appName.isNotEmpty ? info.appName : 'Scripture Cards';
    final versionText = info.buildNumber.isNotEmpty
        ? '${info.version} (${info.buildNumber})'
        : info.version;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        image: DecorationImage(
                          image: AssetImage("assets/images/cards.png"),
                        ),
                        // color: Colors.transparent,
                        // borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 200),
                          child: Text(
                            'Ay Kàrt',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        Text('Version ${info.version} (${info.buildNumber})'),

                        const Text('© 2026 Foundational LLC'),

                        Text(
                          'kIsWeb    ${kIsWeb == true ? '✅' : '❎'}\nkIsWasm ${kIsWasm == true ? '✅' : '❎'}',
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 20),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          style: Theme.of(context).textTheme.bodyLarge!
                              .copyWith(fontStyle: FontStyle.italic),
                          text: 'Kàddug Yàlla',
                        ),
                        TextSpan(
                          style: Theme.of(context).textTheme.bodyLarge,
                          text: ' copyright © 2025 La MBS.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),

          // Column(
          //   mainAxisSize: MainAxisSize.min,
          //   crossAxisAlignment: CrossAxisAlignment.start,
          //   children: [
          //     Text('Version: ${info.version}'),
          //     const SizedBox(height: 4),
          //     Text('Build: ${info.buildNumber}'),
          //     const SizedBox(height: 4),
          //     Text('Package: ${info.packageName}'),
          //   ],
          // ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                showLicensePage(
                  context: context,
                  applicationName: appName,
                  applicationVersion: versionText,
                );
              },
              child: const Text('Licenses'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final audioManager = Provider.of<AudioManager>(context, listen: false);
    final setProvider = Provider.of<ScriptureSet>(context, listen: false);
    ScriptureSet? set = setProvider.currentSet;

    Future<void> showSetInfoPopup(
      BuildContext context,
      ScriptureSet set,
    ) async {
      double heightPercentage = .9;

      String? img() {
        return '${setProvider.base}/c/${set.assetFolder}/${set.img ?? set.cards.first.img}';
      }

      showModalBottomSheet(
        context: context,
        showDragHandle: true,

        // color must be set in the container below as when theme changes that does change
        // but this doesn't and we have theme change button in this sheet at times
        // backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        // scrollControlDisabledMaxHeightRatio: heightPercentage,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(10.0),
            topRight: Radius.circular(10.0),
          ),
        ),
        builder: (context) {
          return Stack(
            children: [
              DraggableScrollableSheet(
                expand: false,
                snap: true,
                snapSizes: [heightPercentage],
                initialChildSize: heightPercentage,
                minChildSize: .2,
                // no way to get SafeArea consistently so go to 95%
                // don't want handle to get hidden behind state bar
                maxChildSize: .95,
                shouldCloseOnMinExtent: true,
                builder: (context, scrollController) => SingleChildScrollView(
                  controller: scrollController,
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 400),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 0.0,
                          horizontal: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Text(
                              set.title1,
                              style: Theme.of(context).textTheme.headlineSmall,
                              textAlign: .center,
                            ),
                            if (set.introTitle1 != null)
                              Text(
                                set.introTitle1!,
                                style: Theme.of(context).textTheme.titleMedium,
                                textAlign: .center,
                              ),
                            Divider(indent: 40, endIndent: 40),
                            Text.rich(
                              TextSpan(
                                children: UsfmComposer.composeFromText(
                                  set.introText1!,
                                  textDirection: set.direction1,
                                  baseStyle: set.direction1 == .ltr
                                      ? Theme.of(context).textTheme.bodyLarge!
                                      : GoogleFonts.harmattan(
                                          textStyle: Theme.of(context)
                                              .textTheme
                                              .bodyLarge!
                                              .copyWith(
                                                fontSize:
                                                    Theme.of(context)
                                                        .textTheme
                                                        .bodyLarge!
                                                        .fontSize! *
                                                    1.5,
                                              ),
                                        ),
                                ),
                              ),
                              textDirection: set.direction1,
                            ),
                            SizedBox(height: 12),
                            if (set.introText2 != null) Divider(thickness: 2),
                            if (set.introText2 != null)
                              Text(
                                set.title2!,
                                style: GoogleFonts.harmattan(
                                  textStyle: Theme.of(context)
                                      .textTheme
                                      .headlineSmall!
                                      .copyWith(
                                        fontSize:
                                            Theme.of(context)
                                                .textTheme
                                                .headlineSmall!
                                                .fontSize! *
                                            1.5,
                                      ),
                                ),
                                textAlign: .center,
                              ),
                            if (set.introTitle2 != null)
                              Text(
                                set.introTitle2!,
                                style: GoogleFonts.harmattan(
                                  textStyle: Theme.of(context)
                                      .textTheme
                                      .titleMedium!
                                      .copyWith(
                                        fontSize:
                                            Theme.of(context)
                                                .textTheme
                                                .titleMedium!
                                                .fontSize! *
                                            1.5,
                                      ),
                                ),
                                textAlign: .center,
                              ),
                            if (set.introText2 != null)
                              Divider(indent: 40, endIndent: 40),
                            if (set.introText2 != null)
                              Text.rich(
                                TextSpan(
                                  children: UsfmComposer.composeFromText(
                                    set.introText2!,
                                    textDirection: set.direction2!,
                                    baseStyle: set.direction2 == .ltr
                                        ? Theme.of(context).textTheme.bodyLarge!
                                        : GoogleFonts.harmattan(
                                            textStyle: Theme.of(context)
                                                .textTheme
                                                .bodyLarge!
                                                .copyWith(
                                                  fontSize:
                                                      Theme.of(context)
                                                          .textTheme
                                                          .bodyLarge!
                                                          .fontSize! *
                                                      1.5,
                                                ),
                                          ),
                                  ),
                                ),
                                textDirection: set.direction2,
                              ),

                            const SizedBox(height: 100),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (set.introAudio != null)
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: AudioPlayButton(
                    isFab: true,
                    mediaId: set.title1,
                    audioUrl:
                        '${setProvider.base}/c/${set.assetFolder}/${set.introAudio}',
                    title: set.title1,
                    album: set.title1,
                    artUrl: img(),
                  ),
                ),
            ],
          );
        },
      ).whenComplete(() {
        audioManager.pauseIfCurrent(set.title1);
      });
    }

    bool hasIntro = set?.introText1 != null && set?.introText1 != '';
    String? oneLineTitle = set?.title1.replaceAll('\u2028', '');
    oneLineTitle = oneLineTitle?.replaceAll('\u000B', '');

    // ignore: unused_element
    void printUnicode(String text) {
      for (final rune in text.runes) {
        final char = String.fromCharCode(rune);
        final hex = rune.toRadixString(16).toUpperCase().padLeft(4, '0');

        debugPrint('$char : U+$hex');
      }
    }

    // printUnicode(set.title1);
    // printUnicode(oneLineTitle);

    final colorScheme = Theme.of(context).colorScheme;
    final themeManager = context.watch<ThemeManager>();
    final shareData = [
      ShareAppData(
        label: 'Ay Kàrt',
        shareApp: ShareApp.site,
        link: 'https://kaddugyalla.com/kart',
        icon: Icons.web,
      ),
    ];

    return MenuAnchor(
      style: MenuStyle(
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),

      menuChildren: [
        Column(
          children: [
            MenuItemButton(
              leadingIcon: Icon(Icons.format_size),
              onPressed: () {},
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Text(
                    'Taille de la police : ',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.text_decrease),
                    onPressed: () {
                      context.read<AppSettings>().decreaseText();
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.restore),
                    onPressed: () {
                      context.read<AppSettings>().resetText();
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.text_increase),
                    onPressed: () {
                      context.read<AppSettings>().increaseText();
                    },
                  ),
                ],
              ),
            ),
            MenuItemButton(
              leadingIcon: Icon(Icons.speed),
              onPressed: () {},
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Text(
                    'Vitesse de lecture : ',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.arrow_downward),
                    onPressed: () {
                      context.read<AudioManager>().decreaseSpeed();
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.restore),
                    onPressed: () {
                      context.read<AudioManager>().resetSpeed();
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: () {
                      context.read<AudioManager>().increaseSpeed();
                    },
                  ),
                ],
              ),
            ),

            MenuItemButton(
              leadingIcon: Icon(Icons.settings_brightness),
              onPressed: () {},
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  side: BorderSide(color: colorScheme.surfaceContainerHighest),
                  // shape: RoundedRectangleBorder(
                  //   borderRadius: BorderRadius.circular(12),
                  // ),
                  // backgroundColor: colorScheme.surfaceContainerLow,
                  // selectedBackgroundColor: colorScheme.secondaryContainer
                  //     .withValues(alpha: 0.75),
                  // foregroundColor: colorScheme.onSurfaceVariant,
                  // selectedForegroundColor: colorScheme.onSecondaryContainer,
                ),
                segments: const [
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto),
                    label: Text('Auto'),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode),
                    label: Text('Clair'),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode),
                    label: Text('Sombre'),
                  ),
                ],
                selected: {themeManager.themeMode},
                onSelectionChanged: (selection) {
                  themeManager.setThemeMode(selection.first);
                },
              ),
            ),
          ],
        ),
        if (hasIntro) Divider(),
        if (hasIntro)
          MenuItemButton(
            leadingIcon: const Icon(Icons.question_mark),
            onPressed: () => showSetInfoPopup(context, set!),
            child: Column(
              mainAxisAlignment: .center,
              crossAxisAlignment: .start,
              children: [
                Text('À propos de:'),
                Text(
                  oneLineTitle!,
                  style: TextStyle(fontStyle: FontStyle.italic),
                ),
              ],
            ),
            // Text.rich(
            //   TextSpan(
            //     style: Theme.of(context).textTheme.labelLarge,
            //     children: [
            //       TextSpan(text: 'À propos de: \n'),
            //       TextSpan(
            //         text: set.title1,
            //         style: TextStyle(fontStyle: FontStyle.italic),
            //       ),
            //     ],

            //   ),
            // ),
          ),
        const Divider(height: 6),

        MenuItemButton(
          leadingIcon: const Icon(Icons.info_outline),
          onPressed: () => _showAboutPopup(context),
          child: const Text('À propos de l\'appli'),
        ),
        const Divider(height: 6),
        MenuItemButton(
          leadingIcon: const Icon(Icons.share),
          onPressed: () =>
              showQrShare(context, shareData, 'Ay Kàrt', heightPercentage: .8),
          child: const Text('Partager'),
        ),
      ],
      builder: (context, controller, child) {
        return IconButton(
          onPressed: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
          icon: const Icon(Icons.more_vert),
        );
      },
    );
  }
}
