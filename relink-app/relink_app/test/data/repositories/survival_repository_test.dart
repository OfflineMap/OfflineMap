import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:relink_app/data/local/local_survival_store.dart';
import 'package:relink_app/data/models/resource_info.dart';
import 'package:relink_app/data/models/survival_info.dart';
import 'package:relink_app/data/repositories/survival_repository.dart';
import 'package:relink_app/services/trust_score_service.dart';

void main() {
  late Directory tempDir;
  late Box<Map<dynamic, dynamic>> box;
  late LocalSurvivalStore store;
  late SurvivalRepository repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('relink_crud_test');
    Hive.init(tempDir.path);
    box = await Hive.openBox<Map<dynamic, dynamic>>('survival_infos_test');
    store = LocalSurvivalStore(box);
    repository = SurvivalRepository(
      store: store,
      trust: const TrustScoreService(),
      deviceId: 'test-device',
    );
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('createInfo는 사용자 등록 정보를 timestamp와 trustScore 포함해 저장한다', () async {
    final created = await repository.createInfo(
      type: SurvivalInfoType.water,
      title: '대구 시청 식수',
      description: '식수대 사용 가능',
      x: 0.4,
      y: 0.6,
      status: SurvivalStatus.available,
    );

    final found = repository.findById(created.id);

    expect(found, isA<ResourceInfo>());
    expect(found!.title, '대구 시청 식수');
    expect(found.sourceDeviceId, 'test-device');
    expect(found.trustScore, 60);
    expect(found.createdAt, found.updatedAt);
    expect(repository.getActive().map((info) => info.id), contains(created.id));
  });

  test('updateInfo는 기존 id와 createdAt을 유지하고 최신 timestamp로 갱신한다', () async {
    final created = await repository.createInfo(
      type: SurvivalInfoType.food,
      title: '배급소',
      description: '줄이 짧음',
      x: 0.1,
      y: 0.2,
      status: SurvivalStatus.available,
    );

    await Future<void>.delayed(const Duration(milliseconds: 2));
    final updated = await repository.updateInfo(
      id: created.id,
      type: SurvivalInfoType.food,
      title: '배급소 운영 중',
      description: '대기 10분',
      x: 0.3,
      y: 0.4,
      status: SurvivalStatus.needsCheck,
    );

    expect(updated, isNotNull);
    expect(updated!.id, created.id);
    expect(updated.createdAt, created.createdAt);
    expect(updated.updatedAt, isNot(created.updatedAt));
    expect(updated.verifiedAt, updated.updatedAt);
    expect(updated.verificationCount, created.verificationCount + 1);
    expect(updated.status, SurvivalStatus.needsCheck);
    expect(updated.title, '배급소 운영 중');
    expect(updated.x, 0.3);
    expect(updated.y, 0.4);
  });

  test(
    'delete는 hard delete 대신 FALSE_INFO로 soft delete하고 active 목록에서 숨긴다',
    () async {
      final created = await repository.createInfo(
        type: SurvivalInfoType.medicine,
        title: '임시 의료소',
        description: '운영 종료 예정',
        x: 0.7,
        y: 0.8,
        status: SurvivalStatus.available,
      );

      final deleted = await repository.delete(created.id);

      expect(deleted, isNotNull);
      expect(deleted!.status, SurvivalStatus.falseInfo);
      expect(repository.findById(created.id), isNotNull);
      expect(
        repository.getActive().map((info) => info.id),
        isNot(contains(created.id)),
      );
    },
  );
}
