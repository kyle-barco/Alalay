import 'package:alalay/models/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('theme mode round-trips through the database map', () {
    for (final mode in AppThemeMode.values) {
      final map = AppSettings(themeMode: mode).toMap();
      expect(map['theme_mode'], mode.dbValue);
      expect(AppSettings.fromMap(map).themeMode, mode);
    }
  });

  test('a missing or unknown theme mode follows the phone', () {
    final map = const AppSettings().toMap()..remove('theme_mode');
    expect(AppSettings.fromMap(map).themeMode, AppThemeMode.system);
    map['theme_mode'] = 'sepia';
    expect(AppSettings.fromMap(map).themeMode, AppThemeMode.system);
  });

  test('copyWith changes only the theme mode', () {
    const base = AppSettings(textSize: 1.4);
    final next = base.copyWith(themeMode: AppThemeMode.dark);
    expect(next.themeMode, AppThemeMode.dark);
    expect(next.textSize, 1.4);
  });
}
