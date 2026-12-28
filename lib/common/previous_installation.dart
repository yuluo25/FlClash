import 'dart:io';

import 'package:path/path.dart' as p;

import 'constant.dart';

final class PreviousInstallation {
  PreviousInstallation(this.directory);

  final Directory directory;
  RandomAccessFile? _lease;

  static String? directoryOf(String home, {required bool windows}) {
    final paths = windows ? p.windows : p.posix;
    final leaf = paths.basename(home);
    if (windows) {
      if (leaf != appName ||
          paths.basename(paths.dirname(home)) != 'com.follow') {
        return null;
      }
    } else if (leaf != '$packageName.quality' && leaf != 'flclash-quality') {
      return null;
    }
    return paths.join(paths.dirname(home), windows ? 'clash' : packageName);
  }

  static Future<PreviousInstallation?> find(
    String home, {
    required bool windows,
    required bool linux,
  }) async {
    final path = directoryOf(home, windows: windows);
    if (path == null) return null;
    final current = Directory(path);
    if (linux && !await current.exists()) {
      final legacy = Directory(p.posix.join(p.posix.dirname(home), 'FlClash'));
      if (await legacy.exists()) return PreviousInstallation(legacy);
    }
    return PreviousInstallation(current);
  }

  Future<bool> get hasProfiles async =>
      _lease != null &&
      await FileSystemEntity.type(
            p.join(directory.path, backupDatabaseName),
            followLinks: false,
          ) ==
          FileSystemEntityType.file;

  // FlClash's existing lock coordinates both clients without writing to its home.
  Future<bool> reserveNetwork() async {
    if (_lease != null) return true;
    final file = File(p.join(directory.path, 'FlClash.lock'));
    RandomAccessFile? handle;
    try {
      final type = await FileSystemEntity.type(file.path, followLinks: false);
      if (type == FileSystemEntityType.notFound) return true;
      if (type != FileSystemEntityType.file ||
          await FileSystemEntity.isLink(directory.path)) {
        return false;
      }
      handle = await file.open();
      await handle.lock(FileLock.shared);
      _lease = handle;
      return true;
    } on FileSystemException {
      await handle?.close();
      return false;
    }
  }

  Future<void> release() async {
    final handle = _lease;
    _lease = null;
    await handle?.close();
  }
}
