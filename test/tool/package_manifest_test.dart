import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../tool/src/package/context.dart';
import '../../tool/src/package/manifest.dart';
import '../../tool/src/package/steps.dart';

void main() {
  group('manifest', () {
    late Directory temp;

    setUp(() => temp = Directory.systemTemp.createTempSync('package_test'));
    tearDown(() => temp.deleteSync(recursive: true));

    Future<ManifestEntry> artifact(
      String directory,
      ReleaseOs os,
      ReleaseArch arch,
      String extension, {
      String version = '0.9.4',
    }) {
      Directory(directory).createSync(recursive: true);
      final context = PackageContext(
        root: Directory.current.path,
        os: os,
        arch: arch,
        version: version,
        channel: 'stable',
        commit: 'c' * 40,
        pubspecVersion: '0.9.4+1',
        description: '',
        outputDirectory: directory,
      );
      final name = context.assetName(arch, extension);
      File(p.join(directory, name)).writeAsStringSync(name);
      return describeArtifact(context, PlannedArtifact(name: name, arch: arch));
    }

    test('records each artifact and writes the checksum file', () async {
      final dir = p.join(temp.path, 'linux');
      final entry = await artifact(
        dir,
        ReleaseOs.linux,
        ReleaseArch.amd64,
        'deb',
      );
      final checksums = writeManifest(dir, [entry]);

      expect(checksums, 'FlClash-0.9.4-SHA256SUMS');
      expect(
        File(p.join(dir, checksums)).readAsStringSync(),
        '${sha256.convert(utf8.encode(entry.name))}  ${entry.name}\n',
      );
      final json = jsonDecode(
        File(p.join(dir, manifestName)).readAsStringSync(),
      );
      expect(json['checksums'], checksums);
      expect(json['artifacts'], [
        {
          'name': 'FlClashQuality-0.9.4-linux-amd64.deb',
          'sha256': entry.sha256,
          'size': entry.name.length,
          'version': '0.9.4',
          'channel': 'stable',
          'os': 'linux',
          'arch': 'amd64',
          'form': null,
          'commit': 'c' * 40,
        },
      ]);
    });

    test('merges the manifests of several runs into one', () async {
      final linux = p.join(temp.path, 'a');
      final macos = p.join(temp.path, 'b');
      final out = p.join(temp.path, 'dist');
      writeManifest(linux, [
        await artifact(linux, ReleaseOs.linux, ReleaseArch.amd64, 'deb'),
      ]);
      writeManifest(macos, [
        await artifact(macos, ReleaseOs.macos, ReleaseArch.arm64, 'dmg'),
      ]);

      final checksums = await mergeManifests([linux, macos], out);

      expect(readManifest(out).map((entry) => entry.name), [
        'FlClashQuality-0.9.4-linux-amd64.deb',
        'FlClashQuality-0.9.4-macos-arm64.dmg',
      ]);
      expect(
        File(
          p.join(out, checksums),
        ).readAsLinesSync().map((l) => l.split('  ').last),
        [
          'FlClashQuality-0.9.4-linux-amd64.deb',
          'FlClashQuality-0.9.4-macos-arm64.dmg',
        ],
      );
      expect(
        File(p.join(out, 'FlClashQuality-0.9.4-macos-arm64.dmg')).existsSync(),
        isTrue,
      );
    });

    test('merges signed APKs with their new size and digest', () async {
      final android = p.join(temp.path, 'android');
      final windows = p.join(temp.path, 'windows');
      final signed = p.join(temp.path, 'signed');
      final out = p.join(temp.path, 'dist');
      final apk = await artifact(
        android,
        ReleaseOs.android,
        ReleaseArch.arm64,
        'apk',
      );
      final exe = await artifact(
        windows,
        ReleaseOs.windows,
        ReleaseArch.amd64,
        'exe',
      );
      writeManifest(android, [apk]);
      writeManifest(windows, [exe]);
      Directory(signed).createSync();
      const bytes = 'signed APK';
      File(p.join(signed, apk.name)).writeAsStringSync(bytes);
      final sums = await mergeManifests(
        [android, windows],
        out,
        signedAndroid: signed,
      );
      final merged = readManifest(out);
      final updated = merged.singleWhere(
        (entry) => entry.os == ReleaseOs.android,
      );
      final digest = sha256.convert(utf8.encode(bytes)).toString();
      expect(updated.toJson(), {
        ...apk.toJson(),
        'sha256': digest,
        'size': bytes.length,
      });
      expect(File(p.join(out, apk.name)).readAsStringSync(), bytes);
      expect(
        File(p.join(out, sums)).readAsStringSync(),
        contains('$digest  ${apk.name}'),
      );
      expect(merged.last.toJson(), exe.toJson());
      expect(File(p.join(android, apk.name)).readAsStringSync(), apk.name);
    });

    test('never falls back to an unsigned or modified build', () async {
      final dir = p.join(temp.path, 'android');
      final apk = await artifact(
        dir,
        ReleaseOs.android,
        ReleaseArch.arm64,
        'apk',
      );
      writeManifest(dir, [apk]);
      final signed = Directory(p.join(temp.path, 'signed'))..createSync();
      final out = p.join(temp.path, 'dist');
      Future<void> rejected() => expectLater(
        mergeManifests([dir], out, signedAndroid: signed.path),
        throwsA(isA<PackageError>()),
      );
      await rejected();
      final original = File(p.join(dir, apk.name));
      final copy = File(p.join(signed.path, apk.name))..createSync();
      await rejected();
      original.copySync(copy.path);
      await rejected();
      copy.writeAsStringSync('signed');
      original.writeAsStringSync('tampered');
      await rejected();
      expect(File(p.join(out, manifestName)).existsSync(), isFalse);
    });

    test('rejects paths outside the build and signing directories', () async {
      final dir = p.join(temp.path, 'android');
      final apk = await artifact(
        dir,
        ReleaseOs.android,
        ReleaseArch.arm64,
        'apk',
      );
      for (final name in ['../escape.apk', r'..\escape.apk']) {
        writeManifest(dir, [
          ManifestEntry.fromJson({...apk.toJson(), 'name': name}),
        ]);
        await expectLater(
          mergeManifests([dir], p.join(temp.path, 'dist')),
          throwsA(isA<PackageError>()),
        );
      }
    });

    test('refuses a file that changed after its run', () async {
      final dir = p.join(temp.path, 'a');
      final entry = await artifact(
        dir,
        ReleaseOs.linux,
        ReleaseArch.amd64,
        'deb',
      );
      writeManifest(dir, [entry]);
      File(p.join(dir, entry.name)).writeAsStringSync('changed');

      expect(
        mergeManifests([dir], p.join(temp.path, 'dist')),
        throwsA(isA<PackageError>()),
      );
    });

    test('keeps one version per manifest', () async {
      final dir = p.join(temp.path, 'a');
      final deb = await artifact(
        dir,
        ReleaseOs.linux,
        ReleaseArch.amd64,
        'deb',
      );
      final rpm = await artifact(
        dir,
        ReleaseOs.linux,
        ReleaseArch.amd64,
        'rpm',
        version: '0.9.5',
      );

      expect(
        () => writeManifest(dir, [deb, rpm]),
        throwsA(isA<PackageError>()),
      );
    });
  });
}
