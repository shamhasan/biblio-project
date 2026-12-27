import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_typography.dart';

/// Wrapper untuk membaca dan menyimpan preferensi pengguna ke `SharedPreferences`
/// sesuai kontrak di `@docs/DATA_MODEL.md`:
/// - `gas_web_app_url`: String (default [ApiConstants.defaultGasWebAppUrl])
/// - `theme_mode`: String (`"light"` atau `"dark"`, default `"light"`)
/// - `font_family`: String (`"sans"` atau `"serif"`, default `"sans"`)
class AppPreferences {
  const AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const String keyGasEndpointUrl = 'biblio_gas_endpoint_url';
  static const String keyGasWebAppUrl = keyGasEndpointUrl;
  static const String keyUserName = 'biblio_user_name';
  static const String keyThemeMode = 'theme_mode';
  static const String keyFontFamily = 'font_family';

  static final RegExp _gasUrlRegex = RegExp(
    r'^https:\/\/script\.google\.com\/macros\/s\/[^\/\s]+\/exec(?:\?.*)?$',
  );

  static bool isValidGasEndpoint(String url) {
    return _gasUrlRegex.hasMatch(url.trim());
  }

  String readUserName() {
    return (_prefs.getString(keyUserName) ?? '').trim();
  }

  Future<void> saveUserName(String name) async {
    await _prefs.setString(keyUserName, name.trim());
  }

  String readEndpoint() {
    return (_prefs.getString(keyGasEndpointUrl) ?? '').trim();
  }

  Future<void> saveEndpoint(String url) async {
    await _prefs.setString(keyGasEndpointUrl, url.trim());
  }

  Future<void> clearEndpoint() async {
    await _prefs.remove(keyGasEndpointUrl);
  }

  String getGasWebAppUrl() => readEndpoint();

  Future<void> setGasWebAppUrl(String url) => saveEndpoint(url);

  ThemeMode getThemeMode() {
    final raw = _prefs.getString(keyThemeMode);
    if (raw == 'dark') {
      return ThemeMode.dark;
    }
    if (raw == 'light') {
      return ThemeMode.light;
    }
    return ThemeMode.system;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final String value;
    switch (mode) {
      case ThemeMode.dark:
        value = 'dark';
      case ThemeMode.light:
        value = 'light';
      case ThemeMode.system:
        value = 'system';
    }
    await _prefs.setString(keyThemeMode, value);
  }

  AppFontFamily getFontFamily() {
    final raw = _prefs.getString(keyFontFamily);
    return AppFontFamily.fromStorageKey(raw);
  }

  Future<void> setFontFamily(AppFontFamily fontFamily) async {
    await _prefs.setString(keyFontFamily, fontFamily.storageKey);
  }
}
