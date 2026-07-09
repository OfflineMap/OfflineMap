import 'survival_info.dart';

/// type=DANGER 생존 정보 (docs/data-schema.md Danger 추가 필드)
class DangerInfo extends SurvivalInfo {
  const DangerInfo({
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
    this.dangerLevel,
  }) : super(type: SurvivalInfoType.danger);

  /// LOW/MEDIUM/HIGH
  final String? dangerLevel;

  factory DangerInfo.fromJson(Map<String, dynamic> json) {
    final common = readCommonFields(json);
    return DangerInfo(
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
      dangerLevel: json['dangerLevel'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        if (dangerLevel != null) 'dangerLevel': dangerLevel,
      };

  @override
  DangerInfo copyWithMeta({
    String? updatedAt,
    String? verifiedAt,
    int? verificationCount,
    int? trustScore,
    SurvivalStatus? status,
  }) {
    return DangerInfo(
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
      dangerLevel: dangerLevel,
    );
  }
}
