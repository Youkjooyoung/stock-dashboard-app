import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 기기에만 저장하는 화면 설정(웹 TweaksPanel의 테마·상승색과 같다).
final themeMode = ValueNotifier(ThemeMode.system);
final upGreen = ValueNotifier(false);

final _prefs = SharedPreferencesAsync();

Future<void> loadSettings() async {
  final mode = await _prefs.getString('themeMode');
  themeMode.value = ThemeMode.values.where((m) => m.name == mode).firstOrNull ?? ThemeMode.system;
  upGreen.value = await _prefs.getBool('upGreen') ?? false;
}

Future<void> setThemeMode(ThemeMode m) async {
  themeMode.value = m;
  await _prefs.setString('themeMode', m.name);
}

Future<void> setUpGreen(bool v) async {
  upGreen.value = v;
  await _prefs.setBool('upGreen', v);
}
