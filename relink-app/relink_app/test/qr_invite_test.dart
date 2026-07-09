import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/features/qr/qr_invite.dart';
import 'package:relink_app/services/nearby_service.dart';

void main() {
  test('encodes and decodes RE:LINK QR invite', () {
    final now = DateTime.utc(2026, 7, 10, 8);
    final invite = RelinkQrInvite(
      serviceId: relinkNearbyServiceId,
      inviterDeviceId: 'device-a',
      inviterName: 'RELINK-111111',
      exchangeToken: 'token-123',
      createdAt: now,
      expiresAt: now.add(const Duration(minutes: 5)),
    );

    final decoded = RelinkQrInvite.decode(invite.encode());

    expect(decoded.serviceId, relinkNearbyServiceId);
    expect(decoded.inviterDeviceId, 'device-a');
    expect(decoded.inviterName, 'RELINK-111111');
    expect(decoded.exchangeToken, 'token-123');
    expect(decoded.createdAt, now);
    expect(decoded.expiresAt, now.add(const Duration(minutes: 5)));
  });

  test('rejects non RE:LINK QR payload', () {
    expect(
      () => RelinkQrInvite.decode('{"type":"OTHER"}'),
      throwsFormatException,
    );
  });

  test('detects expired invite', () {
    final now = DateTime.utc(2026, 7, 10, 8);
    final invite = RelinkQrInvite(
      serviceId: relinkNearbyServiceId,
      inviterDeviceId: 'device-a',
      inviterName: 'RELINK-111111',
      exchangeToken: 'token-123',
      createdAt: now.subtract(const Duration(minutes: 10)),
      expiresAt: now.subtract(const Duration(minutes: 5)),
    );

    expect(invite.isExpired(now), isTrue);
  });
}
