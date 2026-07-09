import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/data/models/sos_request.dart';
import 'package:relink_app/data/models/sync_payload.dart';
import 'package:relink_app/data/sync/payload_codec.dart';

import '../../helpers/model_factory.dart';

void main() {
  const codec = PayloadCodec();

  group('hello payload', () {
    test('encode 후 decode하면 HelloDecoded가 나온다', () {
      final raw = codec.encodeHello('device-a');
      final decoded = codec.decode(raw);
      expect(decoded, isA<HelloDecoded>());
      expect((decoded as HelloDecoded).senderDeviceId, 'device-a');
    });
  });

  group('sync payload', () {
    test('encode 후 decode 왕복이 성립한다', () {
      final payload = codec.buildEnvelope(
        payloadType: SyncPayloadType.fullSync,
        senderDeviceId: 'device-a',
        items: [makeResource()],
      );
      final decoded = codec.decode(codec.encodeSync(payload));
      expect(decoded, isA<SyncDecoded>());
      final sync = decoded as SyncDecoded;
      expect(sync.payload.payloadType, SyncPayloadType.fullSync);
      expect(sync.payload.items, hasLength(1));
      expect(sync.payload.items.first.id, 'water-test-001');
      expect(sync.skippedItemCount, 0);
    });

    test('SOS 추가 필드가 왕복 후에도 유지된다', () {
      final sosJson = {
        'id': 'sos-device-b-001',
        'type': 'SOS',
        'title': '구조 요청',
        'description': '3명이 고립됨',
        'x': 0.62,
        'y': 0.44,
        'sourceDeviceId': 'device-b',
        'createdAt': '2026-07-09T06:01:00.000Z',
        'updatedAt': '2026-07-09T06:01:00.000Z',
        'verifiedAt': '2026-07-09T06:01:00.000Z',
        'verificationCount': 1,
        'trustScore': 70,
        'status': 'AVAILABLE',
        'urgency': 'CRITICAL',
        'needs': ['WATER', 'SOS'],
        'vulnerable': true,
        'peopleCount': 3,
      };
      final raw = jsonEncode({
        'payloadId': 'sync-1',
        'payloadType': 'SOS_SYNC',
        'senderDeviceId': 'device-b',
        'sentAt': '2026-07-09T06:02:00.000Z',
        'items': [sosJson],
      });
      final decoded = codec.decode(raw) as SyncDecoded;
      final sos = decoded.payload.items.single as SosRequest;
      expect(sos.urgency.wire, 'CRITICAL');
      expect(sos.needs, ['WATER', 'SOS']);
      expect(sos.vulnerable, isTrue);
      expect(sos.peopleCount, 3);
    });

    test('JSON이 아니면 DecodeFailure', () {
      expect(codec.decode('not json'), isA<DecodeFailure>());
    });

    test('envelope 필수 필드가 없으면 payload 전체를 거부한다', () {
      final raw = jsonEncode({
        'payloadType': 'FULL_SYNC',
        'items': [],
      });
      expect(codec.decode(raw), isA<DecodeFailure>());
    });

    test('필수 필드가 없는 item만 건너뛰고 나머지는 유지한다', () {
      final valid = makeResource().toJson();
      final invalid = {'id': 'broken', 'type': 'WATER'};
      final raw = jsonEncode({
        'payloadId': 'sync-2',
        'payloadType': 'FULL_SYNC',
        'senderDeviceId': 'device-a',
        'sentAt': '2026-07-09T06:00:00.000Z',
        'items': [valid, invalid],
      });
      final decoded = codec.decode(raw) as SyncDecoded;
      expect(decoded.payload.items, hasLength(1));
      expect(decoded.skippedItemCount, 1);
    });
  });
}
