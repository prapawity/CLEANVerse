import 'dart:io';

import 'package:cleanverse/src/data/removal.dart';
import 'package:cleanverse/src/features/developer/developer_page.dart';
import 'package:cleanverse/src/features/scan/desktop_scan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test(
    'temporary file is moved to macOS Trash and can be restored',
    () async {
      final fixture = await Directory.systemTemp.createTemp('cv_recovery_');
      final name = '${p.basename(fixture.path)}.txt';
      final source = File(p.join(fixture.path, name));
      final trash = File(p.join(Platform.environment['HOME']!, '.Trash', name));
      final contents = 'CLEANVerse recovery fixture $name';
      var trashWasAbsent = false;
      try {
        expect(
          await FileSystemEntity.type(trash.path, followLinks: false),
          FileSystemEntityType.notFound,
        );
        trashWasAbsent = true;
        await source.writeAsString(contents);
        final result = await MacTrash().moveToTrash([source.path]);
        expect(result[source.path], isNull);
        expect(await source.exists(), isFalse);
        expect(await trash.readAsString(), contents);
        await trash.rename(source.path);
        expect(await source.readAsString(), contents);
      } finally {
        // Only restore our uniquely named fixture, never an existing Trash item.
        if (trashWasAbsent &&
            await trash.exists() &&
            await trash.readAsString() == contents) {
          await trash.rename(source.path);
        }
        await fixture.delete(recursive: true);
      }
    },
    skip:
        !Platform.isMacOS ||
        Platform.environment['CLEANVERSE_TEST_TRASH_RECOVERY'] != '1',
  );
  test(
    'project dependency scan and Trash cleanup can be restored',
    () async {
      final fixture = await Directory.systemTemp.createTemp(
        'cv_project_recovery_',
      );
      final project = await Directory(p.join(fixture.path, 'project')).create();
      final source = await Directory(p.join(project.path, 'node_modules'))
          .create();
      final markerName = '${p.basename(fixture.path)}.txt';
      final contents = 'CLEANVerse project recovery $markerName';
      final trash = Directory(
        p.join(Platform.environment['HOME']!, '.Trash', 'node_modules'),
      );
      final trashMarker = File(p.join(trash.path, markerName));
      var trashWasAbsent = false;
      final model = FolderScanViewModel(
        LocalFolderScanner(),
        () async => fixture.path,
      );
      try {
        expect(
          await FileSystemEntity.type(trash.path, followLinks: false),
          FileSystemEntityType.notFound,
          reason: 'The test must never touch an existing Trash item.',
        );
        trashWasAbsent = true;
        await File(p.join(project.path, 'package.json')).writeAsString('{}');
        await File(p.join(source.path, markerName)).writeAsString(contents);
        await model.startDeveloper();
        expect(model.result, isNotNull);
        expect(model.result!.devFolders.single.path, source.path);
        model.selectCleanupCandidate(source.path, true);
        expect(model.cleanupPlan, isNotNull);
        final outcomes = await executeDeveloperCleanup(model.cleanupPlan!);
        expect(outcomes.single.status, RemovalStatus.movedToTrash);
        expect(await source.exists(), isFalse);
        expect(await trashMarker.readAsString(), contents);
        await trash.rename(source.path);
        expect(
          await File(p.join(source.path, markerName)).readAsString(),
          contents,
        );
      } finally {
        model.dispose();
        // Restore only the fixture directory identified by its unique marker.
        if (trashWasAbsent &&
            await trashMarker.exists() &&
            await trashMarker.readAsString() == contents &&
            !await source.exists()) {
          await trash.rename(source.path);
        }
        await fixture.delete(recursive: true);
      }
    },
    skip:
        !Platform.isMacOS ||
        Platform.environment['CLEANVERSE_TEST_TRASH_RECOVERY'] != '1',
  );
}
