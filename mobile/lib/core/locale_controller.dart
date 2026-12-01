import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleController {
  LocaleController._();
  static final LocaleController instance = LocaleController._();

  static const _key = 'app_locale';
  static const supportedLocales = [Locale('id'), Locale('en')];

  final ValueNotifier<Locale> locale = ValueNotifier(const Locale('id'));
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_key);
    if (code == 'en') {
      locale.value = const Locale('en');
    } else {
      locale.value = const Locale('id');
    }
    _loaded = true;
  }

  Future<void> setLocale(Locale next) async {
    if (!supportedLocales.contains(Locale(next.languageCode))) return;
    locale.value = Locale(next.languageCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, next.languageCode);
  }

  Future<void> toggle(String code) => setLocale(Locale(code));
}
