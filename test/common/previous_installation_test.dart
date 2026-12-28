import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/previous_installation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('looks beside a known Quality data directory only', () {
    for (final (home, old, windows) in [
      (
        r'C:\Roaming\com.follow\FlClash Quality',
        r'C:\Roaming\com.follow\clash',
        true,
      ),
      ('/support/com.follow.clash.quality', '/support/com.follow.clash', false),
      ('/data/flclash-quality', '/data/com.follow.clash', false),
      ('/support/com.follow.clash', null, false),
      (r'C:\Roaming\other\FlClash Quality', null, true),
      ('/support/com.follow.clash.quality.debug', null, false),
    ]) {
      expect(PreviousInstallation.directoryOf(home, windows: windows), old);
    }
  });

  late Directory root;
  late Directory old;
  late PreviousInstallation previous;

  setUp(() {
    root = Directory.systemTemp.createTempSync('quality-lock-');
    old = Directory(p.join(root.path, 'previous'));
    previous = PreviousInstallation(old);
  });

  tearDown(() async {
    await previous.release();
    await root.delete(recursive: true);
  });

  test(
    'Linux follows path_provider when the original uses the legacy folder',
    () async {
      final home = p.join(root.path, 'com.follow.clash.quality');
      Future<PreviousInstallation?> find() =>
          PreviousInstallation.find(home, windows: false, linux: true);
      final legacy = Directory(p.join(root.path, 'FlClash'))..createSync();
      expect((await find())?.directory.path, legacy.path);
      final current = Directory(p.join(root.path, 'com.follow.clash'))
        ..createSync();
      expect((await find())?.directory.path, current.path);
    },
    skip: Platform.isWindows,
  );

  test('a clean installation never creates upstream data', () async {
    expect(await previous.reserveNetwork(), isTrue);
    expect(await previous.hasProfiles, isFalse);
    expect(await old.exists(), isFalse);
  });

  test('looks for profiles only while holding the original lock', () async {
    old.createSync();
    final file = File(p.join(old.path, 'FlClash.lock'))
      ..writeAsStringSync('kept');
    File(p.join(old.path, 'database.sqlite')).createSync();
    expect(await previous.hasProfiles, isFalse);
    expect(await previous.reserveNetwork(), isTrue);
    expect(await previous.hasProfiles, isTrue);
    expect(await previous.reserveNetwork(), isTrue);
    await previous.release();
    expect(await previous.hasProfiles, isFalse);
    expect(file.readAsStringSync(), 'kept');
  });

  test(
    'a held exclusive lock blocks Quality until the other client exits',
    () async {
      old.createSync();
      final lock = File(p.join(old.path, 'FlClash.lock'))..createSync();
      final script = File(p.join(root.path, 'owner.dart'))
        ..writeAsStringSync("""
import 'dart:io';

Future<void> main(List<String> args) async {
  final file = await File(args.single).open(mode: FileMode.write);
  await file.lock();
  stdout.writeln('ready');
  await stdin.drain<void>();
  await file.close();
}
""");
      final owner = await Process.start('dart', [script.path, lock.path]);
      final errors = owner.stderr.transform(utf8.decoder).join();
      try {
        final line = await owner.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .first;
        expect(line, 'ready');
        expect(await previous.reserveNetwork(), isFalse);
      } finally {
        await owner.stdin.close();
        expect(await owner.exitCode, 0, reason: await errors);
      }
      expect(await previous.reserveNetwork(), isTrue);
    },
  );

  test('a symbolic link cannot substitute a lock or a database', () async {
    old.createSync();
    final target = File(p.join(root.path, 'target'))..createSync();
    final link = Link(p.join(old.path, 'FlClash.lock'))
      ..createSync(target.path);
    expect(await previous.reserveNetwork(), isFalse);
    link.deleteSync();
    File(link.path).createSync();
    Link(p.join(old.path, 'database.sqlite')).createSync(target.path);
    expect(await previous.reserveNetwork(), isTrue);
    expect(await previous.hasProfiles, isFalse);
  }, skip: Platform.isWindows);
}
