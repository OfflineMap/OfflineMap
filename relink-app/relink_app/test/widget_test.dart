import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:relink_app/data/local/local_survival_store.dart';
import 'package:relink_app/data/repositories/survival_repository.dart';
import 'package:relink_app/features/map/info_register_screen.dart';
import 'package:relink_app/features/map/widgets/category_map_pin.dart';
import 'package:relink_app/features/map/widgets/survival_info_sheet.dart';
import 'package:relink_app/services/trust_score_service.dart';

void main() {
  late Directory tempDir;
  late Box<Map<dynamic, dynamic>> box;
  late SurvivalRepository repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('relink_widget_test');
    Hive.init(tempDir.path);
    box = await Hive.openBox<Map<dynamic, dynamic>>('survival_infos_test');
    repository = SurvivalRepository(
      store: LocalSurvivalStore(box),
      trust: const TrustScoreService(),
      deviceId: 'widget-test-device',
    );
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  testWidgets('정보 등록 화면은 필수 입력 UI를 표시한다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: InfoRegisterScreen(repository: repository)),
    );

    expect(find.text('정보 등록'), findsOneWidget);
    expect(find.text('카테고리 선택'), findsOneWidget);
    expect(find.text('정보 제목'), findsOneWidget);
    expect(find.text('상세 설명'), findsOneWidget);
    expect(find.text('현재 상태'), findsOneWidget);
    expect(find.text('식수'), findsOneWidget);
  });

  testWidgets('생존 정보 시트는 신뢰도와 CRUD 액션을 표시한다', (tester) async {
    const item = SurvivalSheetItem(
      id: 'water-1',
      title: '대구 식수대',
      statusLabel: '좋음',
      address: '현재 지도 기준 x 50%, y 50%',
      description: '사용 가능',
      category: MapPinCategory.water,
      trustScore: 64,
      updatedAt: '2026-07-10T00:00:00.000Z',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 640,
            child: SurvivalInfoSheet(items: [item], expandedItem: item),
          ),
        ),
      ),
    );

    expect(find.text('대구 식수대'), findsOneWidget);
    expect(find.textContaining('신뢰도 64%'), findsOneWidget);
    expect(find.text('수정'), findsOneWidget);
    expect(find.text('재확인'), findsOneWidget);
    expect(find.text('삭제'), findsOneWidget);
  });
}
