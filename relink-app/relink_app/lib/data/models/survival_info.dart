import 'danger_info.dart';
import 'resource_info.dart';
import 'shelter_info.dart';
import 'sos_request.dart';

/// docs/data-schema.md의 SurvivalInfoType. wire 값은 대문자 문자열.
enum SurvivalInfoType {
  sos,
  water,
  food,
  medicine,
  danger,
  shelter;

  String get wire => name.toUpperCase();

  static SurvivalInfoType? fromWire(String? value) {
    if (value == null) return null;
    for (final type in values) {
      if (type.wire == value) return type;
    }
    return null;
  }
}

/// docs/data-schema.md의 SurvivalStatus.
enum SurvivalStatus {
  available,
  needsCheck,
  depleted,
  falseInfo,
  resolved;

  String get wire => switch (this) {
        available => 'AVAILABLE',
        needsCheck => 'NEEDS_CHECK',
        depleted => 'DEPLETED',
        falseInfo => 'FALSE_INFO',
        resolved => 'RESOLVED',
      };

  static SurvivalStatus? fromWire(String? value) {
    if (value == null) return null;
    for (final status in values) {
      if (status.wire == value) return status;
    }
    return null;
  }
}

/// docs/data-schema.md의 Urgency.
enum Urgency {
  low,
  medium,
  high,
  critical;

  String get wire => name.toUpperCase();

  static Urgency? fromWire(String? value) {
    if (value == null) return null;
    for (final urgency in values) {
      if (urgency.wire == value) return urgency;
    }
    return null;
  }
}

/// 모든 생존 정보의 공통 필드. 타입별 추가 필드는 하위 클래스가 가진다.
abstract class SurvivalInfo {
  const SurvivalInfo({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.x,
    required this.y,
    required this.sourceDeviceId,
    required this.createdAt,
    required this.updatedAt,
    required this.verifiedAt,
    required this.verificationCount,
    required this.trustScore,
    required this.status,
  });

  final String id;
  final SurvivalInfoType type;
  final String title;
  final String description;
  final double x;
  final double y;
  final String sourceDeviceId;
  final String createdAt;
  final String updatedAt;
  final String verifiedAt;
  final int verificationCount;
  final int trustScore;
  final SurvivalStatus status;

  /// 상태 갱신·병합에 필요한 공통 메타 필드만 바꾼 사본을 만든다.
  SurvivalInfo copyWithMeta({
    String? updatedAt,
    String? verifiedAt,
    int? verificationCount,
    int? trustScore,
    SurvivalStatus? status,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.wire,
        'title': title,
        'description': description,
        'x': x,
        'y': y,
        'sourceDeviceId': sourceDeviceId,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'verifiedAt': verifiedAt,
        'verificationCount': verificationCount,
        'trustScore': trustScore,
        'status': status.wire,
      };

  /// type 필드로 하위 클래스를 골라 파싱한다.
  /// 필수 필드가 없거나 값이 잘못되면 [FormatException]을 던진다.
  static SurvivalInfo fromJson(Map<String, dynamic> json) {
    final type = SurvivalInfoType.fromWire(json['type'] as String?);
    if (type == null) {
      throw FormatException('unknown survival info type: ${json['type']}');
    }
    return switch (type) {
      SurvivalInfoType.sos => SosRequest.fromJson(json),
      SurvivalInfoType.water ||
      SurvivalInfoType.food ||
      SurvivalInfoType.medicine =>
        ResourceInfo.fromJson(json),
      SurvivalInfoType.danger => DangerInfo.fromJson(json),
      SurvivalInfoType.shelter => ShelterInfo.fromJson(json),
    };
  }
}

/// 공통 필수 필드를 검증하며 꺼낸다. 하위 클래스 fromJson에서 사용한다.
({
  String id,
  SurvivalInfoType type,
  String title,
  String description,
  double x,
  double y,
  String sourceDeviceId,
  String createdAt,
  String updatedAt,
  String verifiedAt,
  int verificationCount,
  int trustScore,
  SurvivalStatus status,
}) readCommonFields(Map<String, dynamic> json) {
  String requireString(String key) {
    final value = json[key];
    if (value is! String || value.isEmpty) {
      throw FormatException('missing required field: $key');
    }
    return value;
  }

  double requireDouble(String key) {
    final value = json[key];
    if (value is num) return value.toDouble();
    throw FormatException('missing required field: $key');
  }

  int requireInt(String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw FormatException('missing required field: $key');
  }

  final type = SurvivalInfoType.fromWire(requireString('type'));
  if (type == null) {
    throw FormatException('unknown survival info type: ${json['type']}');
  }
  final status = SurvivalStatus.fromWire(requireString('status'));
  if (status == null) {
    throw FormatException('unknown survival status: ${json['status']}');
  }

  // 상세 설명은 비워둘 수 있는 필드라 빈 문자열을 허용한다.
  final rawDescription = json['description'];

  return (
    id: requireString('id'),
    type: type,
    title: requireString('title'),
    description: rawDescription is String ? rawDescription : '',
    x: requireDouble('x'),
    y: requireDouble('y'),
    sourceDeviceId: requireString('sourceDeviceId'),
    createdAt: requireString('createdAt'),
    updatedAt: requireString('updatedAt'),
    verifiedAt: requireString('verifiedAt'),
    verificationCount: requireInt('verificationCount'),
    trustScore: requireInt('trustScore'),
    status: status,
  );
}
