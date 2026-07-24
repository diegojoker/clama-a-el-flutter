enum AppThemeMode {
  light,
  dark,
  sepia;

  static AppThemeMode fromStorageKey(String? key) {
    switch (key) {
      case 'dark':
        return AppThemeMode.dark;
      case 'sepia':
        return AppThemeMode.sepia;
      default:
        return AppThemeMode.light;
    }
  }

  String get storageKey => switch (this) {
        AppThemeMode.light => 'light',
        AppThemeMode.dark => 'dark',
        AppThemeMode.sepia => 'sepia',
      };

  String get label => switch (this) {
        AppThemeMode.light => 'Claro',
        AppThemeMode.dark => 'Oscuro',
        AppThemeMode.sepia => 'Sepia',
      };
}
