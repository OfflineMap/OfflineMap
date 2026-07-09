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

  /// WATER/FOOD/MEDICINE 자원 등록
  Future<ResourceInfo> createResource({
    required SurvivalInfoType type,
    required String title,
    required String description,
    required double x,
    required double y,
    String? quantityMemo,
  }) async {
    assert(type == SurvivalInfoType.water ||
        type == SurvivalInfoType.food ||
        type == SurvivalInfoType.medicine);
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

  double _clampCoord(double value) => min(1.0, max(0.0, value));
}
