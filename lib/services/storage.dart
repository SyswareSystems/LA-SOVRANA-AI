import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Keeps data on the phone: the sign-in token in secure storage, everything else as small JSON files
/// (product list, favourites, basket, orders waiting for signal), so the app works without signal.
class Storage {
  static const _secure = FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));
  static Directory? _dir;

  static Future<Directory> _folder() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}${Platform.pathSeparator}floware');
    if (!await d.exists()) await d.create(recursive: true);
    return _dir = d;
  }

  static Future<File> _file(String name) async => File('${(await _folder()).path}${Platform.pathSeparator}$name.json');

  static Future<String?> readText(String name) async {
    try {
      final f = await _file(name);
      return await f.exists() ? await f.readAsString() : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> writeText(String name, String text) async {
    final f = await _file(name);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(text, flush: true);
    await tmp.rename(f.path); // never leaves a half-written file
  }

  static Future<dynamic> readJson(String name) async {
    final t = await readText(name);
    if (t == null || t.isEmpty) return null;
    try {
      return jsonDecode(t);
    } catch (_) {
      return null;
    }
  }

  static Future<void> writeJson(String name, Object? value) => writeText(name, jsonEncode(value));

  static Future<void> clearAll() async {
    try {
      final d = await _folder();
      if (await d.exists()) await d.delete(recursive: true);
      _dir = null;
    } catch (_) {}
    await _secure.deleteAll();
  }

  static Future<String?> secret(String key) => _secure.read(key: key);
  static Future<void> setSecret(String key, String? value) =>
      value == null ? _secure.delete(key: key) : _secure.write(key: key, value: value);
}
