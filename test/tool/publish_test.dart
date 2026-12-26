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

  YamlList releaseSteps() => workflowJobs()['upload']['steps'] as YamlList;

  test('a release waits for every check a push runs', () {
    final jobs = workflowJobs();
    final checks = jobs['dart']['if'];
    final gated = [
      for (final MapEntry(:key, :value) in jobs.entries)
        if ((value as YamlMap)['if'] == checks) key,
    ];

    expect(gated, contains('rust-core'));
    expect(jobs['upload']['needs'] as YamlList, containsAll(gated));
  });

  test('version tags build packages for the in-app update repository', () {
    final jobs = workflowJobs();
    for (final job in ['version', 'build', 'upload']) {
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
    for (final job in ['build', 'upload']) {
      expect(jobs[job]['if'], isNot(contains('workflow_dispatch')));
    }
  });

  test(
    'CI hands off checked packages for offline signing without write access',
    () {
      final workflow = File('.github/workflows/build.yaml').readAsStringSync();
      expect(workflow, isNot(contains('secrets.')));
      expect(workflow, isNot(contains('contents: write')));
      final build = workflowJobs()['build']['steps'] as YamlList;
      final package = build.cast<YamlMap>().singleWhere(
        (step) => (step['run'] as String? ?? '').startsWith(
          'dart tool/package.dart ',
        ),
      );
      expect(package['env']['FLCLASH_OFFLINE_SIGNING'], '1');
      final steps = releaseSteps().cast<YamlMap>();
      expect(
        steps[steps.length - 2]['run'],
        contains('tool/package.dart check dist'),
      );
      expect(steps.last['uses'], startsWith('actions/upload-artifact@'));
      expect(steps.last['with']['name'], 'release-metadata');
      expect(steps.last['with']['path'], contains('dist/manifest.json'));
    },
  );
}
