import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:scripture_cards/services/audio_manager.dart';

import '../models/scripture_sets.dart';
import '../services/app_settings.dart';
import '../services/theme_manager.dart';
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

  Future<void> _showSetInfoPopup(BuildContext context) async {
    // the check for whether or not the set is set or not occurs before we get here
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          content: SingleChildScrollView(
            child: ListBody(children: [Text('info'), Text('intro')]),
          ),

          actions: [
            ElevatedButton(onPressed: () {}, child: const Text('Licenses')),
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
    final setProvider = Provider.of<ScriptureSet>(context, listen: false);
    ScriptureSet? set = setProvider.currentSet!;
    bool hasIntro = set.introText1 != null && set.introText1 != '';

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
        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text(
                      'Taille de la police : ',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    // const Spacer(),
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
              Padding(
                padding: const EdgeInsets.only(bottom: 8, left: 8, right: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text(
                      'Vitesse de lecture : ',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    // const Spacer(),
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
              Padding(
                padding: const EdgeInsets.all(8),
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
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

          // padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        if (hasIntro)
          MenuItemButton(
            leadingIcon: const Icon(Icons.question_mark),
            onPressed: () => _showSetInfoPopup(context),
            child: Text.rich(
              TextSpan(
                style: Theme.of(context).textTheme.labelMedium,
                children: [
                  TextSpan(text: 'À propos de: '),
                  TextSpan(
                    text: set.title1,
                    style: TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ),
        const Divider(height: 6),
        MenuItemButton(
          leadingIcon: const Icon(Icons.share),
          onPressed: () => showQrShare(context, shareData, 'Ay Kàrt'),
          child: const Text('Partager'),
        ),
        const Divider(height: 6),
        MenuItemButton(
          leadingIcon: const Icon(Icons.info_outline),
          onPressed: () => _showAboutPopup(context),
          child: const Text('À propos'),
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
