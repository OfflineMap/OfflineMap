import '../local/local_survival_store.dart';
import '../models/survival_info.dart';
import '../models/sync_payload.dart';
import 'merge_policy.dart';
import 'payload_codec.dart';

/// 병합 결과 요약. UI 스낵바/로그 표시에 쓴다.
class SyncResult {
  const SyncResult({
    required this.added,
    required this.updated,
    required this.kept,
    required this.skipped,
    required this.conflictLogs,
  });

  final int added;
  final int updated;
  final int kept;
  final int skipped;
  final List<String> conflictLogs;

  int get totalReceived => added + updated + kept + skipped;
}

/// 송신 payload 생성과 수신 payload 병합 (docs/sync-policy.md)
class SyncManager {
  SyncManager({
    required this._store,
    required this._mergePolicy,
    required this._codec,
  });

  final LocalSurvivalStore _store;
  final MergePolicy _mergePolicy;
  final PayloadCodec _codec;

  /// 로컬 전체를 담은 FULL_SYNC payload를 만든다.
  SyncPayload buildFullSync(String deviceId) {
    return _codec.buildEnvelope(
      payloadType: SyncPayloadType.fullSync,
      senderDeviceId: deviceId,
      items: _store.getAll(),
    );
  }

  /// 변경된 item만 담은 STATUS_UPDATE payload를 만든다.
  SyncPayload buildStatusUpdate(String deviceId, SurvivalInfo changed) {
    return _codec.buildEnvelope(
      payloadType: SyncPayloadType.statusUpdate,
      senderDeviceId: deviceId,
      items: [changed],
    );
  }

  /// 수신 payload의 items를 로컬 DB에 병합한다.
  Future<SyncResult> applyIncoming(SyncPayload payload) async {
    var added = 0;
    var updated = 0;
    var kept = 0;
    var skipped = 0;
    final conflictLogs = <String>[];

    for (final incoming in payload.items) {
      final decision = _mergePolicy.merge(_store.findById(incoming.id), incoming);
      switch (decision.action) {
        case MergeAction.saved:
          await _store.save(decision.result!);
          added++;
        case MergeAction.updated:
          await _store.save(decision.result!);
          updated++;
        case MergeAction.kept:
          kept++;
        case MergeAction.skipped:
          skipped++;
      }
      if (decision.conflictLog != null) {
        conflictLogs.add(decision.conflictLog!);
      }
    }

    return SyncResult(
      added: added,
      updated: updated,
      kept: kept,
      skipped: skipped,
      conflictLogs: conflictLogs,
    );
  }
}
