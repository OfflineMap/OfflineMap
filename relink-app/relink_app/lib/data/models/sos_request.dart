import 'survival_info.dart';

/// type=SOS 생존 정보 (docs/data-schema.md SOS 추가 필드)
class SosRequest extends SurvivalInfo {
  const SosRequest({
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
    required this.urgency,
    required this.needs,
    required this.vulnerable,
    this.peopleCount,
  }) : super(type: SurvivalInfoType.sos);

  final Urgency urgency;

  /// WATER/FOOD/MEDICINE/DANGER/SHELTER/SOS wire 문자열 목록
  final List<String> needs;
  final bool vulnerable;
  final int? peopleCount;

  factory SosRequest.fromJson(Map<String, dynamic> json) {
    final common = readCommonFields(json);
    final urgency = Urgency.fromWire(json['urgency'] as String?);
    if (urgency == null) {
      throw FormatException('missing required field: urgency');
    }
    final rawNeeds = json['needs'];
    if (rawNeeds is! List) {
      throw const FormatException('missing required field: needs');
    }
    final vulnerable = json['vulnerable'];
    if (vulnerable is! bool) {
      throw const FormatException('missing required field: vulnerable');
    }
    final peopleCount = json['peopleCount'];
    return SosRequest(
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
      urgency: urgency,
      needs: rawNeeds.whereType<String>().toList(),
      vulnerable: vulnerable,
      peopleCount: peopleCount is num ? peopleCount.toInt() : null,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'urgency': urgency.wire,
        'needs': needs,
        'vulnerable': vulnerable,
        if (peopleCount != null) 'peopleCount': peopleCount,
      };

  @override
  SosRequest copyWithMeta({
    String? updatedAt,
    String? verifiedAt,
    int? verificationCount,
    int? trustScore,
    SurvivalStatus? status,
  }) {
    return SosRequest(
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
      urgency: urgency,
      needs: needs,
      vulnerable: vulnerable,
      peopleCount: peopleCount,
    );
  }
}
