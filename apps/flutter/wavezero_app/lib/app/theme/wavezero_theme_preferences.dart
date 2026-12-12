import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:shared_preferences/shared_preferences.dart';

import 'wavezero_theme.dart';

class WzThemePreferences {
  const WzThemePreferences();

  Future<WzThemeConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    final restored = WzThemeConfig.fromPrefs(prefs);
    const preview = bool.fromEnvironment('WAVEZERO_198X_PREVIEW') && !kReleaseMode;
    if (preview && !prefs.containsKey(WzThemeConfig.themePreferenceKey)) {
      return restored.copyWith(themePreset: WzThemePreset.analog198x);
    }
    return restored;
  }

  Future<void> save(WzThemeConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      WzThemeConfig.themePreferenceKey,
      config.themePreset.name,
    );
    await prefs.setString(
      WzThemeConfig.accentPreferenceKey,
      config.accentPreset.name,
    );
    await prefs.setBool(
      WzThemeConfig.finishPreferenceKey,
      config.graphiteControls,
    );
  }
}
