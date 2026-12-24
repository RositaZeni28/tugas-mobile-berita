import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan pengaturan tampilan (mode terang/gelap & ukuran font bacaan).
/// Nilainya disimpan ke penyimpanan perangkat sehingga tidak hilang saat aplikasi ditutup.
class AppSettings extends ChangeNotifier {
  static const _themeKey = 'theme_mode';
  static const _fontKey = 'article_font_size';

  ThemeMode _themeMode = ThemeMode.system;
  String _fontSize = 'normal'; // 'small' | 'normal' | 'large'

  ThemeMode get themeMode => _themeMode;
  String get fontSize => _fontSize;

  double get fontScale {
    switch (_fontSize) {
      case 'small':
        return 0.88;
      case 'large':
        return 1.18;
      default:
        return 1.0;
    }
  }

  /// Dipanggil sekali saat aplikasi dibuka, sebelum tampilan dibangun.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey);
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );
    final savedFont = prefs.getString(_fontKey);
    if (savedFont == 'small' || savedFont == 'normal' || savedFont == 'large') {
      _fontSize = savedFont!;
    }
  }

  /// Mengubah mode tema, memberi tahu semua pendengar, lalu menyimpannya.
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  /// Mengubah skala ukuran font artikel dan menyimpannya ke perangkat.
  Future<void> setFontSize(String size) async {
    if (size != 'small' && size != 'normal' && size != 'large') return;
    _fontSize = size;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fontKey, size);
  }
}

/// Satu-satunya instance yang dipakai di seluruh aplikasi.
final settings = AppSettings();
