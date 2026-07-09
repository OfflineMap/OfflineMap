enum SurvivalInfoType { rescueRequest, water, food, medicine, danger, shelter }

extension SurvivalInfoTypeWireName on SurvivalInfoType {
  String get wireName {
    switch (this) {
      case SurvivalInfoType.rescueRequest:
        return 'SOS';
      case SurvivalInfoType.water:
        return 'WATER';
      case SurvivalInfoType.food:
        return 'FOOD';
      case SurvivalInfoType.medicine:
        return 'MEDICINE';
      case SurvivalInfoType.danger:
        return 'DANGER';
      case SurvivalInfoType.shelter:
        return 'SHELTER';
    }
  }

  String get label {
    switch (this) {
      case SurvivalInfoType.rescueRequest:
        return '구조 요청';
      case SurvivalInfoType.water:
        return '식수 위치';
      case SurvivalInfoType.food:
        return '식량 위치';
      case SurvivalInfoType.medicine:
        return '의약품';
      case SurvivalInfoType.danger:
        return '위험 지역';
      case SurvivalInfoType.shelter:
        return '대피소';
    }
  }
}

SurvivalInfoType survivalInfoTypeFromWireName(String wireName) {
  for (final type in SurvivalInfoType.values) {
    if (type.wireName == wireName) {
      return type;
    }
  }
  throw FormatException('unknown survival info type: $wireName');
}

class SurvivalInfoItem {
  const SurvivalInfoItem({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.updatedAt,
    required this.sourceDeviceId,
    this.latitude,
    this.longitude,
  });

  final String id;
  final SurvivalInfoType type;
  final String title;
  final String description;
  final DateTime updatedAt;
  final String sourceDeviceId;
  final double? latitude;
  final double? longitude;

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.wireName,
    'title': title,
    'description': description,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'sourceDeviceId': sourceDeviceId,
    'latitude': latitude,
    'longitude': longitude,
  };

  factory SurvivalInfoItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final type = json['type'];
    final title = json['title'];
    final description = json['description'];
    final updatedAt = json['updatedAt'];
    final sourceDeviceId = json['sourceDeviceId'];

    if (id is! String ||
        type is! String ||
        title is! String ||
        description is! String ||
        updatedAt is! String ||
        sourceDeviceId is! String) {
      throw const FormatException('invalid survival info item');
    }

    return SurvivalInfoItem(
      id: id,
      type: survivalInfoTypeFromWireName(type),
      title: title,
      description: description,
      updatedAt: DateTime.parse(updatedAt).toUtc(),
      sourceDeviceId: sourceDeviceId,
      latitude: _optionalDouble(json['latitude']),
      longitude: _optionalDouble(json['longitude']),
    );
  }

  static double? _optionalDouble(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value.toDouble();
    }
    if (value is double) {
      return value;
    }
    throw const FormatException('invalid coordinate');
  }
}
