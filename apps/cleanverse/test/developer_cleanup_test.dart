import 'dart:io';

import 'package:cleanverse/src/data/removal.dart';
import 'package:cleanverse/src/features/developer/cleanup_plan.dart';
import 'package:cleanverse/src/features/developer/developer_page.dart';
import 'package:cleanverse/src/features/scan/desktop_scan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late Directory dependency;
  late File marker;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('cleanverse_dev_test');
    dependency = await Directory(p.join(root.path, 'project', 'node_modules'))
        .create(recursive: true);
    marker = File(p.join(root.path, 'project', 'package.json'));
    await marker.writeAsString('{}');
  });
  tearDown(() async => root.delete(recursive: true));

  Future<CleanupCandidate> snapshot({DateTime? modified}) async =>
      CleanupCandidate(
        path: dependency.path,
        category: 'Node.js dependencies',
        note: '',
        logicalBytes: 0,
        risk: CleanupRisk.review,
        projectMarker: marker.path,
        modified: modified ?? (await dependency.stat()).modified,
        fileIdentity: await developerFolderIdentity(dependency.path),
      );

  test('recognizes unchanged project and refuses a removed marker', () async {
    if (!Platform.isMacOS) return;
    final candidate = await snapshot();
    expect(await developerCleanupProblem(candidate, root.path), isNull);
    await marker.delete();
    expect(
      await developerCleanupProblem(candidate, root.path),
      contains('marker'),
    );
  });

  test('refuses a changed folder or a path outside the scan', () async {
    if (!Platform.isMacOS) return;
    final candidate = await snapshot(modified: DateTime(2001));
    expect(
      await developerCleanupProblem(candidate, root.path),
      contains('changed'),
    );
    expect(
      await developerCleanupProblem(candidate, dependency.path),
      contains('outside'),
    );
  });

  test('refuses a replacement folder even with the same name', () async {
    if (!Platform.isMacOS) return;
    final candidate = await snapshot();
    final old = await dependency.rename('${dependency.path}-old');
    await Directory(dependency.path).create();
    expect(
      await developerCleanupProblem(candidate, root.path),
      contains('identity'),
    );
    await old.delete(recursive: true);
  });

  test('refuses an ancestor symlink pointing elsewhere', () async {
    if (!Platform.isMacOS) return;
    final candidate = await snapshot();
    final actualProject = Directory(p.join(root.path, 'project'));
    final moved = await actualProject.rename(p.join(root.path, 'moved'));
    await Link(actualProject.path).create(moved.path);
    expect(
      await developerCleanupProblem(candidate, root.path),
      contains('link'),
    );
  });

  test('cleaning uses Trash and skips changed candidates', () async {
    if (!Platform.isMacOS) return;
    final candidate = await snapshot();
    final plan = CleanupPlan(
      scope: root.path,
      partial: false,
      candidates: [candidate],
    );
    final trash = RecordingTrash();
    final ok = await executeDeveloperCleanup(plan, trash: trash);
    expect(ok.single.status, RemovalStatus.movedToTrash);
    expect(trash.paths, [dependency.path]);
    await marker.delete();
    final skipped = await executeDeveloperCleanup(plan, trash: trash);
    expect(skipped.single.status, RemovalStatus.skipped);
    expect(trash.paths, [dependency.path]);
    expect(await dependency.exists(), isTrue);
  });

  test(
    'scan, select and clean a project dependency with a fake Trash',
    () async {
      if (!Platform.isMacOS) return;
      await File(p.join(dependency.path, 'package.js'))
          .writeAsString('fixture');
      final model = FolderScanViewModel(
        LocalFolderScanner(),
        () async => root.path,
      );
      addTearDown(model.dispose);
      await model.startDeveloper();
      expect(model.result, isNotNull);
      expect(model.selectedCleanupCount, 0);
      expect(model.result!.devFolders.single.path, dependency.path);
      model.selectCleanupCandidate(dependency.path, true);
      final plan = model.cleanupPlan!;
      final trash = RecordingTrash();
      final outcomes = await executeDeveloperCleanup(plan, trash: trash);
      expect(outcomes.single.status, RemovalStatus.movedToTrash);
      expect(trash.paths, [dependency.path]);
      expect(await marker.exists(), isTrue);
    },
  );

  test(
    'bulk selection includes only eligible scan results and can clear all',
    () {
      final model = FolderScanViewModel(LocalFolderScanner(), () async => null);
      addTearDown(model.dispose);
      model.root = '/p';
      model.result = FolderScanResult(
        [],
        0,
        false,
        devFolders: [
          DevFolder(
            '/p/a',
            'a',
            '',
            projectMarker: '/p/package.json',
            modified: DateTime(2020),
            fileIdentity: '1:1',
          ),
          DevFolder(
            '/p/b',
            'b',
            '',
            projectMarker: '/p/package.json',
            modified: DateTime(2020),
            fileIdentity: '1:2',
          ),
          DevFolder(
            '/p/unknown',
            'unknown',
            '',
            projectMarker: '/p/package.json',
            modified: DateTime(2020),
          ),
          const DevFolder('/cache', 'shared', ''),
        ],
      );
      expect(model.selectedCleanupCount, 0);
      model.selectCleanupCandidates([
        '/p/a',
        '/p/b',
        '/p/unknown',
        '/cache',
        '/outside',
      ], true);
      expect(model.selectedCleanupCount, 2);
      expect(model.cleanupPlan!.candidates.map((item) => item.path), [
        '/p/a',
        '/p/b',
      ]);
      model.selectCleanupCandidates(['/p/a'], false);
      expect(model.selectedCleanupCount, 1);
      model.clearCleanupSelection();
      expect(model.selectedCleanupCount, 0);
      expect(model.cleanupPlan, isNull);
    },
  );

  test('the scan root and outside paths cannot be selected for cleanup', () {
    final model = FolderScanViewModel(LocalFolderScanner(), () async => null);
    addTearDown(model.dispose);
    model.root = '/project/node_modules';
    final folder = DevFolder(
      '/project/node_modules',
      'dependencies',
      '',
      projectMarker: '/project/package.json',
      modified: DateTime(2020),
      fileIdentity: '1:2',
    );
    model.result = FolderScanResult([], 0, false, devFolders: [folder]);
    expect(model.canSelectCleanupCandidate(folder), isFalse);
    model.selectCleanupCandidate(folder.path, true);
    expect(model.selectedCleanupCount, 0);
  });

  test('shared caches cannot be selected for project cleanup', () {
    final model = FolderScanViewModel(LocalFolderScanner(), () async => null);
    addTearDown(model.dispose);
    model.root = root.path;
    model.result = FolderScanResult(
      [],
      0,
      false,
      devFolders: [const DevFolder('/cache', 'Shared', 'Shared cache')],
    );
    model.selectCleanupCandidate('/cache', true);
    expect(model.selectedCleanupCount, 0);
  });
}

class RecordingTrash implements TrashBackend {
  final List<String> paths = [];
  @override
  Future<Map<String, String?>> moveToTrash(List<String> items) async {
    paths.addAll(items);
    return {for (final item in items) item: null};
  }
}
