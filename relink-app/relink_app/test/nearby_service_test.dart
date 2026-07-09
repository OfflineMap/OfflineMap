import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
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
}
