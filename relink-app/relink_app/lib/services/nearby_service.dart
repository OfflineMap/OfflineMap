import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:nearby_connections/nearby_connections.dart';

const relinkNearbyServiceId = 'org.relink.app.nearby';

class NearbyEndpoint {
  const NearbyEndpoint({
    required this.id,
    required this.name,
    required this.serviceId,
  });

  final String id;
  final String name;
  final String serviceId;
}

class HelloPayload {
  const HelloPayload({
    required this.senderDeviceId,
    required this.sentAt,
    required this.message,
  });

  static const type = 'HELLO';

  final String senderDeviceId;
  final DateTime sentAt;
  final String message;

  Map<String, Object> toJson() => {
    'payloadType': type,
    'senderDeviceId': senderDeviceId,
    'sentAt': sentAt.toUtc().toIso8601String(),
    'message': message,
  };

  String encode() => jsonEncode(toJson());

  factory HelloPayload.fromJson(Map<String, dynamic> json) {
    final payloadType = json['payloadType'];
    final senderDeviceId = json['senderDeviceId'];
    final sentAt = json['sentAt'];
    final message = json['message'];

    if (payloadType != type ||
        senderDeviceId is! String ||
        sentAt is! String ||
        message is! String) {
      throw const FormatException('invalid hello payload');
    }

    return HelloPayload(
      senderDeviceId: senderDeviceId,
      sentAt: DateTime.parse(sentAt).toUtc(),
      message: message,
    );
  }
}

class NearbyDecodedPayload {
  const NearbyDecodedPayload({
    required this.endpointId,
    required this.text,
    required this.json,
    required this.hello,
    required this.error,
  });

  final String endpointId;
  final String? text;
  final Map<String, dynamic>? json;
  final HelloPayload? hello;
  final String? error;

  bool get isValidJson => json != null;
}

NearbyDecodedPayload decodeNearbyBytes(String endpointId, Uint8List? bytes) {
  if (bytes == null || bytes.isEmpty) {
    return NearbyDecodedPayload(
      endpointId: endpointId,
      text: null,
      json: null,
      hello: null,
      error: 'empty payload',
    );
  }

  try {
    final text = utf8.decode(bytes);
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      return NearbyDecodedPayload(
        endpointId: endpointId,
        text: text,
        json: null,
        hello: null,
        error: 'payload root is not an object',
      );
    }

    HelloPayload? hello;
    if (decoded['payloadType'] == HelloPayload.type) {
      hello = HelloPayload.fromJson(decoded);
    }

    return NearbyDecodedPayload(
      endpointId: endpointId,
      text: text,
      json: decoded,
      hello: hello,
      error: null,
    );
  } on FormatException catch (error) {
    return NearbyDecodedPayload(
      endpointId: endpointId,
      text: null,
      json: null,
      hello: null,
      error: error.message,
    );
  } on Object catch (error) {
    return NearbyDecodedPayload(
      endpointId: endpointId,
      text: null,
      json: null,
      hello: null,
      error: error.toString(),
    );
  }
}

enum NearbyEventType {
  endpointFound,
  endpointLost,
  connectionInitiated,
  connectionResult,
  disconnected,
  payloadReceived,
  payloadTransferUpdate,
  log,
}

class NearbyEvent {
  const NearbyEvent({
    required this.type,
    this.endpoint,
    this.endpointId,
    this.connectionInfo,
    this.status,
    this.payload,
    this.transferUpdate,
    this.message,
  });

  final NearbyEventType type;
  final NearbyEndpoint? endpoint;
  final String? endpointId;
  final ConnectionInfo? connectionInfo;
  final Status? status;
  final NearbyDecodedPayload? payload;
  final PayloadTransferUpdate? transferUpdate;
  final String? message;
}

class NearbyService {
  NearbyService({Nearby? nearby}) : _nearby = nearby ?? Nearby();

  final Nearby _nearby;
  final _events = StreamController<NearbyEvent>.broadcast();

  Stream<NearbyEvent> get events => _events.stream;

  Future<bool> startAdvertising({
    required String deviceName,
    Strategy strategy = Strategy.P2P_CLUSTER,
  }) async {
    try {
      final started = await _nearby.startAdvertising(
        deviceName,
        strategy,
        serviceId: relinkNearbyServiceId,
        onConnectionInitiated: _handleConnectionInitiated,
        onConnectionResult: _handleConnectionResult,
        onDisconnected: _handleDisconnected,
      );
      _log(started ? 'advertising started' : 'advertising did not start');
      return started;
    } on Object catch (error) {
      _log('advertising failed: $error');
      return false;
    }
  }

