import 'dart:io';

import 'package:dojjo/src/state.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('dojjo_state_test_');
  });

  tearDown(() {
    tempDir.deleteSync(recursive: true);
  });

  group('sharedJjDirForWorkspace', () {
    test('uses local .jj when repo is a directory', () {
      final primary = Directory(p.join(tempDir.path, 'primary'));
      final jjDir = Directory(p.join(primary.path, '.jj'));
      final repoDir = Directory(p.join(jjDir.path, 'repo'));
      repoDir.createSync(recursive: true);

      expect(sharedJjDirForWorkspace(primary.path), equals(jjDir.path));
    });

    test('follows relative repo pointer from secondary workspace', () {
      final primary = Directory(p.join(tempDir.path, 'tt_tracker'));
      final primaryJj = Directory(p.join(primary.path, '.jj'));
      Directory(p.join(primaryJj.path, 'repo')).createSync(recursive: true);
      File(p.join(primaryJj.path, 'djo-state')).writeAsStringSync('feat\n');

      final secondary = Directory(p.join(tempDir.path, 'tt_tracker-feat'));
      final secondaryJj = Directory(p.join(secondary.path, '.jj'));
      secondaryJj.createSync(recursive: true);
      File(p.join(secondaryJj.path, 'repo')).writeAsStringSync('../../tt_tracker/.jj/repo\n');

      expect(
        sharedJjDirForWorkspace(secondary.path),
        equals(primaryJj.path),
      );
    });

    test('follows absolute repo pointer', () {
      final primary = Directory(p.join(tempDir.path, 'primary'));
      final primaryJj = Directory(p.join(primary.path, '.jj'));
      final primaryRepo = Directory(p.join(primaryJj.path, 'repo'));
      primaryRepo.createSync(recursive: true);

      final secondary = Directory(p.join(tempDir.path, 'secondary'));
      final secondaryJj = Directory(p.join(secondary.path, '.jj'));
      secondaryJj.createSync(recursive: true);
      File(p.join(secondaryJj.path, 'repo')).writeAsStringSync('${primaryRepo.path}\n');

      expect(sharedJjDirForWorkspace(secondary.path), equals(primaryJj.path));
    });
  });
}
