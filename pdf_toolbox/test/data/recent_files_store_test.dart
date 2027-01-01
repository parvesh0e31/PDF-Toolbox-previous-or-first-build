import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_toolbox/data/recent_files_store.dart';

void main() {
  late Directory directory;
  late _MemoryRecentFilePreferences preferences;
  late RecentFilesStore store;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('recent_files_test_');
    preferences = _MemoryRecentFilePreferences();
    store = RecentFilesStore(preferences: preferences);
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test(
    'stores recent file paths newest-first and removes duplicates',
    () async {
      final first = File('${directory.path}/first.pdf');
      final second = File('${directory.path}/second.pdf');
      await first.writeAsBytes([1]);
      await second.writeAsBytes([2]);

      await store.add(first);
      await store.add(second);
      await store.add(first);

      expect((await store.read()).map((file) => file.path), [
        first.absolute.path,
        second.absolute.path,
      ]);
    },
  );

  test('drops files that no longer exist', () async {
    final file = File('${directory.path}/temporary.pdf');
    await file.writeAsBytes([1]);
    await store.add(file);
    await file.delete();

    expect(await store.read(), isEmpty);
  });
}

class _MemoryRecentFilePreferences implements RecentFilePreferences {
  final _values = <String, List<String>>{};

  @override
  Future<List<String>?> getStringList(String key) async =>
      _values[key]?.toList();

  @override
  Future<void> setStringList(String key, List<String> value) async {
    _values[key] = value.toList();
  }
}
