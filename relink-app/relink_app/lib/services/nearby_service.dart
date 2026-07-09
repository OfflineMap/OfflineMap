import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:nearby_connections/nearby_connections.dart';

import '../core/constants/app_constants.dart';

/// 탐색된 주변 기기
class NearbyEndpoint {
  const NearbyEndpoint({required this.id, required this.name});

  final String id;
  final String name;
}

/// 연결 수락/거절 대기 중인 요청
class NearbyConnectionRequest {
  const NearbyConnectionRequest({
    required this.endpointId,
    required this.endpointName,
  });

  final String endpointId;
  final String endpointName;
}

/// 연결 결과 이벤트
class NearbyConnectionEvent {
  const NearbyConnectionEvent({required this.endpointId, required this.connected});

  final String endpointId;
  final bool connected;
}

/// 수신한 문자열 payload
class NearbyReceivedPayload {
  const NearbyReceivedPayload({required this.endpointId, required this.raw});

  final String endpointId;
  final String raw;
}

/// nearby_connections 래퍼 (docs/nearby-policy.md)
/// MVP는 1:1 연결이므로 P2P_POINT_TO_POINT 전략을 쓴다.
/// UI는 스트림을 구독하고, 수락/전송은 메서드로 호출한다.
class NearbyService {
  NearbyService({Nearby? nearby}) : _nearby = nearby ?? Nearby();

  final Nearby _nearby;
  static const Strategy _strategy = Strategy.P2P_POINT_TO_POINT;

  final _endpointFound = StreamController<NearbyEndpoint>.broadcast();
  final _endpointLost = StreamController<String>.broadcast();
  final _connectionInitiated =
      StreamController<NearbyConnectionRequest>.broadcast();
  final _connectionResult = StreamController<NearbyConnectionEvent>.broadcast();
  final _disconnected = StreamController<String>.broadcast();
  final _payloadReceived = StreamController<NearbyReceivedPayload>.broadcast();

  Stream<NearbyEndpoint> get onEndpointFound => _endpointFound.stream;
  Stream<String> get onEndpointLost => _endpointLost.stream;
  Stream<NearbyConnectionRequest> get onConnectionInitiated =>
      _connectionInitiated.stream;
  Stream<NearbyConnectionEvent> get onConnectionResult =>
      _connectionResult.stream;
  Stream<String> get onDisconnected => _disconnected.stream;
  Stream<NearbyReceivedPayload> get onPayloadReceived =>
      _payloadReceived.stream;

  Future<bool> startAdvertising(String nickname) {
    return _nearby.startAdvertising(
      nickname,
      _strategy,
      serviceId: AppConstants.nearbyServiceId,
      onConnectionInitiated: _handleConnectionInitiated,
      onConnectionResult: _handleConnectionResult,
      onDisconnected: _disconnected.add,
    );
  }

  Future<void> stopAdvertising() => _nearby.stopAdvertising();

  Future<bool> startDiscovery(String nickname) {
    return _nearby.startDiscovery(
      nickname,
      _strategy,
      serviceId: AppConstants.nearbyServiceId,
      onEndpointFound: (endpointId, endpointName, serviceId) {
        _endpointFound.add(NearbyEndpoint(id: endpointId, name: endpointName));
      },
      onEndpointLost: (endpointId) {
        if (endpointId != null) _endpointLost.add(endpointId);
      },
    );
  }

  Future<void> stopDiscovery() => _nearby.stopDiscovery();

  /// discoverer가 발견한 endpoint에 연결을 요청한다.
  Future<bool> requestConnection(String nickname, String endpointId) {
    return _nearby.requestConnection(
      nickname,
      endpointId,
      onConnectionInitiated: _handleConnectionInitiated,
      onConnectionResult: _handleConnectionResult,
      onDisconnected: _disconnected.add,
    );
  }

  /// onConnectionInitiated 이벤트에서 사용자가 수락을 누르면 호출한다.
  Future<bool> acceptConnection(String endpointId) {
    return _nearby.acceptConnection(
      endpointId,
      onPayLoadRecieved: (endpointId, payload) {
        final bytes = payload.bytes;
        if (payload.type != PayloadType.BYTES || bytes == null) return;
        _payloadReceived.add(NearbyReceivedPayload(
          endpointId: endpointId,
          raw: utf8.decode(bytes, allowMalformed: true),
        ));
      },
    );
  }

  Future<bool> rejectConnection(String endpointId) =>
      _nearby.rejectConnection(endpointId);

  /// JSON 문자열 payload 전송. 한글이 포함되므로 utf8로 인코딩한다.
  Future<void> sendString(String endpointId, String raw) {
    return _nearby.sendBytesPayload(
      endpointId,
      Uint8List.fromList(utf8.encode(raw)),
    );
  }

  Future<void> disconnect(String endpointId) =>
      _nearby.disconnectFromEndpoint(endpointId);

  /// advertise/discover/연결을 모두 정리한다.
  Future<void> stopAll() async {
    await _nearby.stopAdvertising();
    await _nearby.stopDiscovery();
    await _nearby.stopAllEndpoints();
  }

  void _handleConnectionInitiated(
    String endpointId,
    ConnectionInfo connectionInfo,
  ) {
    _connectionInitiated.add(NearbyConnectionRequest(
      endpointId: endpointId,
      endpointName: connectionInfo.endpointName,
    ));
  }

  void _handleConnectionResult(String endpointId, Status status) {
    _connectionResult.add(NearbyConnectionEvent(
      endpointId: endpointId,
      connected: status == Status.CONNECTED,
    ));
  }

  void dispose() {
    _endpointFound.close();
    _endpointLost.close();
    _connectionInitiated.close();
    _connectionResult.close();
    _disconnected.close();
    _payloadReceived.close();
  }
}
