import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

typedef Settings = ({ThemeMode theme, Locale? locale});

class SettingsCubit extends Cubit<Settings> {
  SettingsCubit(this.prefs, Locale? locale)
    : super((theme: ThemeMode.system, locale: locale));
  final SharedPreferencesAsync prefs;
  Future<void> restore() async {
    final saved = await prefs.getAll(allowList: {'language', 'dark'});
    if (isClosed) return;
    final lang = saved['language'];
    final dark = saved['dark'];
    emit((
      locale: lang is String && ['ru', 'kk', 'en'].contains(lang)
          ? Locale(lang)
          : state.locale,
      theme: dark is bool
          ? (dark ? ThemeMode.dark : ThemeMode.light)
          : state.theme,
    ));
  }

  Future<void> setDark(bool dark) async {
    emit((
      theme: dark ? ThemeMode.dark : ThemeMode.light,
      locale: state.locale,
    ));
    await prefs.setBool('dark', dark);
  }

  Future<void> language(String code) async {
    emit((theme: state.theme, locale: Locale(code)));
    await prefs.setString('language', code);
  }
}

abstract final class NovaTheme {
  static const lime = Color(0xffc1f65b);
  static const ink = Color(0xff171914);

  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors = ColorScheme.fromSeed(seedColor: lime, brightness: brightness)
        .copyWith(
          primary: dark ? lime : ink,
          onPrimary: dark ? ink : Colors.white,
          surface: dark ? const Color(0xff141514) : Colors.white,
          surfaceContainerLow: dark
              ? const Color(0xff252624)
              : const Color(0xfff4f5f3),
          onSurface: dark ? Colors.white : ink,
        );
    return ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      navigationBarTheme: NavigationBarThemeData(
        height: 69,
        elevation: 0,
        backgroundColor: colors.surface,
        indicatorColor: lime,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? ink
                : colors.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 46),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
    );
  }
}
