import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:scripture_cards/services/theme_manager.dart';
import 'package:scripture_cards/widgets/app_bar.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Scripture Cards',
      packageName: 'org.sim.pbs',
      version: '0.1.0',
      buildNumber: '42',
      buildSignature: '',
    );
  });

  Widget buildTestApp(ThemeManager themeManager) {
    return ChangeNotifierProvider<ThemeManager>.value(
      value: themeManager,
      child: MaterialApp(
        home: SetScaffold(
          child: const Center(child: Text('Body')),
        ),
      ),
    );
  }

  testWidgets('MenuAnchor toggles theme mode and opens About + Licenses', (
    tester,
  ) async {
    final themeManager = ThemeManager();
    await tester.pumpWidget(buildTestApp(themeManager));

    expect(themeManager.themeMode, ThemeMode.system);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    expect(find.text('System'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(themeManager.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(themeManager.themeMode, ThemeMode.light);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(themeManager.themeMode, ThemeMode.system);

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();

    expect(find.text('Scripture Cards'), findsOneWidget);
    expect(find.text('Version: 0.1.0'), findsOneWidget);
    expect(find.text('Build: 42'), findsOneWidget);
    expect(find.text('Package: org.sim.pbs'), findsOneWidget);

    await tester.tap(find.text('Licenses'));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
  });
}
