import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:nearby_connections/nearby_connections.dart';

import '../data/models/nearby_survival_item.dart';

const relinkNearbyServiceId = 'org.relink.app.nearby';
const _nearbyRadioRetryDelay = Duration(milliseconds: 600);
const _nearbyRadioErrorCooldown = Duration(seconds: 2);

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

class ExchangeRequestPayload {
  const ExchangeRequestPayload({
    required this.senderDeviceId,
    required this.senderName,
    required this.sentAt,
    this.exchangeMode,
    this.exchangeToken,
  });

  static const type = 'EXCHANGE_REQUEST';

  final String senderDeviceId;
  final String senderName;
  final DateTime sentAt;
  final String? exchangeMode;
  final String? exchangeToken;

  bool get isQrExchange => exchangeMode == 'QR' && exchangeToken != null;

  Map<String, Object> toJson() {
    final json = <String, Object>{
      'payloadType': type,
      'senderDeviceId': senderDeviceId,
      'senderName': senderName,
      'sentAt': sentAt.toUtc().toIso8601String(),
    };

    final mode = exchangeMode;
    final token = exchangeToken;
    if (mode != null) {
      json['exchangeMode'] = mode;
    }
    if (token != null) {
      json['exchangeToken'] = token;
    }

    return json;
  }

  String encode() => jsonEncode(toJson());

  factory ExchangeRequestPayload.fromJson(Map<String, dynamic> json) {
    final payloadType = json['payloadType'];
    final senderDeviceId = json['senderDeviceId'];
    final senderName = json['senderName'];
    final sentAt = json['sentAt'];
    final exchangeMode = json['exchangeMode'];
    final exchangeToken = json['exchangeToken'];

    if (payloadType != type ||
        senderDeviceId is! String ||
        senderName is! String ||
        sentAt is! String) {
      throw const FormatException('invalid exchange request payload');
    }
    if (exchangeMode != null && exchangeMode is! String) {
      throw const FormatException('invalid exchange mode');
    }
    if (exchangeToken != null && exchangeToken is! String) {
      throw const FormatException('invalid exchange token');
    }

    return ExchangeRequestPayload(
      senderDeviceId: senderDeviceId,
      senderName: senderName,
      sentAt: DateTime.parse(sentAt).toUtc(),
      exchangeMode: exchangeMode,
      exchangeToken: exchangeToken,
    );
  }
}

class ExchangeResponsePayload {
  const ExchangeResponsePayload({
    required this.senderDeviceId,
    required this.senderName,
    required this.sentAt,
    required this.accepted,
  });

  static const type = 'EXCHANGE_RESPONSE';

  final String senderDeviceId;
  final String senderName;
  final DateTime sentAt;
  final bool accepted;

  Map<String, Object> toJson() => {
    'payloadType': type,
    'senderDeviceId': senderDeviceId,
    'senderName': senderName,
    'sentAt': sentAt.toUtc().toIso8601String(),
    'accepted': accepted,
  };

  String encode() => jsonEncode(toJson());

  factory ExchangeResponsePayload.fromJson(Map<String, dynamic> json) {
    final payloadType = json['payloadType'];
    final senderDeviceId = json['senderDeviceId'];
    final senderName = json['senderName'];
    final sentAt = json['sentAt'];
    final accepted = json['accepted'];

    if (payloadType != type ||
        senderDeviceId is! String ||
        senderName is! String ||
        sentAt is! String ||
        accepted is! bool) {
      throw const FormatException('invalid exchange response payload');
    }

    return ExchangeResponsePayload(
      senderDeviceId: senderDeviceId,
      senderName: senderName,
      sentAt: DateTime.parse(sentAt).toUtc(),
      accepted: accepted,
    );
  }
}

class SosRequestPayload {
  const SosRequestPayload({
    required this.requestId,
    required this.senderDeviceId,
    required this.senderName,
    required this.sentAt,
    this.message,
    this.latitude,
    this.longitude,
  });

