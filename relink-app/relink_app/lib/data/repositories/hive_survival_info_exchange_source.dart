import '../../core/utils/geo_xy.dart';
import '../../services/trust_score_service.dart';
import '../local/local_survival_store.dart';
import '../models/danger_info.dart';
import '../models/nearby_survival_item.dart' as wire;
import '../models/resource_info.dart';
import '../models/shelter_info.dart';
import '../models/sos_request.dart';
import '../models/survival_info.dart';
import 'survival_info_exchange_source.dart';

/// 블루투스 교환 payload(SurvivalInfoItem)를 로컬 Hive 저장소와 잇는 어댑터.
/// 보낼 때는 저장된 생존 정보를 wire 모델로 바꾸고,
/// 받을 때는 updatedAt이 더 최신인 항목만 우리 모델로 바꿔 저장한다.
class HiveSurvivalInfoExchangeSource implements SurvivalInfoExchangeSource {
  HiveSurvivalInfoExchangeSource({
    required this._store,
    this._trust = const TrustScoreService(),
  });

  final LocalSurvivalStore _store;
  final TrustScoreService _trust;

  @override
  Future<List<wire.SurvivalInfoItem>> loadLocalItems() async {
    return [
      for (final info in _store.getAll())
        wire.SurvivalInfoItem(
          id: info.id,
          type: _toWireType(info.type),
          title: info.title,
          description: info.description,
          updatedAt:
              DateTime.tryParse(info.updatedAt)?.toUtc() ?? DateTime.now().toUtc(),
          sourceDeviceId: info.sourceDeviceId,
          latitude: latLngFromXY(info.x, info.y).latitude,
          longitude: latLngFromXY(info.x, info.y).longitude,
        ),
    ];
  }

  @override
  Future<void> mergeRemoteItems(List<wire.SurvivalInfoItem> items) async {
    for (final item in items) {
      final existing = _store.findById(item.id);
      if (existing != null) {
        final existingUpdatedAt = DateTime.tryParse(existing.updatedAt);
        if (existingUpdatedAt != null &&
            !item.updatedAt.isAfter(existingUpdatedAt)) {
          continue;
        }
      }
      await _store.save(_toSurvivalInfo(item, existing));
    }
  }

  wire.SurvivalInfoType _toWireType(SurvivalInfoType type) {
    return switch (type) {
      SurvivalInfoType.sos => wire.SurvivalInfoType.rescueRequest,
      SurvivalInfoType.water => wire.SurvivalInfoType.water,
      SurvivalInfoType.food => wire.SurvivalInfoType.food,
      SurvivalInfoType.medicine => wire.SurvivalInfoType.medicine,
      SurvivalInfoType.danger => wire.SurvivalInfoType.danger,
      SurvivalInfoType.shelter => wire.SurvivalInfoType.shelter,
    };
  }

  /// wire 모델에 없는 필드는 기존 값이나 기본값으로 채우고,
  /// 좌표는 payload의 위경도를 정규화해 지도에 그대로 고정되게 한다.
  SurvivalInfo _toSurvivalInfo(wire.SurvivalInfoItem item, SurvivalInfo? existing) {
    final updatedAt = item.updatedAt.toUtc().toIso8601String();
    final id = item.id;
    final title = item.title;
    final description = item.description;
    final latitude = item.latitude;
    final longitude = item.longitude;
    final (x, y) = latitude != null && longitude != null
        ? (
            xyFromLatLng(latitude, longitude).x,
            xyFromLatLng(latitude, longitude).y,
          )
        : (existing?.x ?? 0.5, existing?.y ?? 0.5);
    final sourceDeviceId = item.sourceDeviceId;
    final createdAt = existing?.createdAt ?? updatedAt;
    final verificationCount = existing?.verificationCount ?? 1;
    final trustScore = _trust.initialScore(
      TrustSource.received,
      receivedScore: existing?.trustScore,
    );
    final status = existing?.status ?? SurvivalStatus.available;

    return switch (item.type) {
      wire.SurvivalInfoType.rescueRequest => SosRequest(
          id: id,
          title: title,
          description: description,
          x: x,
          y: y,
          sourceDeviceId: sourceDeviceId,
          createdAt: createdAt,
          updatedAt: updatedAt,
          verifiedAt: updatedAt,
          verificationCount: verificationCount,
          trustScore: trustScore,
          status: status,
          urgency: Urgency.medium,
          needs: const ['SOS'],
          vulnerable: false,
        ),
      wire.SurvivalInfoType.water ||
      wire.SurvivalInfoType.food ||
      wire.SurvivalInfoType.medicine =>
        ResourceInfo(
          id: id,
          type: _toResourceType(item.type),
          title: title,
          description: description,
          x: x,
          y: y,
          sourceDeviceId: sourceDeviceId,
          createdAt: createdAt,
          updatedAt: updatedAt,
          verifiedAt: updatedAt,
          verificationCount: verificationCount,
          trustScore: trustScore,
          status: status,
          resourceType: _toResourceType(item.type).wire,
        ),
      wire.SurvivalInfoType.danger => DangerInfo(
          id: id,
          title: title,
          description: description,
          x: x,
          y: y,
          sourceDeviceId: sourceDeviceId,
          createdAt: createdAt,
          updatedAt: updatedAt,
          verifiedAt: updatedAt,
          verificationCount: verificationCount,
          trustScore: trustScore,
          status: status,
        ),
      wire.SurvivalInfoType.shelter => ShelterInfo(
          id: id,
          title: title,
          description: description,
          x: x,
          y: y,
          sourceDeviceId: sourceDeviceId,
          createdAt: createdAt,
          updatedAt: updatedAt,
          verifiedAt: updatedAt,
          verificationCount: verificationCount,
          trustScore: trustScore,
          status: status,
        ),
    };
  }

  SurvivalInfoType _toResourceType(wire.SurvivalInfoType type) {
    return switch (type) {
      wire.SurvivalInfoType.water => SurvivalInfoType.water,
      wire.SurvivalInfoType.food => SurvivalInfoType.food,
      wire.SurvivalInfoType.medicine => SurvivalInfoType.medicine,
      _ => throw ArgumentError('not a resource type: $type'),
    };
  }
}
