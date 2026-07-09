import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/data/models/nearby_survival_item.dart';
import 'package:relink_app/services/nearby_service.dart';

void main() {
  test('encodes and decodes hello payload', () {
    final sentAt = DateTime.utc(2026, 7, 9, 6);
    final hello = HelloPayload(
      senderDeviceId: 'device-a',
      sentAt: sentAt,
      message: 'hello from RE:LINK',
    );

    final decoded = decodeNearbyBytes(
      'endpoint-a',
      Uint8List.fromList(utf8.encode(hello.encode())),
    );

    expect(decoded.error, isNull);
    expect(decoded.hello, isNotNull);
    expect(decoded.hello!.senderDeviceId, 'device-a');
    expect(decoded.hello!.sentAt, sentAt);
    expect(decoded.hello!.message, 'hello from RE:LINK');
  });

  test('keeps invalid json from crashing payload handling', () {
    final decoded = decodeNearbyBytes(
      'endpoint-a',
      Uint8List.fromList(utf8.encode('not-json')),
    );

    expect(decoded.isValidJson, isFalse);
    expect(decoded.hello, isNull);
    expect(decoded.error, isNotNull);
  });

  test('encodes and decodes exchange request payload', () {
    final sentAt = DateTime.utc(2026, 7, 9, 7);
    final request = ExchangeRequestPayload(
      senderDeviceId: 'device-a',
      senderName: 'RELINK-123456',
      sentAt: sentAt,
    );

    final decoded = decodeNearbyBytes(
      'endpoint-a',
      Uint8List.fromList(utf8.encode(request.encode())),
    );

    expect(decoded.error, isNull);
    expect(decoded.exchangeRequest, isNotNull);
    expect(decoded.exchangeRequest!.senderDeviceId, 'device-a');
    expect(decoded.exchangeRequest!.senderName, 'RELINK-123456');
    expect(decoded.exchangeRequest!.sentAt, sentAt);
  });

  test('encodes and decodes QR exchange request metadata', () {
    final request = ExchangeRequestPayload(
      senderDeviceId: 'device-b',
      senderName: 'RELINK-654321',
      sentAt: DateTime.utc(2026, 7, 10, 7),
      exchangeMode: 'QR',
      exchangeToken: 'token-123',
    );

    final decoded = decodeNearbyBytes(
      'endpoint-b',
      Uint8List.fromList(utf8.encode(request.encode())),
    );

    expect(decoded.error, isNull);
    expect(decoded.exchangeRequest, isNotNull);
    expect(decoded.exchangeRequest!.isQrExchange, isTrue);
    expect(decoded.exchangeRequest!.exchangeMode, 'QR');
    expect(decoded.exchangeRequest!.exchangeToken, 'token-123');
  });

  test('encodes and decodes accepted exchange response payload', () {
    final sentAt = DateTime.utc(2026, 7, 9, 8);
    final response = ExchangeResponsePayload(
      senderDeviceId: 'device-b',
      senderName: 'RELINK-654321',
      sentAt: sentAt,
      accepted: true,
    );

    final decoded = decodeNearbyBytes(
      'endpoint-b',
      Uint8List.fromList(utf8.encode(response.encode())),
    );

    expect(decoded.error, isNull);
    expect(decoded.exchangeResponse, isNotNull);
    expect(decoded.exchangeResponse!.accepted, isTrue);
    expect(decoded.exchangeResponse!.senderDeviceId, 'device-b');
  });

  test('encodes and decodes SOS request payload', () {
    final sentAt = DateTime.utc(2026, 7, 10, 10);
    final request = SosRequestPayload(
      requestId: 'request-1',
      senderDeviceId: 'device-a',
      senderName: '이도연님',
      sentAt: sentAt,
      message: '도움이 필요합니다.',
      latitude: 37.1,
      longitude: 127.2,
    );

    final decoded = decodeNearbyBytes(
      'endpoint-a',
      Uint8List.fromList(utf8.encode(request.encode())),
    );

    expect(decoded.error, isNull);
    expect(decoded.sosRequest, isNotNull);
    expect(decoded.sosRequest!.requestId, 'request-1');
    expect(decoded.sosRequest!.senderName, '이도연님');
    expect(decoded.sosRequest!.sentAt, sentAt);
    expect(decoded.sosRequest!.message, '도움이 필요합니다.');
    expect(decoded.sosRequest!.latitude, 37.1);
    expect(decoded.sosRequest!.longitude, 127.2);
  });

  test('encodes and decodes survival sync payload', () {
    final updatedAt = DateTime.utc(2026, 7, 9, 9);
    final sync = SurvivalSyncPayload(
      senderDeviceId: 'device-a',
      senderName: 'RELINK-123456',
      sentAt: updatedAt,
      items: [
        SurvivalInfoItem(
          id: 'water-1',
          type: SurvivalInfoType.water,
          title: '식수 위치',
          description: '정문 근처',
          updatedAt: updatedAt,
          sourceDeviceId: 'device-a',
          latitude: 37.1,
          longitude: 127.2,
        ),
      ],
    );

    final decoded = decodeNearbyBytes(
      'endpoint-a',
      Uint8List.fromList(utf8.encode(sync.encode())),
    );

    expect(decoded.error, isNull);
    expect(decoded.survivalSync, isNotNull);
    expect(decoded.survivalSync!.items, hasLength(1));
    expect(decoded.survivalSync!.items.first.type, SurvivalInfoType.water);
    expect(decoded.survivalSync!.items.first.latitude, 37.1);
  });
}
