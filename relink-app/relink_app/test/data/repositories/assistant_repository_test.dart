import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:relink_app/data/local/local_survival_store.dart';
import 'package:relink_app/data/models/survival_info.dart';
import 'package:relink_app/data/repositories/assistant_repository.dart';
import 'package:relink_app/services/ai_rule_service.dart';
import 'package:relink_app/services/guide_service.dart';

import '../../helpers/model_factory.dart';

void main() {
  late Directory tempDir;
  late Box<Map<dynamic, dynamic>> box;
  late AssistantRepository repository;
  late LocalSurvivalStore store;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('relink_assistant_test');
    Hive.init(tempDir.path);
    box = await Hive.openBox<Map<dynamic, dynamic>>('survival_infos_test');
    store = LocalSurvivalStore(box);
    repository = AssistantRepository(
      store: store,
      ai: const AiRuleService(),
      guide: const GuideService(),
    );
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('needs와 일치하는 정보를 가까운 순으로 추천한다', () async {
    await store.save(makeResource(id: 'water-far', x: 0.9, y: 0.9));
    await store.save(makeResource(id: 'water-near', x: 0.1, y: 0.1));
    await store.save(makeResource(
      id: 'food-1',
      type: SurvivalInfoType.food,
      x: 0.1,
      y: 0.1,
    ));

    final response = repository.recommend(input: '물이 필요해요', x: 0.0, y: 0.0);

    expect(response.analysis.needs, contains('WATER'));
    expect(response.recommendations.map((r) => r.info.id).toList(),
        ['water-near', 'water-far']);
    expect(response.guides, isNotEmpty);
  });

  test('DEPLETED 정보는 가까워도 후순위로 밀린다', () async {
    await store.save(makeResource(
      id: 'water-depleted-near',
      x: 0.1,
      y: 0.1,
      status: SurvivalStatus.depleted,
    ));
    await store.save(makeResource(id: 'water-available-far', x: 0.8, y: 0.8));

    final response = repository.recommend(input: '식수 있는 곳', x: 0.0, y: 0.0);

    expect(response.recommendations.first.info.id, 'water-available-far');
  });

  test('일치하는 정보가 없으면 추천이 비어 있다', () async {
    final response = repository.recommend(input: '안녕하세요', x: 0.5, y: 0.5);
    expect(response.recommendations, isEmpty);
    expect(response.guides, isEmpty);
  });
}
