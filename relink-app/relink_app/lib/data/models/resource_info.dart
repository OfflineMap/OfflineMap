import 'survival_info.dart';

/// type=WATER/FOOD/MEDICINE 생존 정보 (docs/data-schema.md Resource 추가 필드)
class ResourceInfo extends SurvivalInfo {
  const ResourceInfo({
    required super.id,
    required super.type,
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
    this.resourceType,
    this.quantityMemo,
  });

  /// WATER/FOOD/MEDICINE wire 문자열. type과 같은 값을 쓴다.
  final String? resourceType;
  final String? quantityMemo;

  factory ResourceInfo.fromJson(Map<String, dynamic> json) {
    final common = readCommonFields(json);
    return ResourceInfo(
      id: common.id,
      type: common.type,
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
      resourceType: json['resourceType'] as String?,
      quantityMemo: json['quantityMemo'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        if (resourceType != null) 'resourceType': resourceType,
        if (quantityMemo != null) 'quantityMemo': quantityMemo,
      };

  @override
  ResourceInfo copyWithMeta({
    String? updatedAt,
    String? verifiedAt,
    int? verificationCount,
    int? trustScore,
    SurvivalStatus? status,
  }) {
    return ResourceInfo(
      id: id,
      type: type,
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
      resourceType: resourceType,
      quantityMemo: quantityMemo,
    );
  }
}
