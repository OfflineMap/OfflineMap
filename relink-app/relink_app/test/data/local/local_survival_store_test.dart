import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:relink_app/data/local/local_survival_store.dart';
import 'package:relink_app/data/models/survival_info.dart';

import '../../helpers/model_factory.dart';

void main() {
  late Directory tempDir;
  late Box<Map<dynamic, dynamic>> box;
  late LocalSurvivalStore store;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('relink_hive_test');
    Hive.init(tempDir.path);
    box = await Hive.openBox<Map<dynamic, dynamic>>('survival_infos_test');
    store = LocalSurvivalStore(box);
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('저장 후 id로 조회할 수 있다', () async {
    await store.save(makeResource());
    final found = store.findById('water-test-001');
    expect(found, isNotNull);
    expect(found!.type, SurvivalInfoType.water);
    expect(found.title, '급수대');
  });

  test('같은 id로 저장하면 덮어쓴다', () async {
    await store.save(makeResource());
    await store.save(makeResource(status: SurvivalStatus.depleted));
    expect(store.getAll(), hasLength(1));
    expect(store.findById('water-test-001')!.status, SurvivalStatus.depleted);
  });

  test('getAll은 파싱 불가능한 항목을 건너뛴다', () async {
    await store.save(makeResource());
    await box.put('broken', {'id': 'broken'});
    expect(store.getAll(), hasLength(1));
  });

  test('없는 id는 null을 돌려준다', () {
    expect(store.findById('missing'), isNull);
  });
}
