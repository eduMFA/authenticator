import 'package:easy_dynamic_theme/easy_dynamic_theme.dart';
import 'package:edumfa_authenticator/generated/l10n.dart';
import 'package:material_ui/material_ui.dart';

extension AppThemeMode on BuildContext {
  ThemeMode get themeMode => switch (EasyDynamicTheme.of(this).themeMode?.name) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

extension ThemeExtension on ThemeMode {

  String getName(BuildContext context) {
    switch (this) {
      case ThemeMode.system:
        return S.of(context).autoTheme;
      case ThemeMode.light:
        return S.of(context).lightTheme;
      case ThemeMode.dark:
        return S.of(context).darkTheme;
    }
  }
}
