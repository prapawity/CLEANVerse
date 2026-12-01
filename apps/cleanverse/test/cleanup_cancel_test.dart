import 'dart:io';

import 'package:cleanverse/src/data/removal.dart';
import 'package:cleanverse/src/features/cleanup/cleanup_view_model.dart';
import 'package:cleanverse/src/features/cleanup/junk_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test(
    'cancelling the junk check stops measuring and keeps no stale state',
    () async {
      final dir = await Directory.systemTemp.createTemp('cv_cancel');
      addTearDown(() => dir.delete(recursive: true));
      final targets = <JunkTarget>[];
      for (var i = 0; i < 20; i++) {
        final f = File(p.join(dir.path, 'loc$i', 'x.bin'));
        await f.create(recursive: true);
        await f.writeAsBytes(List.filled(10, 0));
        targets.add(
          JunkTarget(
            group: JunkGroup.system,
            label: 'loc$i',
            path: p.join(dir.path, 'loc$i'),
            note: 'fixture',
          ),
        );
      }
      final model = CleanupViewModel(loader: () async => targets);
      addTearDown(model.dispose);
      final scan = model.scan();
      model.cancelScan();
      await scan;
      expect(model.scanning, isFalse);
      expect(model.found!.length, lessThan(20));

      // A later scan is not affected by the earlier cancel.
      await model.scan();
      expect(model.found!.length, 20);
    },
  );
  test(
    'stopping keeps completed locations and reports partial results',
    () async {
      final dir = await Directory.systemTemp.createTemp('cv_partial');
      addTearDown(() => dir.delete(recursive: true));
      final targets = <JunkTarget>[];
      for (var i = 0; i < 2; i++) {
        final file = File(p.join(dir.path, 'loc$i', 'x.bin'));
        await file.create(recursive: true);
        await file.writeAsString('fixture');
        targets.add(
          JunkTarget(
            group: JunkGroup.system,
            label: 'loc$i',
            path: file.parent.path,
            note: 'fixture',
          ),
        );
      }
      final model = CleanupViewModel(loader: () async => targets);
      addTearDown(model.dispose);
      model.addListener(() {
        if (model.scanning && model.scanLocationsDone == 1) model.cancelScan();
      });
      await model.scan();
      expect(model.scanIncomplete, isTrue);
      expect(model.found!.map((item) => item.target.label), ['loc0']);
      expect(model.selected, isEmpty);
    },
  );
  test('directory measurement checks cancellation while traversing', () async {
    final dir = await Directory.systemTemp.createTemp('cv_measure_cancel');
    addTearDown(() => dir.delete(recursive: true));
    for (var i = 0; i < 30; i++) {
      await File(p.join(dir.path, '$i.txt')).writeAsString('fixture');
    }
    var checks = 0;
    final bytes = await measureBytes(dir.path, cancelled: () => ++checks > 5);
    expect(bytes, lessThan(30 * 'fixture'.length));
    expect(await dir.list().length, 30);
  });
  test('cleanup returns outcomes before rescanning locations', () async {
    final dir = await Directory.systemTemp.createTemp('cv_result_first');
    addTearDown(() => dir.delete(recursive: true));
    final targetDir = await Directory(p.join(dir.path, 'cache')).create();
    final file = await File(p.join(targetDir.path, 'fixture'))
        .writeAsString('fixture');
    var scans = 0;
    final model = CleanupViewModel(
      loader: () async {
        scans++;
        return [];
      },
      trash: FakeTrash(),
    );
    addTearDown(model.dispose);
    final item = MeasuredJunk(
      JunkTarget(
        group: JunkGroup.system,
        label: 'fixture',
        path: targetDir.path,
        note: 'fixture',
        scope: RemovalScope.whole,
        recommended: RemovalMode.trash,
      ),
      7,
    );
    model.found = [item];
    model.toggle(item, true);
    final outcomes = await model.clean();
    expect(outcomes.single.status, RemovalStatus.movedToTrash);
    expect(scans, 0);
    expect(model.cleaning, isFalse);
    expect(await file.exists(), isTrue);
    await model.scan(keepOutcomes: true);
    expect(scans, 1);
    expect(model.lastOutcomes, outcomes);
  });
}

class FakeTrash implements TrashBackend {
  @override
  Future<Map<String, String?>> moveToTrash(List<String> paths) async => {
    for (final path in paths) path: null,
  };
}
