# edumfa-authenticator
Authenticator App for eduMFA Authentication Server

The edumfa-authenticator is the official eduMFA's PUSH authentication companion.

The App is to be used with [eduMFA](https://github.com/edumfa/edumfa), and runs on both Android and iOS.
The edumfa-authenticator can also be configured to support PUSH authentication without Firebase.

The App is a fork of [pi-authenticator](https://github.com/privacyidea/pi-authenticator) with most features removed to ease usability.

# Development

Use Flutter 3.47.7 (bundled Dart 3.13.5). The Flutter version in `pubspec.yaml` also selects the SDK used by CI. Run `flutter pub get` after installing this version.

We use the [Flutter](https://flutter.dev/) framework for developing our application. This enables us to use a single code base for both Android and iOS, for development itself we use [Android Studio](https://developer.android.com/studio) with the official [Flutter plugin](https://github.com/flutter/flutter-intellij).

The app can be build for android by running `flutter build apk [--release | --debug]` at the root of the project, for building the iOS version the command is `flutter build ipa`. Building for iOS requires to run this on an Apple device.
For testing purposes the application can be run in release mode by running `flutter run --release`.

For serializing the model of this application (i.e., the tokens) we use generated files. If the model was changed, run the script `update_serialization.sh` to update the generated files.

## Secure storage upgrades

The app pins `flutter_secure_storage` to 10.3.4 so Android users can upgrade directly from 6.0.1 (storage v9) or 6.0.2 (storage v11). Version 10 retains the legacy RSA/PKCS1 and AES/CBC ciphers and migrates them to RSA/OAEP and AES/GCM on first storage access. Keep this compatibility reader available: users can skip app releases, so an intermediate release alone cannot guarantee migration. Do not upgrade to storage v11 without a legacy recovery path.

Android migration is enabled with encrypted backups (`migrateWithBackup: true`) and automatic resets disabled (`resetOnError: false`). The application ID, signing identity, default storage namespace, and key prefix must stay the same. The iOS native writer continues to update Keychain items without deleting them first. Load failures propagate without replacing the token state with an empty list or offering a storage reset. Logs include fixed failure categories without native details or token values.

Before publishing, verify in-place upgrades on an Android device using the same signing key:

1. Install 6.0.1, add test tokens, and fully close the app.
2. Install this compatibility update without uninstalling or clearing data. Open it and verify all tokens, then close and reopen it again.
3. Repeat with 6.0.1 followed by 6.0.2, trigger the reported upgrade failure without resetting storage, and then install this update. Verify recovery and persistence.
4. Check an existing migrated v10/v11 installation and a fresh installation as well.

The compatibility update must have a higher Android version code than the installed app. Recovery requires the original encrypted records and encryption keys; this cannot restore data already deleted by a reset, uninstall, or lost keys. Flutter unit tests mock the native channel and do not verify on-device cryptographic migration.

# Tests

Tests are located under `test`. These can be run from within Android Studio, if the necessary plugins are installed or directly by running `flutter test` at the root of the project. For additional information please view the official [Flutter documentation](https://flutter.dev/docs/testing).

![Unit and widget tests](https://github.com/eduMFA/authenticator/actions/workflows/flutter.yml/badge.svg?branch=main)

# Contribution

If you want to contribute to this repository you can view the current todos under the issues tab. Ideas and pull requests are much welcome.

For setting up the development environment please visit the official [get started guide](https://flutter.dev/docs/get-started/install).

## Translations

If you want to help making this app more accessible for others you can translate this app into your native language.

Two files must be translated for this:

The first one is `lib/l10n/app_en.arb` that contains the (default) english translation. For translating the file to french for example, this file must be copied and the suffix must be changed accordingly:`app_fr.arb`. The file contains translations in the form:
```json
{
  "otpValueCopiedMessage": "Password \"{otpValue}\" copied to clipboard.",
  "@otpValueCopiedMessage": {
    "description": "Tells the user that the otp value was copied to the clipboard.",
    "type": "text",
    "placeholders": {
      "otpValue": {
        "example": "055374"
      }
    }
  }
}
```
where the part `Password \"{otpValue}\" copied to clipboard.` must be translated. Special signs such as `\"` and parameters such as `{otpValue}` must not be changed but can be rearranged to fit the translation.