  static const type = 'SOS_REQUEST';

  final String requestId;
  final String senderDeviceId;
  final String senderName;
  final DateTime sentAt;
  final String? message;
  final double? latitude;
  final double? longitude;

  Map<String, Object> toJson() {
    final json = <String, Object>{
      'payloadType': type,
      'requestId': requestId,
      'senderDeviceId': senderDeviceId,
      'senderName': senderName,
      'sentAt': sentAt.toUtc().toIso8601String(),
    };

    final requestMessage = message;
    final requestLatitude = latitude;
    final requestLongitude = longitude;
    if (requestMessage != null) {
      json['message'] = requestMessage;
    }
    if (requestLatitude != null) {
      json['latitude'] = requestLatitude;
    }
    if (requestLongitude != null) {
      json['longitude'] = requestLongitude;
    }

    return json;
  }

  String encode() => jsonEncode(toJson());

  factory SosRequestPayload.fromJson(Map<String, dynamic> json) {
    final payloadType = json['payloadType'];
    final requestId = json['requestId'];
    final senderDeviceId = json['senderDeviceId'];
    final senderName = json['senderName'];
    final sentAt = json['sentAt'];
    final message = json['message'];
    final latitude = json['latitude'];
    final longitude = json['longitude'];

    if (payloadType != type ||
        requestId is! String ||
        senderDeviceId is! String ||
        senderName is! String ||
        sentAt is! String) {
      throw const FormatException('invalid SOS request payload');
    }
    if (message != null && message is! String) {
      throw const FormatException('invalid SOS request message');
    }
    if (latitude != null && latitude is! num) {
      throw const FormatException('invalid SOS request latitude');
    }
    if (longitude != null && longitude is! num) {
      throw const FormatException('invalid SOS request longitude');
    }

    return SosRequestPayload(
      requestId: requestId,
      senderDeviceId: senderDeviceId,
      senderName: senderName,
      sentAt: DateTime.parse(sentAt).toUtc(),
      message: message,
      latitude: latitude?.toDouble(),
      longitude: longitude?.toDouble(),
    );
  }
}

class SurvivalSyncPayload {
  const SurvivalSyncPayload({
    required this.senderDeviceId,
    required this.senderName,
    required this.sentAt,
    required this.items,
  });

  static const type = 'FULL_SYNC';

  final String senderDeviceId;
  final String senderName;
  final DateTime sentAt;
  final List<SurvivalInfoItem> items;

  Map<String, Object> toJson() => {
    'payloadType': type,
    'senderDeviceId': senderDeviceId,
    'senderName': senderName,
    'sentAt': sentAt.toUtc().toIso8601String(),
    'items': items.map((item) => item.toJson()).toList(growable: false),
  };

  String encode() => jsonEncode(toJson());

  factory SurvivalSyncPayload.fromJson(Map<String, dynamic> json) {
    final payloadType = json['payloadType'];
    final senderDeviceId = json['senderDeviceId'];
    final senderName = json['senderName'];
    final sentAt = json['sentAt'];
    final items = json['items'];

    if (payloadType != type ||
        senderDeviceId is! String ||
        senderName is! String ||
        sentAt is! String ||
        items is! List) {
      throw const FormatException('invalid survival sync payload');
    }

    return SurvivalSyncPayload(
      senderDeviceId: senderDeviceId,
      senderName: senderName,
      sentAt: DateTime.parse(sentAt).toUtc(),
      items: items
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('invalid survival sync item');
            }
            return SurvivalInfoItem.fromJson(item);
          })
          .toList(growable: false),
    );
  }
}

class NearbyDecodedPayload {
  const NearbyDecodedPayload({
    required this.endpointId,
    required this.text,
    required this.json,
    required this.hello,
    required this.exchangeRequest,
    required this.exchangeResponse,
    required this.sosRequest,
    required this.survivalSync,
    required this.error,
  });

