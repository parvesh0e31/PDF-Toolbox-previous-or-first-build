import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

abstract interface class RecentFilePreferences {
  Future<List<String>?> getStringList(String key);
  Future<void> setStringList(String key, List<String> value);
}

class RecentFilesStore {
  RecentFilesStore({RecentFilePreferences? preferences})
    : _preferences = preferences ?? _SharedPreferencesAdapter();

  static const _key = 'recent_pdf_paths_v1';
  static const _maximumRecentFiles = 20;

  final RecentFilePreferences _preferences;

  Future<List<File>> read() async {
    final paths = await _preferences.getStringList(_key) ?? const <String>[];
    final files = <File>[];
    for (final path in paths) {
      final file = File(path);
      if (await file.exists()) files.add(file);
    }
    if (files.length != paths.length) {
      await write(files);
    }
    return files;
  }

  Future<List<File>> add(File file) async {
    final path = file.absolute.path;
    final paths = await _preferences.getStringList(_key) ?? const <String>[];
    final updated = [
      path,
      ...paths.where((item) => item != path),
    ].take(_maximumRecentFiles).toList();
    await _preferences.setStringList(_key, updated);
    return updated.map(File.new).toList();
  }

  Future<void> write(List<File> files) async {
    final paths = files
        .map((file) => file.absolute.path)
        .toSet()
        .take(_maximumRecentFiles)
        .toList();
    await _preferences.setStringList(_key, paths);
  }
}

class _SharedPreferencesAdapter implements RecentFilePreferences {
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  @override
  Future<List<String>?> getStringList(String key) =>
      _preferences.getStringList(key);

  @override
  Future<void> setStringList(String key, List<String> value) =>
      _preferences.setStringList(key, value);
}
