import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class ThemeAsyncNotifier extends AsyncNotifier<ThemeMode> {
  final userDetails = GetStorage();
  @override
  Future<ThemeMode> build() async {
    return userDetails.read("isLight") == null
        ? ThemeMode.dark
        : userDetails.read("isLight") == true
        ? ThemeMode.light
        : ThemeMode.dark;
  }

  Future<void> toggleTheme() async {
    final current = state.value ?? ThemeMode.dark;
    final isBecomingLight = current == ThemeMode.dark;
    await userDetails.write("isLight", isBecomingLight);
    state = AsyncData(isBecomingLight ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> setLight() async {
    await userDetails.write("isLight", true);
    state = const AsyncData(ThemeMode.light);
  }

  Future<void> setDark() async {
    await userDetails.write("isLight", false);
    state = const AsyncData(ThemeMode.dark);
  }

  Future<void> reset() async {
    await userDetails.write("isLight", false);
    state = const AsyncData(ThemeMode.dark);
  }
}

final themeProvider = AsyncNotifierProvider<ThemeAsyncNotifier, ThemeMode>(
  ThemeAsyncNotifier.new,
);
