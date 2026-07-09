import 'dart:convert';

import '../../core/constants/app_constants.dart';
import '../../core/utils/id_generator.dart';
import '../../core/utils/time_format.dart';
import '../models/survival_info.dart';
import '../models/sync_payload.dart';

/// decode 결과. HELLO는 SyncPayloadType enum에 넣지 않고 별도로 다룬다.
/// (docs/payload-spec.md)
sealed class DecodedPayload {
  const DecodedPayload();
}

class HelloDecoded extends DecodedPayload {
  const HelloDecoded({
    required this.senderDeviceId,
    required this.sentAt,
    required this.message,
  });

  final String senderDeviceId;
  final String sentAt;
  final String message;
}

class SyncDecoded extends DecodedPayload {
  const SyncDecoded({required this.payload, required this.skippedItemCount});

  final SyncPayload payload;

  /// 필수 필드가 없어 건너뛴 item 수
  final int skippedItemCount;
}

class DecodeFailure extends DecodedPayload {
  const DecodeFailure(this.reason);

  final String reason;
}

/// SyncPayload/hello payload의 JSON 인코딩·디코딩 (docs/payload-spec.md)
class PayloadCodec {
  const PayloadCodec();

  String encodeSync(SyncPayload payload) => jsonEncode(payload.toJson());

  String encodeHello(String senderDeviceId) => jsonEncode({
        'payloadType': 'HELLO',
        'senderDeviceId': senderDeviceId,
        'sentAt': nowUtcIso(),
        'message': AppConstants.helloMessage,
      });

  /// decode 규칙:
  /// - JSON이 아니면 실패
  /// - payloadType=HELLO면 연결 검증 이벤트
  /// - envelope 필수 필드가 없으면 payload 전체 거부
  /// - 필수 필드 없는 item은 해당 item만 건너뜀
  DecodedPayload decode(String raw) {
    final Object? parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException {
      return const DecodeFailure('payload is not valid json');
    }
    if (parsed is! Map<String, dynamic>) {
      return const DecodeFailure('payload is not a json object');
    }

    if (parsed['payloadType'] == 'HELLO') {
      return HelloDecoded(
        senderDeviceId: parsed['senderDeviceId'] as String? ?? '',
        sentAt: parsed['sentAt'] as String? ?? '',
        message: parsed['message'] as String? ?? '',
      );
    }

    final payloadId = parsed['payloadId'];
    final payloadType = SyncPayloadType.fromWire(
      parsed['payloadType'] as String?,
    );
    final senderDeviceId = parsed['senderDeviceId'];
    final sentAt = parsed['sentAt'];
    final rawItems = parsed['items'];
    if (payloadId is! String ||
        payloadType == null ||
        senderDeviceId is! String ||
        sentAt is! String ||
        rawItems is! List) {
      return const DecodeFailure('sync payload envelope is missing fields');
    }

    final items = <SurvivalInfo>[];
    var skipped = 0;
    for (final rawItem in rawItems) {
      if (rawItem is! Map) {
        skipped++;
        continue;
      }
      try {
        items.add(SurvivalInfo.fromJson(Map<String, dynamic>.from(rawItem)));
      } on FormatException {
        skipped++;
      }
    }

    return SyncDecoded(
      payload: SyncPayload(
        payloadId: payloadId,
        payloadType: payloadType,
        senderDeviceId: senderDeviceId,
        sentAt: sentAt,
        items: items,
      ),
      skippedItemCount: skipped,
    );
  }

  /// 전송용 envelope을 만든다.
  SyncPayload buildEnvelope({
    required SyncPayloadType payloadType,
    required String senderDeviceId,
    required List<SurvivalInfo> items,
  }) {
    return SyncPayload(
      payloadId: newId('payload'),
      payloadType: payloadType,
      senderDeviceId: senderDeviceId,
      sentAt: nowUtcIso(),
      items: items,
    );
  }
}
