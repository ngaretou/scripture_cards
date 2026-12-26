import 'package:material_ui/material_ui.dart';

import '../main.dart';

class AppSettings extends ChangeNotifier {
  double textScale = 1.0;

  Future<void> init() async {
    final value = userPrefsBox.get('textScale')?.toDouble() ?? 1.0;
    textScale = value;
  }

  void increaseText() {
    textScale = (textScale + 0.1).clamp(0.8, 1.5);
    userPrefsBox.put('textScale', textScale);
    notifyListeners();
  }

  void decreaseText() {
    textScale = (textScale - 0.1).clamp(0.8, 1.5);
    userPrefsBox.put('textScale', textScale);
    notifyListeners();
  }

  void resetText() {
    textScale = 1;
    userPrefsBox.put('textScale', textScale);
    notifyListeners();
  }
}
