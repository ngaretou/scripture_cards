import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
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
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future _dataInit;

  @override
  void initState() {
    if (kIsWeb) {
      _dataInit = Provider.of<ScriptureSet>(
        context,
        listen: false,
      ).initialiseScriptureSets();
    } else {
      _dataInit = Provider.of<ScriptureSet>(context, listen: false)
          .initialiseScriptureSets(
            baseUri: Uri.parse('https://kaddugyalla.com/kart/'),
          );
    }

    super.initState();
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
            // If there's only one set, just show it.
            if (sets.length == 1) {
              return ScriptureSetScreen(set: sets[0]);
            }

            return CarouselView.weighted(
              scrollDirection: Axis.vertical,
              flexWeights: sets.length == 1 ? const [1] : const [1, 3, 3, 1],
              itemSnapping: true,
              onTap: (index) {
                final set = sets[index];
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ScriptureSetScreen(set: set),
                  ),
                );
              },
              children: sets.map((set) {
                return SetCard(set: set);
              }).toList(),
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
    return Material(
      color: Colors.red,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (set.img != null) Image.network(set.img!, fit: BoxFit.cover),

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
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    set.title1,
                    style: set.title1TextStyle(),
                    textDirection: set.direction1,
                  ),
                  if (set.title2 != null)
                    Text(
                      set.title2!,
                      style: set.title2TextStyle(),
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
