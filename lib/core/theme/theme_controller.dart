import 'package:flutter/foundation.dart';
import '../../data/services/app_storage_service.dart';
import 'app_theme_mode.dart';

/// App-wide theme mode, persisted via [AppStorageService] (`vdd:theme`).
/// [AppColors]'s neutral tokens read from [ThemeController.instance.mode]
/// through [ValueListenable], so anything that listens (see `app.dart`)
/// re-renders when the mode changes.
class ThemeController extends ValueNotifier<AppThemeMode> {
  ThemeController._() : super(AppThemeMode.light);

  static final ThemeController instance = ThemeController._();

  final _storage = AppStorageService();

  Future<void> load() async {
    final mode = await _storage.getThemeMode();
    value = mode;
  }

  Future<void> setMode(AppThemeMode mode) async {
    value = mode;
    await _storage.setThemeMode(mode);
  }
}
