import 'dart:io';

import 'package:fl_clash/common/constant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'the Quality socket fits Darwin even under a 58-byte temp directory',
    () {
      final suffix = RegExp(
        r'/FlCQ/[0-9a-f]{32}\.sock$',
      ).firstMatch(unixSocketPath);
      expect(suffix, isNotNull);
      expect(58 + suffix![0]!.length, lessThan(104));
    },
    skip: !Platform.isMacOS,
  );

  test('Windows Core pipe uses a 128-bit random suffix', () {
    const prefix = r'\\.\pipe\FlClashQualityCore_';
    expect(windowsPipeName, startsWith(prefix));
    expect(
      windowsPipeName.substring(prefix.length),
      matches(RegExp(r'^[0-9a-f]{32}$')),
    );
  });
}