  Future<bool> startDiscovery({
    required String deviceName,
    Strategy strategy = Strategy.P2P_CLUSTER,
  }) async {
    try {
      final started = await _nearby.startDiscovery(
        deviceName,
        strategy,
        serviceId: relinkNearbyServiceId,
        onEndpointFound: (endpointId, endpointName, serviceId) {
          _events.add(
            NearbyEvent(
              type: NearbyEventType.endpointFound,
              endpoint: NearbyEndpoint(
                id: endpointId,
                name: endpointName,
                serviceId: serviceId,
              ),
            ),
          );
        },
        onEndpointLost: (endpointId) {
          _events.add(
            NearbyEvent(
              type: NearbyEventType.endpointLost,
              endpointId: endpointId,
            ),
          );
        },
      );
      _log(started ? 'discovery started' : 'discovery did not start');
      return started;
    } on Object catch (error) {
      _log('discovery failed: $error');
      return false;
    }
  }

  Future<void> stopAdvertising() async {
    await _nearby.stopAdvertising();
    _log('advertising stopped');
  }

  Future<void> stopDiscovery() async {
    await _nearby.stopDiscovery();
    _log('discovery stopped');
  }

  Future<void> stopAllEndpoints() async {
    await _nearby.stopAllEndpoints();
    _log('all endpoints stopped');
  }

  Future<bool> requestConnection({
    required String deviceName,
    required String endpointId,
  }) async {
    try {
      final requested = await _nearby.requestConnection(
        deviceName,
        endpointId,
        onConnectionInitiated: _handleConnectionInitiated,
        onConnectionResult: _handleConnectionResult,
        onDisconnected: _handleDisconnected,
      );
      _log(requested ? 'connection requested' : 'connection request failed');
      return requested;
    } on Object catch (error) {
      _log('connection request failed: $error');
      return false;
    }
  }

  Future<void> sendHello({
    required String endpointId,
    required String senderDeviceId,
  }) {
    final payload = HelloPayload(
      senderDeviceId: senderDeviceId,
      sentAt: DateTime.now().toUtc(),
      message: 'hello from RE:LINK',
    );
    return sendText(endpointId: endpointId, text: payload.encode());
  }

  Future<void> sendText({
    required String endpointId,
    required String text,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(text));
    await _nearby.sendBytesPayload(endpointId, bytes);
    _log('sent ${bytes.length} bytes');
  }

  Future<void> dispose() async {
    await _nearby.stopAllEndpoints();
    await _events.close();
  }

  void _handleConnectionInitiated(
    String endpointId,
    ConnectionInfo connectionInfo,
  ) {
    _events.add(
      NearbyEvent(
        type: NearbyEventType.connectionInitiated,
        endpointId: endpointId,
        connectionInfo: connectionInfo,
      ),
    );
    _acceptConnection(endpointId);
  }

  Future<void> _acceptConnection(String endpointId) async {
    try {
      final accepted = await _nearby.acceptConnection(
        endpointId,
        onPayLoadRecieved: (payloadEndpointId, payload) {
          _events.add(
            NearbyEvent(
              type: NearbyEventType.payloadReceived,
              endpointId: payloadEndpointId,
              payload: decodeNearbyBytes(payloadEndpointId, payload.bytes),
            ),
          );
        },
        onPayloadTransferUpdate: (payloadEndpointId, update) {
          _events.add(
            NearbyEvent(
              type: NearbyEventType.payloadTransferUpdate,
              endpointId: payloadEndpointId,
              transferUpdate: update,
            ),
          );
        },
      );
      _log(accepted ? 'connection accepted' : 'connection accept failed');
    } on Object catch (error) {
      _log('connection accept failed: $error');
    }
  }

  void _handleConnectionResult(String endpointId, Status status) {
    _events.add(
      NearbyEvent(
        type: NearbyEventType.connectionResult,
        endpointId: endpointId,
        status: status,
      ),
    );
    _log('connection result: ${status.name}');
  }

  void _handleDisconnected(String endpointId) {
    _events.add(
      NearbyEvent(type: NearbyEventType.disconnected, endpointId: endpointId),
    );
    _log('disconnected: $endpointId');
  }

  void _log(String message) {
    _events.add(NearbyEvent(type: NearbyEventType.log, message: message));
  }
}
