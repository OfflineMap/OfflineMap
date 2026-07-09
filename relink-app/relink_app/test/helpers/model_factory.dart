import 'package:relink_app/data/models/resource_info.dart';
import 'package:relink_app/data/models/survival_info.dart';

/// 테스트용 ResourceInfo 생성 헬퍼
ResourceInfo makeResource({
  String id = 'water-test-001',
  SurvivalInfoType type = SurvivalInfoType.water,
  String title = '급수대',
  String updatedAt = '2026-07-09T06:00:00.000Z',
  String verifiedAt = '2026-07-09T06:00:00.000Z',
  int verificationCount = 1,
  int trustScore = 60,
  SurvivalStatus status = SurvivalStatus.available,
  double x = 0.5,
  double y = 0.5,
}) {
  return ResourceInfo(
    id: id,
    type: type,
    title: title,
    description: '테스트 설명',
    x: x,
    y: y,
    sourceDeviceId: 'device-test',
    createdAt: '2026-07-09T06:00:00.000Z',
    updatedAt: updatedAt,
    verifiedAt: verifiedAt,
    verificationCount: verificationCount,
    trustScore: trustScore,
    status: status,
    resourceType: type.wire,
  );
}