  final String endpointId;
  final String? text;
  final Map<String, dynamic>? json;
  final HelloPayload? hello;
  final ExchangeRequestPayload? exchangeRequest;
  final ExchangeResponsePayload? exchangeResponse;
  final SosRequestPayload? sosRequest;
  final SurvivalSyncPayload? survivalSync;
  final String? error;

  bool get isValidJson => json != null;

  String? get payloadType => json?['payloadType'] as String?;
}

NearbyDecodedPayload decodeNearbyBytes(String endpointId, Uint8List? bytes) {
  if (bytes == null || bytes.isEmpty) {
    return NearbyDecodedPayload(
      endpointId: endpointId,
      text: null,
      json: null,
      hello: null,
      exchangeRequest: null,
      exchangeResponse: null,
      sosRequest: null,
      survivalSync: null,
      error: 'empty payload',
    );
  }

  String? text;
  Map<String, dynamic>? decoded;

  try {
    text = utf8.decode(bytes);
    final json = jsonDecode(text);
    if (json is! Map<String, dynamic>) {
      return NearbyDecodedPayload(
        endpointId: endpointId,
        text: text,
        json: null,
        hello: null,
        exchangeRequest: null,
        exchangeResponse: null,
        sosRequest: null,
        survivalSync: null,
        error: 'payload root is not an object',
      );
    }

    decoded = json;
    HelloPayload? hello;
    ExchangeRequestPayload? exchangeRequest;
    ExchangeResponsePayload? exchangeResponse;
    SosRequestPayload? sosRequest;
    SurvivalSyncPayload? survivalSync;

    switch (decoded['payloadType']) {
      case HelloPayload.type:
        hello = HelloPayload.fromJson(decoded);
        break;
      case ExchangeRequestPayload.type:
        exchangeRequest = ExchangeRequestPayload.fromJson(decoded);
        break;
      case ExchangeResponsePayload.type:
        exchangeResponse = ExchangeResponsePayload.fromJson(decoded);
        break;
      case SosRequestPayload.type:
        sosRequest = SosRequestPayload.fromJson(decoded);
        break;
      case SurvivalSyncPayload.type:
        survivalSync = SurvivalSyncPayload.fromJson(decoded);
        break;
    }

    return NearbyDecodedPayload(
      endpointId: endpointId,
      text: text,
      json: decoded,
      hello: hello,
      exchangeRequest: exchangeRequest,
      exchangeResponse: exchangeResponse,
      sosRequest: sosRequest,
      survivalSync: survivalSync,
      error: null,
    );
  } on FormatException catch (error) {
    return NearbyDecodedPayload(
      endpointId: endpointId,
      text: text,
      json: decoded,
      hello: null,
      exchangeRequest: null,
      exchangeResponse: null,
      sosRequest: null,
      survivalSync: null,
      error: error.message,
    );
  } on Object catch (error) {
    return NearbyDecodedPayload(
      endpointId: endpointId,
      text: text,
      json: decoded,
      hello: null,
      exchangeRequest: null,
      exchangeResponse: null,
      sosRequest: null,
      survivalSync: null,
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
  Future<bool>? _advertisingStartInFlight;
  Future<bool>? _discoveryStartInFlight;
  Object? _lastAdvertisingError;
  Object? _lastDiscoveryError;
  DateTime? _lastAdvertisingRadioErrorAt;
  DateTime? _lastDiscoveryRadioErrorAt;
  bool _advertisingActive = false;
  bool _discoveryActive = false;

  Stream<NearbyEvent> get events => _events.stream;

  Future<bool> startAdvertising({
    required String deviceName,
    Strategy strategy = Strategy.P2P_CLUSTER,
  }) {
    if (_advertisingActive) {
      _log('advertising already started');
      return Future.value(true);
    }

    final inFlight = _advertisingStartInFlight;
    if (inFlight != null) {
      _log('advertising start already in progress');
      return inFlight;
    }

    final future = _startAdvertisingWithRecovery(
      deviceName: deviceName,
      strategy: strategy,
    );
    _advertisingStartInFlight = future;
    return future.whenComplete(() {
      _advertisingStartInFlight = null;
    });
  }

  Future<bool> _startAdvertisingWithRecovery({
    required String deviceName,
    required Strategy strategy,
  }) async {
    if (_isRadioCoolingDown(_lastAdvertisingRadioErrorAt)) {
      _log('advertising radio error cooldown');
      return false;
    }

    final started = await _startAdvertisingOnce(
      deviceName: deviceName,
      strategy: strategy,
    );
    if (started || !_lastAdvertisingErrorWas('STATUS_RADIO_ERROR')) {
      return started;
    }

    _lastAdvertisingRadioErrorAt = DateTime.now();
    _log('advertising radio error; resetting Nearby and retrying');
    await _safeStopAdvertising();
    await Future<void>.delayed(_nearbyRadioRetryDelay);

    final retried = await _startAdvertisingOnce(
      deviceName: deviceName,
      strategy: strategy,
    );
    if (!retried && _lastAdvertisingErrorWas('STATUS_RADIO_ERROR')) {
      _lastAdvertisingRadioErrorAt = DateTime.now();
    }
    return retried;
  }

  Future<bool> _startAdvertisingOnce({
    required String deviceName,
    required Strategy strategy,
  }) async {
    try {
      _lastAdvertisingError = null;
      final started = await _nearby.startAdvertising(
        deviceName,
        strategy,
        serviceId: relinkNearbyServiceId,
        onConnectionInitiated: _handleConnectionInitiated,
        onConnectionResult: _handleConnectionResult,
        onDisconnected: _handleDisconnected,
      );
      _advertisingActive = started;
      _log(started ? 'advertising started' : 'advertising did not start');
      return started;
    } on Object catch (error) {
      if (_nearbyErrorContains(error, 'STATUS_ALREADY_ADVERTISING')) {
        _lastAdvertisingError = null;
        _advertisingActive = true;
        _log('advertising already started');
        return true;
      }
      _lastAdvertisingError = error;
      _advertisingActive = false;
      _log('advertising failed: $error');
      return false;
    }
  }

  Future<bool> startDiscovery({
    required String deviceName,
    Strategy strategy = Strategy.P2P_CLUSTER,
  }) {
    if (_discoveryActive) {
      _log('discovery already started');
      return Future.value(true);
    }

    final inFlight = _discoveryStartInFlight;
    if (inFlight != null) {
      _log('discovery start already in progress');
      return inFlight;
    }

    final future = _startDiscoveryWithRecovery(
      deviceName: deviceName,
      strategy: strategy,
    );
    _discoveryStartInFlight = future;
    return future.whenComplete(() {
      _discoveryStartInFlight = null;
    });
  }

  Future<bool> _startDiscoveryWithRecovery({
    required String deviceName,
    required Strategy strategy,
  }) async {
    if (_isRadioCoolingDown(_lastDiscoveryRadioErrorAt)) {
      _log('discovery radio error cooldown');
      return false;
    }

    final started = await _startDiscoveryOnce(
      deviceName: deviceName,
      strategy: strategy,
    );
    if (started || !_lastDiscoveryErrorWas('STATUS_RADIO_ERROR')) {
      return started;
    }

    _lastDiscoveryRadioErrorAt = DateTime.now();
    _log('discovery radio error; resetting Nearby and retrying');
    await _safeStopDiscovery();
    await Future<void>.delayed(_nearbyRadioRetryDelay);

    final retried = await _startDiscoveryOnce(
      deviceName: deviceName,
      strategy: strategy,
    );
    if (!retried && _lastDiscoveryErrorWas('STATUS_RADIO_ERROR')) {
      _lastDiscoveryRadioErrorAt = DateTime.now();
    }
    return retried;
  }

  Future<bool> _startDiscoveryOnce({
    required String deviceName,
    required Strategy strategy,
  }) async {
    try {
      _lastDiscoveryError = null;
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
      _discoveryActive = started;
      _log(started ? 'discovery started' : 'discovery did not start');
      return started;
    } on Object catch (error) {
      if (_nearbyErrorContains(error, 'STATUS_ALREADY_DISCOVERING')) {
        _lastDiscoveryError = null;
        _discoveryActive = true;
        _log('discovery already started');
        return true;
      }
      _lastDiscoveryError = error;
      _discoveryActive = false;
      _log('discovery failed: $error');
      return false;
    }
  }

  Future<void> stopAdvertising() async {
    await _safeStopAdvertising();
    _advertisingActive = false;
    _log('advertising stopped');
  }

  Future<void> stopDiscovery() async {
    await _safeStopDiscovery();
    _discoveryActive = false;
    _log('discovery stopped');
  }

  Future<void> stopAllEndpoints() async {
    await _nearby.stopAllEndpoints();
    _advertisingActive = false;
    _discoveryActive = false;
    _log('all endpoints stopped');
  }

  Future<void> disconnectFromEndpoint(String endpointId) async {
    await _nearby.disconnectFromEndpoint(endpointId);
    _log('endpoint disconnected: $endpointId');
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

  Future<void> sendExchangeRequest({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    String? exchangeMode,
    String? exchangeToken,
  }) {
    final payload = ExchangeRequestPayload(
      senderDeviceId: senderDeviceId,
      senderName: senderName,
      sentAt: DateTime.now().toUtc(),
      exchangeMode: exchangeMode,
      exchangeToken: exchangeToken,
    );
    return sendText(endpointId: endpointId, text: payload.encode());
  }

  Future<void> sendExchangeResponse({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    required bool accepted,
  }) {
    final payload = ExchangeResponsePayload(
      senderDeviceId: senderDeviceId,
      senderName: senderName,
      sentAt: DateTime.now().toUtc(),
      accepted: accepted,
    );
    return sendText(endpointId: endpointId, text: payload.encode());
  }

  Future<void> sendSosRequest({
    required String endpointId,
    required SosRequestPayload request,
  }) {
    return sendText(endpointId: endpointId, text: request.encode());
  }

  Future<void> sendSurvivalSync({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    required List<SurvivalInfoItem> items,
  }) {
    final payload = SurvivalSyncPayload(
      senderDeviceId: senderDeviceId,
      senderName: senderName,
      sentAt: DateTime.now().toUtc(),
      items: items,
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

  Future<void> _safeStopAdvertising() async {
    try {
      await _nearby.stopAdvertising();
    } on Object catch (error) {
      _log('advertising stop ignored: $error');
    }
  }

  Future<void> _safeStopDiscovery() async {
    try {
      await _nearby.stopDiscovery();
    } on Object catch (error) {
      _log('discovery stop ignored: $error');
    }
  }

  bool _lastAdvertisingErrorWas(String statusName) {
    final error = _lastAdvertisingError;
    _lastAdvertisingError = null;
    return error != null && _nearbyErrorContains(error, statusName);
  }

  bool _lastDiscoveryErrorWas(String statusName) {
    final error = _lastDiscoveryError;
    _lastDiscoveryError = null;
    return error != null && _nearbyErrorContains(error, statusName);
  }

  void _log(String message) {
    _events.add(NearbyEvent(type: NearbyEventType.log, message: message));
  }
}

bool _nearbyErrorContains(Object error, String statusName) {
  if (error is! PlatformException) {
    return false;
  }

  final details = [
    error.code,
    error.message,
    error.details,
    error.toString(),
  ].whereType<Object>().join(' ');

  return details.contains(statusName);
}

bool _isRadioCoolingDown(DateTime? lastRadioErrorAt) {
  if (lastRadioErrorAt == null) {
    return false;
  }

  return DateTime.now().difference(lastRadioErrorAt) <
      _nearbyRadioErrorCooldown;
}
