import 'survival_info.dart';

/// docs/data-schema.md의 SyncPayloadType. HELLO는 enum에 넣지 않는다.
enum SyncPayloadType {
  fullSync,
  deltaSync,
  sosSync,
  resourceSync,
  statusUpdate;

  String get wire => switch (this) {
        fullSync => 'FULL_SYNC',
        deltaSync => 'DELTA_SYNC',
        sosSync => 'SOS_SYNC',
        resourceSync => 'RESOURCE_SYNC',
        statusUpdate => 'STATUS_UPDATE',
      };

  static SyncPayloadType? fromWire(String? value) {
    if (value == null) return null;
    for (final type in values) {
      if (type.wire == value) return type;
    }
    return null;
  }
}

/// Nearby로 교환하는 동기화 envelope (docs/payload-spec.md)
class SyncPayload {
  const SyncPayload({
    required this.payloadId,
    required this.payloadType,
    required this.senderDeviceId,
    required this.sentAt,
    required this.items,
  });

  final String payloadId;
  final SyncPayloadType payloadType;
  final String senderDeviceId;
  final String sentAt;
  final List<SurvivalInfo> items;

  Map<String, dynamic> toJson() => {
        'payloadId': payloadId,
        'payloadType': payloadType.wire,
        'senderDeviceId': senderDeviceId,
        'sentAt': sentAt,
        'items': items.map((item) => item.toJson()).toList(),
      };
}
