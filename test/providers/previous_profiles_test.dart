import 'dart:io';

import 'package:drift/native.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/backup.dart';
import 'package:fl_clash/database/database.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/app_paths.dart';
import '../helpers/database.dart';
import '../helpers/preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late Directory home;
  late Directory old;
  late ProviderContainer container;
  const provider = ClashProvider(
    id: 7,
    label: 'Local',
    behavior: RuleProviderBehavior.classical,
    format: RuleProviderFormat.yaml,
  );
  const profile = Profile(
    id: 11,
    order: 0,
    type: ProfileType.url,
    label: 'Subscription',
    url: 'https://example.org/profile',
    autoUpdateDuration: Duration.zero,
    trustInbounds: true,
    scriptId: 3,
  );

  File source(String name) => File(BackupEntries.resolve(old.path, name));
  File target(String name) => File(BackupEntries.resolve(home.path, name));
  void write(String name, String data) => source(name)
    ..createSync(recursive: true)
    ..writeAsStringSync(data);

  Future<void> seed() async {
    final db = Database(NativeDatabase(source(backupDatabaseName)));
    try {
      await db.profilesDao.putAll([
        profile.toCompanion(),
        profile
            .copyWith(id: 12, type: ProfileType.custom, order: 1)
            .toCompanion(),
      ]);
      await db.scriptsDao.setAll([
        Script(id: 3, label: 'Script', lastUpdateTime: DateTime(2026)),
      ]);
      await db.rulesDao.putRule(
        const Rule(id: 5, content: 'example.org', order: 'a'),
        profileId: 11,
      );
      await db.clashProvidersDao.putAll([provider.toCompanion()]);
      await db.mitmModulesDao.putAll([
        MitmModule(
          id: 4,
          name: 'Local',
          lastUpdateTime: DateTime(2026),
        ).toCompanion(),
      ]);
    } finally {
      await db.close();
    }
    write(BackupEntries.profile(11), 'proxies: []');
    write(BackupEntries.script(3), 'function main(config) { return config; }');
    write(BackupEntries.provider(provider), 'payload: []');
    write('shared_preferences.json', '{"autoLaunch":true}');
    write('profiles/stray.yaml', 'unrelated');
    write('mitm/ca.key', 'secret');
    write('quality.sqlite', 'history');
    write('usage.sqlite', 'usage');
  }

  setUp(() async {
    await mockPreferences({'version': 1});
    loadAppLocalizations(const Locale('en'));
    root = Directory.systemTemp.createTempSync('quality-import-');
    old = Directory(join(root.path, 'old'))..createSync();
    home = Directory(join(root.path, 'new'))..createSync();
    addTearDown(() => root.deleteSync(recursive: true));
    await useAppPaths(home);
    useTestDatabase();
    container = ProviderContainer()..listen(configProvider, (_, _) {});
    addTearDown(container.dispose);
  });

  Future<bool> restore() =>
      container.read(backupActionProvider.notifier).importPrevious(old.path);

  Map<String, List<int>> originals() => {
    for (final f in old.listSync(recursive: true).whereType<File>())
      relative(f.path, from: old.path): f.readAsBytesSync(),
  };

  test(
    'copies only profile data without granting inbounds or changing settings',
    () async {
      await seed();
      final before = originals();
      final config = container.read(configProvider);
      expect(await restore(), isTrue);
      expect(originals(), before);
      expect(container.read(configProvider), config);
      final snapshot = await database.readSnapshot(includeIconSets: true);
      expect(snapshot.profiles.first, profile.copyWith(trustInbounds: false));
      expect(snapshot.profiles.last.type, ProfileType.custom);
      expect(snapshot.rules.single.content, 'example.org');
      expect(snapshot.mitmModules, isEmpty);
      expect(container.read(profilesProvider).map((p) => p.id), [11, 12]);
      for (final name in [
        BackupEntries.profile(11),
        BackupEntries.script(3),
        BackupEntries.provider(provider),
      ]) {
        expect(target(name).readAsBytesSync(), before[name]);
      }
      for (final name in [
        'shared_preferences.json',
        'profiles/stray.yaml',
        'mitm/ca.key',
        'usage.sqlite',
        'quality.sqlite',
        backupDatabaseName,
      ]) {
        expect(target(name).existsSync(), isFalse, reason: name);
      }
    },
  );

  test('does not overwrite a destination with profiles', () async {
    await seed();
    await database.profilesDao.putAll([
      profile.copyWith(label: 'Existing').toCompanion(),
    ]);
    final file = target(BackupEntries.profile(11))..createSync(recursive: true);
    file.writeAsStringSync('current');
    expect(await restore(), isFalse);
    expect(file.readAsStringSync(), 'current');
    expect((await database.profilesDao.query().get()).single.label, 'Existing');
  });

  test('missing files abort before applying any rows or files', () async {
    await seed();
    source(BackupEntries.script(3)).deleteSync();
    final before = originals();
    await expectLater(restore(), throwsA(isA<MessageException>()));
    expect(originals(), before);
    expect(target(BackupEntries.profile(11)).existsSync(), isFalse);
    expect(await database.profilesDao.query().get(), isEmpty);
  });

  test('rejects a symlink in a source directory', () async {
    await seed();
    final dir = Directory(join(old.path, 'profiles'));
    final moved = dir.renameSync(join(root.path, 'elsewhere'));
    Link(dir.path).createSync(moved.path);
    await expectLater(restore(), throwsA(isA<MessageException>()));
    expect(target(BackupEntries.profile(11)).existsSync(), isFalse);
  }, skip: Platform.isWindows);

  test(
    'reads the latest committed WAL without opening the source for writes',
    () async {
      final db = Database(NativeDatabase(source(backupDatabaseName)));
      addTearDown(db.close);
      await db.customStatement('PRAGMA journal_mode=WAL');
      await db.profilesDao.putAll([
        profile
            .copyWith(type: ProfileType.custom, scriptId: null)
            .toCompanion(),
      ]);
      expect(source('$backupDatabaseName-wal').existsSync(), isTrue);
      final before = originals();
      expect(await restore(), isTrue);
      expect(originals(), before);
      expect((await database.profilesDao.query().get()).single.id, 11);
    },
  );
}
