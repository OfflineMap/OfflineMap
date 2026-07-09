import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:relink_app/data/local/local_survival_store.dart';
import 'package:relink_app/data/models/survival_info.dart';
import 'package:relink_app/data/models/sync_payload.dart';
import 'package:relink_app/data/sync/merge_policy.dart';
import 'package:relink_app/data/sync/payload_codec.dart';
import 'package:relink_app/data/sync/sync_manager.dart';
import 'package:relink_app/services/trust_score_service.dart';

import '../../helpers/model_factory.dart';

void main() {
  late Directory tempDir;
  late Box<Map<dynamic, dynamic>> box;
  late LocalSurvivalStore store;
  late SyncManager manager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('relink_sync_test');
    Hive.init(tempDir.path);
    box = await Hive.openBox<Map<dynamic, dynamic>>('survival_infos_test');
    store = LocalSurvivalStore(box);
    const trust = TrustScoreService();
    manager = SyncManager(
      store: store,
      mergePolicy: MergePolicy(recomputeTrust: trust.recompute),
      codec: const PayloadCodec(),
    );
  });

  tearDown(() async {
    await box.deleteFromDisk();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('buildFullSync는 로컬 전체를 담는다', () async {
    await store.save(makeResource());
    await store.save(makeResource(id: 'food-test-001', type: SurvivalInfoType.food));
    final payload = manager.buildFullSync('device-a');
    expect(payload.payloadType, SyncPayloadType.fullSync);
    expect(payload.senderDeviceId, 'device-a');
    expect(payload.items, hasLength(2));
  });

  test('buildStatusUpdate는 변경된 item만 담는다', () {
    final changed = makeResource(status: SurvivalStatus.depleted);
    final payload = manager.buildStatusUpdate('device-a', changed);
    expect(payload.payloadType, SyncPayloadType.statusUpdate);
    expect(payload.items.single.id, changed.id);
  });

  test('applyIncoming은 신규 저장과 갱신을 집계한다', () async {
    await store.save(makeResource(updatedAt: '2026-07-09T06:00:00.000Z'));

    final incoming = SyncPayload(
      payloadId: 'sync-1',
      payloadType: SyncPayloadType.fullSync,
      senderDeviceId: 'device-b',
      sentAt: '2026-07-09T07:00:00.000Z',
      items: [
        // 기존보다 최신 → updated
        makeResource(
          updatedAt: '2026-07-09T07:00:00.000Z',
          status: SurvivalStatus.depleted,
        ),
        // 새 id → added
        makeResource(id: 'food-test-001', type: SurvivalInfoType.food),
      ],
    );

    final result = await manager.applyIncoming(incoming);
    expect(result.added, 1);
    expect(result.updated, 1);
    expect(store.getAll(), hasLength(2));
    expect(
      store.findById('water-test-001')!.status,
      SurvivalStatus.depleted,
    );
  });

  test('오래된 수신 데이터는 로컬을 바꾸지 않는다', () async {
    await store.save(makeResource(updatedAt: '2026-07-09T07:00:00.000Z'));

    final incoming = SyncPayload(
      payloadId: 'sync-2',
      payloadType: SyncPayloadType.statusUpdate,
      senderDeviceId: 'device-b',
      sentAt: '2026-07-09T07:10:00.000Z',
      items: [
        makeResource(
          updatedAt: '2026-07-09T06:00:00.000Z',
          status: SurvivalStatus.falseInfo,
        ),
      ],
    );

    final result = await manager.applyIncoming(incoming);
    expect(result.kept, 1);
    expect(
      store.findById('water-test-001')!.status,
      SurvivalStatus.available,
    );
  });
}
