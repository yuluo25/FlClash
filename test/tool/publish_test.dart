import 'dart:io';

import 'package:fl_clash/common/release_asset.dart' show releaseRepository;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../../tool/src/publish/prune.dart';
import '../../tool/src/publish/telegram.dart';

Map<String, dynamic> _release(
  String tag, {
  bool? prerelease,
  bool draft = false,
}) {
  return {
    'tag_name': tag,
    'prerelease': prerelease ?? tag.contains('-'),
    'draft': draft,
  };
}

void main() {
  group('prereleasesToPrune', () {
    final releases = [
      _release('v1.2.0-pre.3'),
      _release('v1.1.0'),
      _release('v1.2.0-pre.1'),
      _release('v1.2.0-rs.4'),
      _release('v1.2.0-pre.2+1'),
      _release('v1.2.0-rs.1'),
      _release('v1.2.0-pre.2'),
      _release('v1.0.0'),
      _release('v1.2.0-rs.3'),
    ];

    test('keeps the newest two prereleases', () {
      expect(prereleasesToPrune(releases, 'v1.2.0-pre.3'), [
        'v1.2.0-pre.2',
        'v1.2.0-pre.1',
      ]);
    });

    test('leaves the -rs.N releases of the Concord preview', () {
      final pruned = prereleasesToPrune([
        ...releases,
        _release('v1.2.0'),
      ], 'v1.2.0');

      expect(pruned, isNot(anyElement(contains('-rs.'))));
      expect(
        () => prereleasesToPrune(releases, 'v1.2.0-rs.4'),
        throwsArgumentError,
      );
    });

    test('never deletes a stable release', () {
      final everything = [
        for (final tag in ['v1.2.0-pre.3', 'v1.2.0'])
          ...prereleasesToPrune([...releases, _release('v1.2.0')], tag),
      ];

      expect(everything, isNot(anyOf(contains('v1.1.0'), contains('v1.0.0'))));
      expect(everything, isNot(contains('v1.2.0')));
    });

    test('leaves a release GitHub does not flag as a prerelease', () {
      expect(
        prereleasesToPrune([
          _release('v1.2.0-pre.9', prerelease: false),
          _release('v1.2.0-pre.3'),
          _release('v1.2.0-pre.2'),
          _release('v1.2.0-pre.1'),
        ], 'v1.2.0-pre.3'),
        ['v1.2.0-pre.1'],
      );
    });

    test('leaves drafts and tags that are no release', () {
      expect(
        prereleasesToPrune([
          _release('v1.2.0-pre.3'),
          _release('v1.2.0-pre.2'),
          _release('v1.2.0-pre.1', draft: true),
          _release('nightly-pre', prerelease: true),
        ], 'v1.2.0-pre.3'),
        isEmpty,
      );
    });

    test('a stable release removes the prereleases below it', () {
      expect(
        prereleasesToPrune([
          ...releases,
          _release('v1.2.0'),
          _release('v1.2.1-pre.1'),
        ], 'v1.2.0'),
        ['v1.2.0-pre.3', 'v1.2.0-pre.2+1', 'v1.2.0-pre.2', 'v1.2.0-pre.1'],
      );
    });

    test('a stable release keeps the newer prereleases within the two', () {
      expect(
        prereleasesToPrune([
          _release('v1.3.0-pre.2'),
          _release('v1.3.0-pre.1'),
          _release('v1.2.1'),
        ], 'v1.2.1'),
        isEmpty,
      );
    });

    test('any prune removes the prereleases below a listed stable release', () {
      final late = [
        _release('v1.2.0'),
        _release('v1.2.0-pre.2'),
        _release('v1.2.0-pre.1'),
      ];

      expect(prereleasesToPrune(late, 'v1.2.0-pre.2'), ['v1.2.0-pre.1']);
      expect(
        prereleasesToPrune([...late, _release('v1.3.0-pre.1')], 'v1.3.0-pre.1'),
        ['v1.2.0-pre.2', 'v1.2.0-pre.1'],
      );
    });

    test('never deletes the release it was run for', () {
      expect(
        prereleasesToPrune([
          _release('v1.2.0-pre.5'),
          _release('v1.2.0-pre.4'),
          _release('v1.2.0-pre.3'),
        ], 'v1.2.0-pre.3'),
        isNot(contains('v1.2.0-pre.3')),
      );
    });

    test('refuses a tag that is no release', () {
      expect(() => prereleasesToPrune(releases, 'main'), throwsArgumentError);
    });
  });

  test('a release that cannot be deleted leaves the rest to be', () async {
    final tried = <String>[];

    final failed = await deleteReleases(['a', 'b', 'c'], (tag) async {
      tried.add(tag);
      return tag == 'b' ? 'release not found' : null;
    });

    expect(tried, ['a', 'b', 'c']);
    expect(failed, {'b': 'release not found'});
  });

  test('the Telegram post is a title and the release page alone', () {
    expect(telegramReleaseMessage('owner/repo', 'v1.2.0-pre.2+1'), {
      'chat_id': telegramChannel,
      'text':
          'FlClash v1.2.0-pre.2+1\n'
          'https://github.com/owner/repo/releases/tag/v1.2.0-pre.2+1',
    });
  });

  group('postToTelegram', () {
    late HttpServer server;
    HttpOverrides? overrides;

    setUp(() async {
      // A widget test in the same isolate leaves flutter_test's overrides,
      // which answer every request with 400.
      overrides = HttpOverrides.current;
      HttpOverrides.global = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    });

    tearDown(() async {
      HttpOverrides.global = overrides;
      await server.close(force: true);
    });

    Uri api() => Uri.http('127.0.0.1:${server.port}');

    test('posts to the bot and takes an ok answer', () async {
      String? path;
      server.listen((request) async {
        path = request.uri.path;
        request.response.write('{"ok":true}');
        await request.response.close();
      });

      expect(await postToTelegram({'text': 'hi'}, '1:token', api: api()), null);
      expect(path, '/bot1:token/sendMessage');
    });

    test('gives up on a bot that never answers', () async {
      server.listen((_) {});

      expect(
        await postToTelegram(
          {'text': 'hi'},
          '1:token',
          api: api(),
          timeout: const Duration(milliseconds: 200),
        ),
        startsWith('Telegram could not be reached'),
      );
    }, timeout: const Timeout(Duration(seconds: 10)));

    test('reports a dropped connection without the token', () async {
      server.listen((request) async {
        final socket = await request.response.detachSocket(writeHeaders: false);
        socket.destroy();
      });

      final problem = await postToTelegram(
        {'text': 'hi'},
        '1:secret',
        api: api(),
      );

      expect(problem, startsWith('Telegram could not be reached'));
      expect(problem, isNot(contains('secret')));
    });
  });

  YamlMap workflowJobs() {
    final workflow =
        loadYaml(File('.github/workflows/build.yaml').readAsStringSync())
            as YamlMap;
    return workflow['jobs'] as YamlMap;
  }

  test('a release waits for every check a push runs', () {
    final jobs = workflowJobs();
    final checks = jobs['dart']['if'];
    final gated = [
      for (final MapEntry(:key, :value) in jobs.entries)
        if ((value as YamlMap)['if'] == checks) key,
    ];

    expect(gated, contains('rust-core'));
    expect(
      jobs['sign-android']['needs'] as YamlList,
      containsAll(['build', ...gated]),
    );
  });

  test('version tags build packages for the in-app update repository', () {
    final jobs = workflowJobs();
    for (final job in [
      'version',
      'build',
      'sign-android',
      'prepare',
      'publish',
    ]) {
      expect(
        jobs[job]['if'],
        allOf(
          contains("github.repository == '$releaseRepository'"),
          contains("github.event_name == 'push'"),
          contains("startsWith(github.ref, 'refs/tags/v')"),
        ),
      );
    }
    final notes = File('.github/release_template.md').readAsStringSync();
    final links = RegExp(
      r'https://github\.com/[^"]+/releases/download/TAG/',
    ).allMatches(notes);
    expect(links, hasLength(15));
    expect(
      links.map((m) => m[0]),
      everyElement(
        'https://github.com/$releaseRepository/releases/download/TAG/',
      ),
    );
  });

  test('manual macOS recovery builds the selected tag without publishing', () {
    final jobs = workflowJobs();
    final recovery = jobs['macos-recovery'] as YamlMap;
    expect(
      recovery['if'],
      contains("github.event_name == 'workflow_dispatch'"),
    );
    expect(recovery['if'], contains("inputs.macos_tag != ''"));
    expect(recovery['needs'], 'version');
    expect(recovery['strategy']['matrix']['platform'], ['macos']);
    expect(recovery['steps'], equals(jobs['build']['steps']));
    final steps = (recovery['steps'] as YamlList).cast<YamlMap>();
    final checkout = steps.singleWhere((step) => step['name'] == 'Checkout');
    expect(checkout['with']['ref'], contains('needs.version.outputs.commit'));
    final package = steps.singleWhere((step) => step['name'] == 'Package');
    expect(package['run'], contains(r'--tag ${{ needs.version.outputs.tag }}'));
    for (final job in ['build', 'sign-android', 'prepare', 'publish']) {
      expect(jobs[job]['if'], isNot(contains('workflow_dispatch')));
    }
  });

  test('only the isolated signing step can read the Android key', () {
    final jobs = workflowJobs();
    final build = (jobs['build']['steps'] as YamlList).cast<YamlMap>();
    final package = build.singleWhere((step) => step['name'] == 'Package');
    expect(package['env']['FLCLASH_OFFLINE_SIGNING'], '1');
    final signing = jobs['sign-android'] as YamlMap;
    expect(signing['permissions'], isEmpty);
    expect(signing['environment']['name'], 'flclash-android-signing');
    final steps = (signing['steps'] as YamlList).cast<YamlMap>();
    final sign = steps.singleWhere(
      (step) => step.toString().contains('secrets.'),
    );
    expect(
      sign['env']['KEYSTORE_BASE64'],
      r'${{ secrets.ANDROID_KEYSTORE_BASE64 }}',
    );
    expect(
      sign['env']['KEYSTORE_PASSWORD'],
      r'${{ secrets.ANDROID_KEYSTORE_PASSWORD }}',
    );
    expect(sign['run'], contains('--ks-pass env:KEYSTORE_PASSWORD'));
    expect(sign['run'], contains('trap '));
    expect(steps.first['with']['name'], 'artifact-android');
    expect(steps.last['with']['path'], 'signed/*.apk');
    expect(
      steps.singleWhere((step) => step['id'] == 'verify')['run'],
      allOf(
        contains('verify --print-certs'),
        contains(
          '314afa3ce9df5b9d27dcc057a1385bdba2522eea49f221939691b3982c397621',
        ),
      ),
    );
    for (final MapEntry(:key, :value) in jobs.entries) {
      if (key != 'sign-android') {
        expect(value.toString(), isNot(contains('secrets.')), reason: '$key');
        expect(
          value.toString(),
          isNot(contains('flclash-android-signing')),
          reason: '$key',
        );
      }
    }
  });

  test('privileged jobs use pinned artifact actions and no checkout', () {
    final jobs = workflowJobs();
    for (final name in ['sign-android', 'publish']) {
      final job = jobs[name] as YamlMap;
      expect(job['if'], contains('github.actor == github.repository_owner'));
      expect(
        job['if'],
        contains('github.triggering_actor == github.repository_owner'),
      );
      expect(job['if'], contains('github.event.created'));
      expect(job['if'], isNot(contains('workflow_dispatch')));
      for (final step in (job['steps'] as YamlList).cast<YamlMap>()) {
        if (step['uses'] case final String action) {
          expect(
            action,
            matches(
              RegExp(r'^actions/(upload|download)-artifact@[a-f0-9]{40}$'),
            ),
          );
        }
      }
    }
  });

  test('publishes only the checked release with signed Android packages', () {
    final workflow =
        loadYaml(File('.github/workflows/build.yaml').readAsStringSync())
            as YamlMap;
    expect(workflow['permissions'], {'contents': 'read'});
    final jobs = workflowJobs();
    for (final MapEntry(:key, :value) in jobs.entries) {
      if (key != 'publish') {
        expect(
          value['permissions']?['contents'],
          isNot('write'),
          reason: '$key',
        );
      }
    }
    final prepare = jobs['prepare'] as YamlMap;
    expect(prepare['needs'], contains('sign-android'));
    final steps = (prepare['steps'] as YamlList).cast<YamlMap>().toList();
    final merge = steps.indexWhere(
      (step) => step['run'].toString().contains('merge artifacts/*'),
    );
    expect(merge, greaterThan(0));
    expect(steps[merge]['run'], contains('--signed-android signed'));
    final check = steps.indexWhere(
      (step) => step['run'].toString().contains('tool/package.dart check dist'),
    );
    expect(check, greaterThan(merge));
    expect(steps.last['with']['name'], 'release-bundle');
    final publish = jobs['publish'] as YamlMap;
    expect(
      publish['needs'],
      containsAll(['version', 'prepare', 'sign-android']),
    );
    expect(publish['permissions'], {'contents': 'write'});
    expect(publish['environment']['name'], 'flclash-release');
    final release = (publish['steps'] as YamlList).cast<YamlMap>().toList();
    expect(
      release.first['with']['artifact-ids'],
      r'${{ needs.prepare.outputs.bundle }}',
    );
  });

  test('the publish command respects the channel and pinned commit', () async {
    final steps = workflowJobs()['publish']['steps'] as YamlList;
    final script = steps.last['run'] as String;
    Future<ProcessResult> release(String tag, {String target = 'abc'}) =>
        Process.run(
          '/bin/bash',
          [
            '-c',
            r'''
gh() {
  case "$1" in
    api) echo "$TARGET" ;;
    release) printf '%s\n' "$@" ;;
    *) exit 1 ;;
  esac
}
''' +
                script,
          ],
          includeParentEnvironment: false,
          environment: {
            'PATH': '/nonexistent',
            'GH_REPO': 'example/test',
            'TAG': tag,
            'COMMIT': 'abc',
            'TARGET': target,
          },
        );

    for (final tag in ['v1.2.3', 'v1.2.3-pre.1', 'v1.2.3-pre.1+2']) {
      final result = await release(tag);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final args = (result.stdout as String).split('\n');
      expect(args.take(4), ['release', 'create', tag, '--verify-tag']);
      final preview = tag.contains('-pre.');
      expect(args.contains('--latest'), !preview);
      expect(args.contains('--prerelease'), preview);
      expect(args.contains('--latest=false'), preview);
    }
    final moved = await release('v1.2.3', target: 'def');
    expect(moved.exitCode, isNot(0));
    expect(moved.stdout, isEmpty);
  }, skip: Platform.isWindows);
}
