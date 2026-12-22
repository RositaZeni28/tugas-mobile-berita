import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan pengaturan tampilan (mode terang/gelap).
/// Nilainya disimpan ke penyimpanan perangkat sehingga tidak hilang saat aplikasi ditutup.
class AppSettings extends ChangeNotifier {
  static const _themeKey = 'theme_mode';

  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  /// Dipanggil sekali saat aplikasi dibuka, sebelum tampilan dibangun.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey);
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );
  }

  /// Mengubah mode, memberi tahu semua pendengar, lalu menyimpannya.
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }
}

/// Satu-satunya instance yang dipakai di seluruh aplikasi.
final settings = AppSettings();
