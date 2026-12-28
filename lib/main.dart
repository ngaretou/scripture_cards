import 'dart:ui';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:scripture_cards/services/app_settings.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'models/scripture_sets.dart';
import 'services/audio_manager.dart';
import 'services/theme_manager.dart';
import 'widgets/scripture_set_screen.dart';
import 'widgets/app_bar.dart';

late Box userPrefsBox;

void main() async {
  //This is to preserve the splash screen til loading is done
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await JustAudioBackground.init(
    androidNotificationChannelId: 'llc.foundational.kart',
    androidNotificationChannelName: 'ay_kart',
    // androidNotificationOngoing: true,
    // androidStopForegroundOnPause: true,
    // This androidNotificationIcon must be protected from R8 by android/app/src/main/res/raw/keep.xml
    // no file extension, e.g. .png here!
    // androidNotificationIcon: "drawable/ic_stat_name",
    // create with https://romannurik.github.io/AndroidAssetStudio/index.html
  );

  // SystemUiMode.edgeToEdge mandatory/default/unchangeable on Android
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  if (kIsWeb) {
    await Hive.initFlutter();
  } else {
    await Hive.initFlutter((await getApplicationSupportDirectory()).path);
  }
  try {
    userPrefsBox = await Hive.openBox('userPrefs');
  } catch (e) {
    debugPrint('error opening userPrefs');
  }

  final themeManager = ThemeManager();
  final appSettings = AppSettings();
  final audioManager = AudioManager();

  try {
    await themeManager.init();
    await appSettings.init();
    await audioManager.init();
  } catch (e) {
    debugPrint(
      'error initializing themeManager or appSettings or audioManager',
    );
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (ctx) => ScriptureSet()),
        ChangeNotifierProvider.value(value: audioManager),
        ChangeNotifierProvider.value(value: themeManager),
        ChangeNotifierProvider.value(value: appSettings),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeManager>().themeMode;
    return MaterialApp(
      builder: (context, child) {
        final settings = context.watch<AppSettings>();

        return MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(settings.textScale)),
          child: child!,
        );
      },
      scrollBehavior: MyCustomScrollBehavior(),

      // title: 'Hero Carousel Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
        textTheme: GoogleFonts.robotoTextTheme(),
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: themeMode,
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final Uri? initialUri;
  final Uri? baseUri;
  final http.Client? httpClient;

  const HomeScreen({super.key, this.initialUri, this.baseUri, this.httpClient});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<void> _dataInit;
  ScriptureSet? _selectedSet;

  @override
  void initState() {
    _dataInit = _initData();
    super.initState();
  }

  Future<void> _initData() async {
    final setProvider = Provider.of<ScriptureSet>(context, listen: false);
    await setProvider.initialiseScriptureSets(
      client: widget.httpClient,
      baseUri:
          widget.baseUri ??
          (kIsWeb ? null : Uri.parse('https://kaddugyalla.com/kart/')),
    );

    final sets = setProvider.sets;
    if (sets.length == 1) {
      _selectedSet = sets.first;
    } else if (sets.length > 1) {
      final requestedKey = ScriptureSet.parseRequestedSetKey(
        widget.initialUri ?? Uri.base,
      );
      _selectedSet = setProvider.findSetByKey(requestedKey);
      if (_selectedSet != null) {
        setProvider.setCurrentSet(_selectedSet!);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final setProvider = Provider.of<ScriptureSet>(context, listen: false);
    FlutterNativeSplash.remove();
    return Scaffold(
      body: FutureBuilder(
        future: _dataInit,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else {
            final sets = setProvider.sets;
            if (sets.isEmpty) {
              return const Center(child: Text('No scripture sets found.'));
            }
            // If there's only one set or a specific set was requested, show it.
            if (_selectedSet != null) {
              return ScriptureSetScreen(
                set: _selectedSet!,
                onHomePressed: sets.length > 1
                    ? () => setState(() => _selectedSet = null)
                    : null,
              );
            }

            setProvider.setCurrentSet(null);

            return SetScaffold(
              sliver: false,
              child: CarouselView.weighted(
                scrollDirection: Axis.vertical,
                flexWeights: sets.length == 1 ? const [1] : const [1, 3, 3, 1],
                itemSnapping: true,
                onTap: (index) {
                  final set = sets[index];
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ScriptureSetScreen(
                        set: set,
                        onHomePressed: sets.length > 1
                            ? () => Navigator.of(context).pop()
                            : null,
                      ),
                    ),
                  );
                },
                children: sets.map((set) {
                  return SetCard(set: set);
                }).toList(),
              ),
            );
          }
        },
      ),
    );
  }
}

class SetCard extends StatelessWidget {
  final ScriptureSet set;
  const SetCard({required this.set, super.key});

  @override
  Widget build(BuildContext context) {
    Brightness currentBrightness = Theme.of(context).brightness;
    ScriptureSet setProvider = Provider.of<ScriptureSet>(
      context,
      listen: false,
    );
    String? setImg = set.img != null
        ? '${setProvider.base}c/${set.assetFolder}/${set.img}'
        : set.cards.first.img != null
        ? '${setProvider.base}c/${set.assetFolder}/${set.cards.first.img}'
        : null;

    debugPrint('setImg in main.dart: $setImg');

    return Material(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (setImg != null)
              Image.network(
                setImg,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Image.network(
                    'https://picsum.photos/id/${Random(int.parse(set.id)).nextInt(1000)}/400/600',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(color: randomColor(set.id));
                    },
                  );
                },
              ),

            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: currentBrightness == Brightness.dark
                      ? [Colors.black54, Colors.black26]
                      : [Colors.black38, Colors.white70],
                ),
              ),
            ),

            Positioned(
              left: 24,
              right: 24,
              top: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: .start,
                children: [
                  Text(
                    set.title1
                        .replaceAll('\u2028', '')
                        .replaceAll('\u000B', ''),
                    style: set.title1TextStyle()!.copyWith(
                      fontSize: set.direction1 == TextDirection.ltr ? 20 : 30,
                      // color: Colors.white,
                      fontWeight: .bold,
                    ),
                    textDirection: set.direction1,
                  ),
                  if (set.title2 != null)
                    Text(
                      set.title2!
                          .replaceAll('\u2028', '')
                          .replaceAll('\u000B', ''),
                      style: set.title2TextStyle()!.copyWith(
                        fontSize: set.direction2 == TextDirection.ltr ? 20 : 30,
                        // color: Colors.white,
                        fontWeight: .bold,
                      ),
                      textDirection: set.direction2,
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MyCustomScrollBehavior extends ScrollBehavior {
  // Override behavior methods and getters like dragDevices
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    // etc.
  };
  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child; // No scrollbar
  }
}

Color randomColor(String seed) =>
    Color((Random(seed.hashCode).nextDouble() * 0xFFFFFF).toInt())
        .withAlpha(255);
