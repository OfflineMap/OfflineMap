import 'dart:convert';

import '../../services/nearby_service.dart';

class RelinkQrInvite {
  const RelinkQrInvite({
    required this.serviceId,
    required this.inviterDeviceId,
    required this.inviterName,
    required this.exchangeToken,
    required this.createdAt,
    required this.expiresAt,
  });

  static const type = 'RELINK_QR_INVITE';
  static const version = 1;

  final String serviceId;
  final String inviterDeviceId;
  final String inviterName;
  final String exchangeToken;
  final DateTime createdAt;
  final DateTime expiresAt;

  bool isExpired([DateTime? now]) {
    return (now ?? DateTime.now().toUtc()).isAfter(expiresAt);
  }

  Map<String, Object> toJson() => {
    'type': type,
    'version': version,
    'serviceId': serviceId,
    'inviterDeviceId': inviterDeviceId,
    'inviterName': inviterName,
    'exchangeToken': exchangeToken,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };

  String encode() => jsonEncode(toJson());

  factory RelinkQrInvite.fromJson(Map<String, dynamic> json) {
    final payloadType = json['type'];
    final payloadVersion = json['version'];
    final serviceId = json['serviceId'];
    final inviterDeviceId = json['inviterDeviceId'];
    final inviterName = json['inviterName'];
    final exchangeToken = json['exchangeToken'];
    final createdAt = json['createdAt'];
    final expiresAt = json['expiresAt'];

    if (payloadType != type ||
        payloadVersion != version ||
        serviceId is! String ||
        inviterDeviceId is! String ||
        inviterName is! String ||
        exchangeToken is! String ||
        createdAt is! String ||
        expiresAt is! String) {
      throw const FormatException('invalid RE:LINK QR invite');
    }

    if (serviceId != relinkNearbyServiceId) {
      throw const FormatException('invalid RE:LINK service id');
    }

    return RelinkQrInvite(
      serviceId: serviceId,
      inviterDeviceId: inviterDeviceId,
      inviterName: inviterName,
      exchangeToken: exchangeToken,
      createdAt: DateTime.parse(createdAt).toUtc(),
      expiresAt: DateTime.parse(expiresAt).toUtc(),
    );
  }

  factory RelinkQrInvite.decode(String text) {
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('QR root is not an object');
    }
    return RelinkQrInvite.fromJson(decoded);
  }
}
