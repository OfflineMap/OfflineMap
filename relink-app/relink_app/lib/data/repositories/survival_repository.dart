import 'dart:math';

import '../../core/utils/id_generator.dart';
import '../../core/utils/time_format.dart';
import '../../services/ai_rule_service.dart';
import '../../services/trust_score_service.dart';
import '../local/local_survival_store.dart';
import '../models/danger_info.dart';
import '../models/resource_info.dart';
import '../models/shelter_info.dart';
import '../models/sos_request.dart';
import '../models/survival_info.dart';

/// 생존 정보 생성/조회/상태 변경 유스케이스 (docs/architecture.md)
/// UI는 Hive box를 직접 만지지 않고 이 repository만 사용한다.
class SurvivalRepository {
  SurvivalRepository({
    required this._store,
    required this._trust,
    required this._deviceId,
  });

  final LocalSurvivalStore _store;
  final TrustScoreService _trust;
  final String _deviceId;

  List<SurvivalInfo> getAll() => _store.getAll();

  List<SurvivalInfo> getActive() {
    final items = _store
        .getAll()
        .where((info) => info.status != SurvivalStatus.falseInfo)
        .where((info) => info.status != SurvivalStatus.resolved)
        .toList();
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  SurvivalInfo? findById(String id) => _store.findById(id);

  Stream<void> watch() => _store.watch();

  /// SOS 생성. AI 분석 결과를 받아 SurvivalInfo type=SOS로 저장한다.
  Future<SosRequest> createSos({
    required String title,
    required String description,
    required double x,
    required double y,
    required SosAnalysis analysis,
  }) async {
    final now = nowUtcIso();
    final sos = SosRequest(
      id: newId('sos'),
      title: title,
      description: description,
      x: _clampCoord(x),
      y: _clampCoord(y),
      sourceDeviceId: _deviceId,
      createdAt: now,
      updatedAt: now,
      verifiedAt: now,
      verificationCount: 1,
      trustScore: _trust.initialScore(TrustSource.sos),
      status: SurvivalStatus.available,
      urgency: analysis.urgency,
      needs: analysis.needs.isEmpty ? const ['SOS'] : analysis.needs,
      vulnerable: analysis.vulnerable,
      peopleCount: analysis.peopleCount,
    );
    await _store.save(sos);
    return sos;
  }

  /// 지도 등록 화면에서 쓰는 공통 생성 API.
  Future<SurvivalInfo> createInfo({
    required SurvivalInfoType type,
    required String title,
    required String description,
    required double x,
    required double y,
    required SurvivalStatus status,
  }) async {
    final now = nowUtcIso();
    final info = _buildInfo(
      id: newId(type.name),
      type: type,
      title: title,
      description: description,
      x: x,
      y: y,
      sourceDeviceId: _deviceId,
      createdAt: now,
      updatedAt: now,
      verifiedAt: now,
      verificationCount: 1,
      trustScore: _trust.initialScore(TrustSource.userCreated),
      status: status,
    );
    final trusted = status == SurvivalStatus.depleted
        ? info.copyWithMeta(trustScore: _trust.recompute(info))
        : info;
    await _store.save(trusted);
    return trusted;
  }

  /// 제목/설명/카테고리/좌표/상태 수정. id와 createdAt은 유지하고 최신 timestamp를 남긴다.
  Future<SurvivalInfo?> updateInfo({
    required String id,
    required SurvivalInfoType type,
    required String title,
    required String description,
    required double x,
    required double y,
    required SurvivalStatus status,
  }) async {
    final existing = _store.findById(id);
    if (existing == null) return null;

    final now = nowUtcIso();
    final updated = _buildInfo(
      id: existing.id,
      type: type,
      title: title,
      description: description,
      x: x,
      y: y,
      sourceDeviceId: existing.sourceDeviceId,
      createdAt: existing.createdAt,
      updatedAt: now,
      verifiedAt: now,
      verificationCount: existing.verificationCount + 1,
      trustScore: existing.trustScore,
      status: status,
    );
    final trusted = updated.copyWithMeta(trustScore: _trust.recompute(updated));
    await _store.save(trusted);
    return trusted;
  }

  /// 공유 동기화를 위해 hard delete 대신 FALSE_INFO tombstone을 남긴다.
  Future<SurvivalInfo?> delete(String id) => markFalseInfo(id);

  /// WATER/FOOD/MEDICINE 자원 등록
  Future<ResourceInfo> createResource({
    required SurvivalInfoType type,
    required String title,
    required String description,
    required double x,
    required double y,
    String? quantityMemo,
  }) async {
    assert(
      type == SurvivalInfoType.water ||
          type == SurvivalInfoType.food ||
          type == SurvivalInfoType.medicine,
    );
    final now = nowUtcIso();
    final resource = ResourceInfo(
      id: newId(type.name),
      type: type,
      title: title,
      description: description,
      x: _clampCoord(x),
      y: _clampCoord(y),
      sourceDeviceId: _deviceId,
      createdAt: now,
      updatedAt: now,
      verifiedAt: now,
      verificationCount: 1,
      trustScore: _trust.initialScore(TrustSource.userCreated),
      status: SurvivalStatus.available,
      resourceType: type.wire,
      quantityMemo: quantityMemo,
    );
    await _store.save(resource);
    return resource;
  }

  Future<DangerInfo> createDanger({
    required String title,
    required String description,
    required double x,
    required double y,
    String? dangerLevel,
  }) async {
    final now = nowUtcIso();
    final danger = DangerInfo(
      id: newId('danger'),
      title: title,
      description: description,
      x: _clampCoord(x),
      y: _clampCoord(y),
      sourceDeviceId: _deviceId,
      createdAt: now,
      updatedAt: now,
      verifiedAt: now,
      verificationCount: 1,
      trustScore: _trust.initialScore(TrustSource.userCreated),
      status: SurvivalStatus.available,
      dangerLevel: dangerLevel,
    );
    await _store.save(danger);
    return danger;
  }

  Future<ShelterInfo> createShelter({
    required String title,
    required String description,
    required double x,
    required double y,
    String? capacityMemo,
  }) async {
    final now = nowUtcIso();
    final shelter = ShelterInfo(
      id: newId('shelter'),
      title: title,
      description: description,
      x: _clampCoord(x),
      y: _clampCoord(y),
      sourceDeviceId: _deviceId,
      createdAt: now,
      updatedAt: now,
      verifiedAt: now,
      verificationCount: 1,
      trustScore: _trust.initialScore(TrustSource.userCreated),
      status: SurvivalStatus.available,
      capacityMemo: capacityMemo,
    );
    await _store.save(shelter);
    return shelter;
  }

  /// 업데이트 버튼 동작 (docs/trust-score-policy.md)

  Future<SurvivalInfo?> markAvailable(String id) =>
      _applyUpdate(id, _trust.markAvailable);

  Future<SurvivalInfo?> reconfirm(String id) =>
      _applyUpdate(id, _trust.reconfirm);

  Future<SurvivalInfo?> markDepleted(String id) =>
      _applyUpdate(id, _trust.markDepleted);

  Future<SurvivalInfo?> markFalseInfo(String id) =>
      _applyUpdate(id, _trust.markFalseInfo);

  Future<SurvivalInfo?> markResolved(String id) =>
      _applyUpdate(id, _trust.markResolved);

  Future<SurvivalInfo?> _applyUpdate(
    String id,
    SurvivalInfo Function(SurvivalInfo info) update,
  ) async {
    final existing = _store.findById(id);
    if (existing == null) return null;
    final updated = update(existing);
    await _store.save(updated);
    return updated;
  }

  SurvivalInfo _buildInfo({
    required String id,
    required SurvivalInfoType type,
    required String title,
    required String description,
    required double x,
    required double y,
    required String sourceDeviceId,
    required String createdAt,
    required String updatedAt,
    required String verifiedAt,
    required int verificationCount,
    required int trustScore,
    required SurvivalStatus status,
  }) {
    final clampedX = _clampCoord(x);
    final clampedY = _clampCoord(y);
    return switch (type) {
      SurvivalInfoType.water ||
      SurvivalInfoType.food ||
      SurvivalInfoType.medicine => ResourceInfo(
        id: id,
        type: type,
        title: title,
        description: description,
        x: clampedX,
        y: clampedY,
        sourceDeviceId: sourceDeviceId,
        createdAt: createdAt,
        updatedAt: updatedAt,
        verifiedAt: verifiedAt,
        verificationCount: verificationCount,
        trustScore: trustScore,
        status: status,
        resourceType: type.wire,
      ),
      SurvivalInfoType.danger => DangerInfo(
        id: id,
        title: title,
        description: description,
        x: clampedX,
        y: clampedY,
        sourceDeviceId: sourceDeviceId,
        createdAt: createdAt,
        updatedAt: updatedAt,
        verifiedAt: verifiedAt,
        verificationCount: verificationCount,
        trustScore: trustScore,
        status: status,
        dangerLevel: status == SurvivalStatus.depleted ? 'HIGH' : null,
      ),
      SurvivalInfoType.shelter => ShelterInfo(
        id: id,
        title: title,
        description: description,
        x: clampedX,
        y: clampedY,
        sourceDeviceId: sourceDeviceId,
        createdAt: createdAt,
        updatedAt: updatedAt,
        verifiedAt: verifiedAt,
        verificationCount: verificationCount,
        trustScore: trustScore,
        status: status,
      ),
      SurvivalInfoType.sos => SosRequest(
        id: id,
        title: title,
        description: description,
        x: clampedX,
        y: clampedY,
        sourceDeviceId: sourceDeviceId,
        createdAt: createdAt,
        updatedAt: updatedAt,
        verifiedAt: verifiedAt,
        verificationCount: verificationCount,
        trustScore: trustScore,
        status: status,
        urgency: Urgency.high,
        needs: const ['SOS'],
        vulnerable: false,
      ),
    };
  }

  double _clampCoord(double value) => min(1.0, max(0.0, value));
}
