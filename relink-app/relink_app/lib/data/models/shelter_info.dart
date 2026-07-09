import 'survival_info.dart';

/// type=SHELTER 생존 정보 (docs/data-schema.md Shelter 추가 필드)
class ShelterInfo extends SurvivalInfo {
  const ShelterInfo({
    required super.id,
    required super.title,
    required super.description,
    required super.x,
    required super.y,
    required super.sourceDeviceId,
    required super.createdAt,
    required super.updatedAt,
    required super.verifiedAt,
    required super.verificationCount,
    required super.trustScore,
    required super.status,
    this.capacityMemo,
  }) : super(type: SurvivalInfoType.shelter);

  final String? capacityMemo;

  factory ShelterInfo.fromJson(Map<String, dynamic> json) {
    final common = readCommonFields(json);
    return ShelterInfo(
      id: common.id,
      title: common.title,
      description: common.description,
      x: common.x,
      y: common.y,
      sourceDeviceId: common.sourceDeviceId,
      createdAt: common.createdAt,
      updatedAt: common.updatedAt,
      verifiedAt: common.verifiedAt,
      verificationCount: common.verificationCount,
      trustScore: common.trustScore,
      status: common.status,
      capacityMemo: json['capacityMemo'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        if (capacityMemo != null) 'capacityMemo': capacityMemo,
      };

  @override
  ShelterInfo copyWithMeta({
    String? updatedAt,
    String? verifiedAt,
    int? verificationCount,
    int? trustScore,
    SurvivalStatus? status,
  }) {
    return ShelterInfo(
      id: id,
      title: title,
      description: description,
      x: x,
      y: y,
      sourceDeviceId: sourceDeviceId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verificationCount: verificationCount ?? this.verificationCount,
      trustScore: trustScore ?? this.trustScore,
      status: status ?? this.status,
      capacityMemo: capacityMemo,
    );
  }
}
