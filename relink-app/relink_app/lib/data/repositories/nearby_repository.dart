import 'dart:async';

import '../../services/nearby_service.dart';
import '../models/survival_info.dart';
import '../sync/payload_codec.dart';
import '../sync/sync_manager.dart';

/// hello payload 수신 이벤트 (연결 검증용)
class HelloEvent {
  const HelloEvent({required this.endpointId, required this.senderDeviceId});

  final String endpointId;
  final String senderDeviceId;
}

/// 동기화 payload 병합 완료 이벤트
class SyncAppliedEvent {
  const SyncAppliedEvent({
    required this.endpointId,
    required this.senderDeviceId,
    required this.result,
    required this.skippedItemCount,
  });

  final String endpointId;
  final String senderDeviceId;
  final SyncResult result;
  final int skippedItemCount;
}

/// Nearby 연결과 payload 교환을 묶는 유스케이스 (docs/nearby-policy.md)
/// 수신 payload를 decode해 SyncManager에 넘기고, 결과를 이벤트로 알린다.
class NearbyRepository {
  NearbyRepository({
    required this._nearby,
    required this._codec,
    required this._syncManager,
    required this._deviceId,
  }) {
    _payloadSubscription = _nearby.onPayloadReceived.listen(_handlePayload);
  }

  final NearbyService _nearby;
  final PayloadCodec _codec;
  final SyncManager _syncManager;
  final String _deviceId;

  late final StreamSubscription<NearbyReceivedPayload> _payloadSubscription;

  final _helloReceived = StreamController<HelloEvent>.broadcast();
  final _syncApplied = StreamController<SyncAppliedEvent>.broadcast();
  final _decodeErrors = StreamController<String>.broadcast();

  // 연결 상태 이벤트는 서비스 스트림을 그대로 노출한다.
  Stream<NearbyEndpoint> get onEndpointFound => _nearby.onEndpointFound;
  Stream<String> get onEndpointLost => _nearby.onEndpointLost;
  Stream<NearbyConnectionRequest> get onConnectionInitiated =>
      _nearby.onConnectionInitiated;
  Stream<NearbyConnectionEvent> get onConnectionResult =>
      _nearby.onConnectionResult;
  Stream<String> get onDisconnected => _nearby.onDisconnected;

  Stream<HelloEvent> get onHelloReceived => _helloReceived.stream;
  Stream<SyncAppliedEvent> get onSyncApplied => _syncApplied.stream;
  Stream<String> get onDecodeError => _decodeErrors.stream;

  Future<bool> startAdvertising() => _nearby.startAdvertising(_deviceId);

  Future<void> stopAdvertising() => _nearby.stopAdvertising();

  Future<bool> startDiscovery() => _nearby.startDiscovery(_deviceId);

  Future<void> stopDiscovery() => _nearby.stopDiscovery();

  Future<bool> requestConnection(String endpointId) =>
      _nearby.requestConnection(_deviceId, endpointId);

  Future<bool> acceptConnection(String endpointId) =>
      _nearby.acceptConnection(endpointId);

  Future<bool> rejectConnection(String endpointId) =>
      _nearby.rejectConnection(endpointId);

  Future<void> disconnect(String endpointId) => _nearby.disconnect(endpointId);

  Future<void> stopAll() => _nearby.stopAll();

  /// 연결 검증용 hello payload 전송 (docs/payload-spec.md)
  Future<void> sendHello(String endpointId) =>
      _nearby.sendString(endpointId, _codec.encodeHello(_deviceId));

  /// 로컬 전체를 FULL_SYNC로 전송
  Future<void> sendFullSync(String endpointId) {
    final payload = _syncManager.buildFullSync(_deviceId);
    return _nearby.sendString(endpointId, _codec.encodeSync(payload));
  }

  /// 변경된 item 하나를 STATUS_UPDATE로 전송
  Future<void> sendStatusUpdate(String endpointId, SurvivalInfo changed) {
    final payload = _syncManager.buildStatusUpdate(_deviceId, changed);
    return _nearby.sendString(endpointId, _codec.encodeSync(payload));
  }

  Future<void> _handlePayload(NearbyReceivedPayload received) async {
    switch (_codec.decode(received.raw)) {
      case HelloDecoded(:final senderDeviceId):
        _helloReceived.add(HelloEvent(
          endpointId: received.endpointId,
          senderDeviceId: senderDeviceId,
        ));
      case SyncDecoded(:final payload, :final skippedItemCount):
        final result = await _syncManager.applyIncoming(payload);
        _syncApplied.add(SyncAppliedEvent(
          endpointId: received.endpointId,
          senderDeviceId: payload.senderDeviceId,
          result: result,
          skippedItemCount: skippedItemCount,
        ));
      case DecodeFailure(:final reason):
        // 잘못된 payload는 버리고 오류만 알린다 (docs/payload-spec.md)
        _decodeErrors.add(reason);
    }
  }

  void dispose() {
    _payloadSubscription.cancel();
    _helloReceived.close();
    _syncApplied.close();
    _decodeErrors.close();
  }
}
