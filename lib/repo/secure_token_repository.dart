// ignore_for_file: constant_identifier_names

/*
  This file is part of eduMFA Authenticator. eduMFA Authenticator is a fork of privacyIDEA Authenticator.
  Copyright (c) 2024 eduMFA Project-Team

  Previous authors by privacyIDEA project:
  Timo Sturm <timo.sturm@netknights.it>
  Frank Merkel <frank.merkel@netknights.it>

  Copyright (c) 2017-2023 NetKnights GmbH

  Licensed under the Apache License, Version 2.0 (the 'License');
  you may not use this file except in compliance with the License.
  You may obtain a copy of the License at

  http://www.apache.org/licenses/LICENSE-2.0

  Unless required by applicable law or agreed to in writing, software
  distributed under the License is distributed on an 'AS IS' BASIS,
  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
  See the License for the specific language governing permissions and
  limitations under the License.
*/

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mutex/mutex.dart';
import 'package:edumfa_authenticator/interfaces/repo/token_repository.dart';
import 'package:edumfa_authenticator/model/tokens/token.dart';
import 'package:edumfa_authenticator/utils/logger.dart';
import 'package:edumfa_authenticator/utils/view_utils.dart';

// TODO How to test the behavior of this class?
class SecureTokenRepository implements TokenRepository {
  const SecureTokenRepository();

  // Use this to lock critical sections of code.
  static final Mutex _m = Mutex();

