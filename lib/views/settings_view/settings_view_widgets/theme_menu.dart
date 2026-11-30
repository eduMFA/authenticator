import 'package:easy_dynamic_theme/easy_dynamic_theme.dart';
import 'package:edumfa_authenticator/extensions/theme_extension.dart';
import 'package:edumfa_authenticator/generated/l10n.dart';
import 'package:edumfa_authenticator/widgets/dialog_widgets/default_dialog.dart';
import 'package:material_ui/material_ui.dart';

class ThemeMenu extends StatelessWidget {
  const ThemeMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: DefaultDialog(
        scrollable: true,
        title: Text(S.of(context).theme),
        content: RadioGroup<ThemeMode>(
          groupValue: context.themeMode,
          onChanged: (themeMode) => _changeTheme(context, themeMode),
          child: Column(
            children: [
              RadioListTile(
                title: Text(
                  S.of(context).autoTheme,
                  style: TextTheme.of(context).titleMedium,
                ),
                value: ThemeMode.system,
                controlAffinity: ListTileControlAffinity.trailing,
                toggleable: true,
              ),
              RadioListTile(
                title: Text(
                  S.of(context).lightTheme,
                  style: TextTheme.of(context).titleMedium,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                ),
                value: ThemeMode.light,
                controlAffinity: ListTileControlAffinity.trailing,
                toggleable: true,
              ),
              RadioListTile(
                title: Text(
                  S.of(context).darkTheme,
                  style: TextTheme.of(context).titleMedium,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                ),
                value: ThemeMode.dark,
                controlAffinity: ListTileControlAffinity.trailing,
                toggleable: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _changeTheme(BuildContext context, ThemeMode? themeMode) {
    // We've enabled toggleable, to always get feedback when anything is clicked.
    // This allows better UX, so the user can select the option they already chose.
    // In such case, we just ignore the input and close the dialog.
    if (themeMode != null) {
      EasyDynamicTheme.of(context).changeTheme(
        dynamic: themeMode == ThemeMode.system,
        dark: themeMode == ThemeMode.dark,
      );
    }
    Navigator.pop(context);
  }
}