  /// Function [f] is executed, protected by Mutex [_m].
  /// That means, that calls of this method will always be executed serial.
  static Future<T> protect<T>(Future<T> Function() f) => _m.protect(f);

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    // v10 can migrate legacy Android ciphers; v11 cannot read them at all.
    // Keep the existing namespace and preserve data if migration fails.
    aOptions: AndroidOptions(resetOnError: false, migrateOnAlgorithmChange: true, migrateWithBackup: true),
  );

  static const String _GLOBAL_PREFIX = 'app_v3_';
  static const _iosWrites = MethodChannel('io.edumfa.authenticator/token_storage');

  static Future<void> _write(String key, String value) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      // The plugin's update/delete/add fallback can lose the old value while locked.
      // This channel updates or adds, but never deletes an existing Keychain item.
      await _iosWrites.invokeMethod<void>('write', {'key': key, 'value': value});
    } else {
      await _storage.write(key: key, value: value);
    }
  }

  // ###########################################################################
  // TOKENS
  // ###########################################################################

  /// Saves [token]s securely on the device, if [token] already exists
  /// in the storage the existing value is overwritten.
  /// Returns all tokens that could not be saved.
  @override
  Future<List<Token>> saveOrReplaceTokens(List<Token> tokens) async {
    final failedTokens = <Token>[];
    for (var element in tokens) {
      if (!await _saveOrReplaceToken(element)) {
        failedTokens.add(element);
      }
    }
    if (failedTokens.isNotEmpty) {
      Logger.warning('Could not save all tokens to secure storage', name: 'storage_utils.dart#saveOrReplaceTokens', stackTrace: StackTrace.current);
    } else {
      Logger.info('Saved all (${tokens.length}) tokens to secure storage');
    }
    return failedTokens;
  }

  Future<bool> _saveOrReplaceToken(Token token) async {
    try {
      await _write(_GLOBAL_PREFIX + token.id, jsonEncode(token));
    } catch (e) {
      // Do not log token JSON, keys, or platform exception details containing values.
      Logger.warning(
        'Token write failed (${e.runtimeType}${e is PlatformException ? ', ${e.code}' : ''}).',
        name: 'secure_token_repository.dart#saveOrReplaceToken',
        verbose: true,
      );
      return false;
    }
    return true;
  }

  /// Returns a list of all tokens that are saved in the secure storage of
  /// this device.
  @override
  Future<List<Token>> loadTokens() async {
    late Map<String, String> keyValueMap;
    try {
      // The v10 native reader migrates legacy encryption before returning data.
      keyValueMap = await _storage.readAll();
    } on PlatformException catch (e, s) {
      Logger.warning(
        'Token storage could not be read (${e.code}; ${_storageFailureReason(e)}). '
        'Automatic reset is disabled; no reset was requested.',
        name: 'secure_token_repository.dart#loadTokens',
        stackTrace: s,
        verbose: true,
      );
      showMessage(
        message: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? 'Tokens could not be loaded. Retry or contact support. Do not reset app data.'
            : 'Tokens could not be loaded. Unlock your device and retry.',
      );
      rethrow;
    }

    List<Token> tokenList = [];

    for (final entry in keyValueMap.entries) {
      if (!entry.key.startsWith(_GLOBAL_PREFIX) || entry.key == _CURRENT_APP_TOKEN_KEY || entry.key == _NEW_APP_TOKEN_KEY) {
        continue;
      }
      try {
        final serializedToken = jsonDecode(entry.value) as Map<String, dynamic>;
        serializedToken['issuer'] ??= '';
        serializedToken['label'] ??= '';
        tokenList.add(Token.fromJson(serializedToken));
      } catch (e) {
        // Preserve unreadable records for recovery and keep loading healthy tokens.
        Logger.warning(
          'Skipping an unreadable token record (${e.runtimeType}); stored data was preserved.',
          name: 'secure_token_repository.dart#loadTokens',
          verbose: true,
        );
      }
    }

    //Logger.info('Loaded ${tokenList.length} tokens from secure storage');
    return tokenList;
  }

  @override
  Future<List<Token>> deleteTokens(List<Token> tokens) async {
    final failedTokens = <Token>[];
    for (var element in tokens) {
      if (!await _deleteToken(element)) {
        failedTokens.add(element);
      }
    }
    if (failedTokens.isNotEmpty) {
      Logger.warning(
        'Could not delete all tokens from secure storage',
        name: 'storage_utils.dart#deleteTokens',
        error: 'Failed token count: ${failedTokens.length}',
        stackTrace: StackTrace.current,
      );
    }
    return failedTokens;
  }

  /// Deletes the saved json of [token] from the secure storage.
  Future<bool> _deleteToken(Token token) async {
    try {
      await _storage.delete(key: _GLOBAL_PREFIX + token.id);
    } catch (e, s) {
      Logger.warning('Could not delete token from secure storage', name: 'storage_utils.dart#deleteToken', error: e, stackTrace: s);
      return false;
    }
    Logger.info('Token deleted from secure storage');
    return true;
  }

  // ###########################################################################
  // FIREBASE CONFIG
  // ###########################################################################

  static const _CURRENT_APP_TOKEN_KEY = '${_GLOBAL_PREFIX}CURRENT_APP_TOKEN';

  static Future<void> setCurrentFirebaseToken(String str) => _write(_CURRENT_APP_TOKEN_KEY, str);

  static Future<String?> getCurrentFirebaseToken() async => _storage.read(key: _CURRENT_APP_TOKEN_KEY);

  static const _NEW_APP_TOKEN_KEY = '${_GLOBAL_PREFIX}NEW_APP_TOKEN';

  // This is used for checking if the token was updated.
  static Future<void> setNewFirebaseToken(String str) => _write(_NEW_APP_TOKEN_KEY, str);

  static Future<String?> getNewFirebaseToken() async => _storage.read(key: _NEW_APP_TOKEN_KEY);
}

// Only log fixed categories: native exception details may contain stored values.
String _storageFailureReason(PlatformException error) {
  final diagnostic = '${error.message} ${error.details}'.toLowerCase();
  for (final reason in [
    'keypermanentlyinvalidatedexception',
    'unrecoverablekeyexception',
    'aeadbadtagexception',
    'badpaddingexception',
    'invalidkeyexception',
    'migration failed',
    'failed to migrate',
  ]) {
    if (diagnostic.contains(reason)) return reason;
  }
  return 'unclassified storage failure';
}
