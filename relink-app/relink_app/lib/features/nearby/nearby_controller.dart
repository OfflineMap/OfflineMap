import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/permissions/nearby_permission_service.dart';
import '../../data/local/hive_boxes.dart';
import '../../data/local/local_survival_store.dart';
import '../../data/repositories/hive_survival_info_exchange_source.dart';
import '../../data/repositories/nearby_repository.dart';
import '../../services/nearby_service.dart';

final nearbyRepositoryProvider = Provider<NearbyRepositoryContract>((ref) {
  // 교환한 생존 정보가 로컬 Hive 저장소에 반영되도록 어댑터를 연결한다.
  final repository = NearbyRepository(
    survivalInfoSource: HiveSurvivalInfoExchangeSource(
      store: LocalSurvivalStore(HiveBoxes.survivalInfos),
    ),
  );
  ref.onDispose(() {
    unawaited(repository.dispose());
  });
  return repository;
});

final nearbyControllerProvider = ChangeNotifierProvider<NearbyController>((
  ref,
) {
  final repository = ref.watch(nearbyRepositoryProvider);
  return NearbyController(repository);
});

enum NearbyExchangeStatus {
  idle,
  searching,
  devicesFound,
  requesting,
  incomingRequest,
  connected,
  syncing,
  synced,
  failed,
}

extension NearbyExchangeStatusLabel on NearbyExchangeStatus {
  String get label {
    switch (this) {
      case NearbyExchangeStatus.idle:
        return 'Idle';
      case NearbyExchangeStatus.searching:
        return 'Searching';
      case NearbyExchangeStatus.devicesFound:
        return 'Devices found';
      case NearbyExchangeStatus.requesting:
        return 'Requesting exchange';
      case NearbyExchangeStatus.incomingRequest:
        return 'Incoming request';
      case NearbyExchangeStatus.connected:
        return 'Connected';
      case NearbyExchangeStatus.syncing:
        return 'Syncing survival info';
      case NearbyExchangeStatus.synced:
        return 'Survival info synced';
      case NearbyExchangeStatus.failed:
        return 'Failed';
    }
  }
}

class NearbyController extends ChangeNotifier {
  NearbyController(this._repository) {
    _subscription = _repository.events.listen(_handleEvent);
  }

  final NearbyRepositoryContract _repository;
  late final StreamSubscription<NearbyEvent> _subscription;
  final _endpoints = <String, NearbyEndpoint>{};
  final _logs = ListQueue<String>();

  NearbyPermissionSnapshot? permissionSnapshot;
  NearbyExchangeStatus exchangeStatus = NearbyExchangeStatus.idle;
  ExchangeRequestPayload? incomingExchangeRequest;
  bool isBusy = false;
  bool isAdvertising = false;
  bool isDiscovering = false;
  bool isConnecting = false;
  String? selectedEndpointId;
  String? connectedEndpointId;
  String? pendingIncomingEndpointId;
  String? lastError;

  String? _pendingOutgoingExchangeEndpointId;
  final _survivalSyncSentEndpointIds = <String>{};

  final String deviceId =
      'device-${DateTime.now().millisecondsSinceEpoch.remainder(1000000)}';

  String get deviceName => 'RELINK-${deviceId.split('-').last}';

  List<NearbyEndpoint> get endpoints =>
      _endpoints.values.toList(growable: false)
        ..sort((a, b) => a.name.compareTo(b.name));

  NearbyEndpoint? get selectedEndpoint =>
      selectedEndpointId == null ? null : _endpoints[selectedEndpointId];

  List<String> get logs => _logs.toList(growable: false).reversed.toList();

  bool get canRequestExchange =>
      selectedEndpointId != null && !isBusy && !isConnecting;

  String get permissionSummary {
    final snapshot = permissionSnapshot;
    if (snapshot == null) {
      return 'Permissions have not been checked yet.';
    }
    if (!snapshot.locationServiceEnabled) {
      return 'Location service is off. Nearby discovery needs it enabled.';
    }
    if (snapshot.canUseNearby) {
      return 'Nearby permissions are granted.';
    }
    final denied = snapshot.deniedPermissions
        .map(nearbyPermissionLabel)
        .join(', ');
    return 'Missing permissions: $denied';
  }

  Future<void> checkPermissions() async {
    await _run(() async {
      permissionSnapshot = await _repository.checkPermissions();
      _addLog(permissionSummary);
      if (permissionSnapshot?.canUseNearby ?? false) {
        await _startPassiveAdvertising();
      }
    });
  }

  Future<void> requestPermissions() async {
    await _run(() async {
      permissionSnapshot = await _repository.requestPermissions();
      _addLog(permissionSummary);
      if (permissionSnapshot?.canUseNearby ?? false) {
        await _startPassiveAdvertising();
      }
    });
  }

  Future<void> openSettings() async {
    await openAppSettings();
  }

  Future<void> startPassiveAdvertising() async {
    if (isAdvertising) {
      return;
    }
    if (!await _ensureNearbyReady()) {
      return;
    }

    await _run(_startPassiveAdvertising);
  }

  Future<void> startDeviceSearch() async {
    if (!await _ensureNearbyReady()) {
      return;
    }

    await _run(() async {
      _endpoints.clear();
      selectedEndpointId = null;
      incomingExchangeRequest = null;
      pendingIncomingEndpointId = null;
      _pendingOutgoingExchangeEndpointId = null;
      _survivalSyncSentEndpointIds.clear();
      exchangeStatus = NearbyExchangeStatus.searching;

      final advertisingStarted = isAdvertising
          ? true
          : await _startPassiveAdvertising();
      final discoveryStarted = await _repository.startDiscovery(deviceName);
      isDiscovering = discoveryStarted;

      if (!discoveryStarted) {
        exchangeStatus = NearbyExchangeStatus.failed;
        lastError = 'Nearby discovery failed to start.';
      } else {
        _addLog('device discovery started');
        if (!advertisingStarted) {
          lastError =
              'Discovery started, but passive advertising failed to start.';
        }
      }
    });
  }

  Future<void> stopNearby() async {
    await _run(() async {
      await _repository.stopDiscovery();
      await _repository.stopAdvertising();
      await _repository.stopAllEndpoints();
      _endpoints.clear();
      selectedEndpointId = null;
      connectedEndpointId = null;
      pendingIncomingEndpointId = null;
      incomingExchangeRequest = null;
      _pendingOutgoingExchangeEndpointId = null;
      _survivalSyncSentEndpointIds.clear();
      isAdvertising = false;
      isDiscovering = false;
      isConnecting = false;
      exchangeStatus = NearbyExchangeStatus.idle;
    });
  }

  void selectEndpoint(String endpointId) {
    if (!_endpoints.containsKey(endpointId)) {
      lastError = 'Endpoint not found: $endpointId';
      notifyListeners();
      return;
    }

    selectedEndpointId = endpointId;
    lastError = null;
    notifyListeners();
  }

  Future<void> sendExchangeRequest() async {
    final endpointId = selectedEndpointId;
    if (endpointId == null) {
      _addLog('No endpoint selected for exchange request.');
      notifyListeners();
      return;
    }

    await _run(() async {
      exchangeStatus = NearbyExchangeStatus.requesting;
      _pendingOutgoingExchangeEndpointId = endpointId;

      if (connectedEndpointId == endpointId) {
        await _sendExchangeRequestPayload(endpointId);
        return;
      }

      isConnecting = true;
      final requested = await _repository.connect(
        deviceName: deviceName,
        endpointId: endpointId,
      );
      if (!requested) {
        isConnecting = false;
        exchangeStatus = NearbyExchangeStatus.failed;
        lastError = 'Connection request failed.';
      }
    });
  }

  Future<void> acceptExchangeRequest() async {
    final endpointId = pendingIncomingEndpointId;
    if (endpointId == null) {
      _addLog('No incoming exchange request to accept.');
      notifyListeners();
      return;
    }

    await _run(() async {
      exchangeStatus = NearbyExchangeStatus.syncing;
      await _repository.sendExchangeResponse(
        endpointId: endpointId,
        senderDeviceId: deviceId,
        senderName: deviceName,
        accepted: true,
      );
      await _sendSurvivalSync(endpointId);
      incomingExchangeRequest = null;
      pendingIncomingEndpointId = null;
    });
  }

  Future<void> rejectExchangeRequest() async {
    final endpointId = pendingIncomingEndpointId;
    if (endpointId == null) {
      _addLog('No incoming exchange request to reject.');
      notifyListeners();
      return;
    }

    await _run(() async {
      await _repository.sendExchangeResponse(
        endpointId: endpointId,
        senderDeviceId: deviceId,
        senderName: deviceName,
        accepted: false,
      );
      await _repository.disconnectFromEndpoint(endpointId);
      incomingExchangeRequest = null;
      pendingIncomingEndpointId = null;
      if (connectedEndpointId == endpointId) {
        connectedEndpointId = null;
      }
      exchangeStatus = NearbyExchangeStatus.idle;
      _addLog('exchange request rejected');
    });
  }

  Future<void> startAdvertising() async {
    await startPassiveAdvertising();
  }

  Future<void> stopAdvertising() async {
    await _run(() async {
      await _repository.stopAdvertising();
      isAdvertising = false;
    });
  }

  Future<void> startDiscovery() async {
    if (!await _ensureNearbyReady()) {
      return;
    }

    await _run(() async {
      final started = await _repository.startDiscovery(deviceName);
      isDiscovering = started;
      exchangeStatus = started
          ? NearbyExchangeStatus.searching
          : NearbyExchangeStatus.failed;
      if (!started) {
        lastError = 'Discovery failed to start.';
      }
    });
  }

  Future<void> stopDiscovery() async {
    await _run(() async {
      await _repository.stopDiscovery();
      isDiscovering = false;
    });
  }

  Future<void> connectTo(String endpointId) async {
    selectEndpoint(endpointId);
    await sendExchangeRequest();
  }

  Future<void> sendHello() async {
    final endpointId = connectedEndpointId;
    if (endpointId == null) {
      _addLog('No connected endpoint for hello payload.');
      notifyListeners();
      return;
    }

    await _run(() async {
      await _repository.sendHello(
        endpointId: endpointId,
        senderDeviceId: deviceId,
      );
    });
  }

  Future<bool> _ensureNearbyReady() async {
    permissionSnapshot = await _repository.checkPermissions();

    if (permissionSnapshot?.canUseNearby ?? false) {
      return true;
    }

    _addLog(permissionSummary);
    notifyListeners();
    return false;
  }

  Future<bool> _startPassiveAdvertising() async {
    if (isAdvertising) {
      return true;
    }

    final started = await _repository.startAdvertising(deviceName);
    isAdvertising = started;
    if (started) {
      _addLog('passive advertising started');
    } else {
      lastError = 'Advertising failed to start.';
    }
    return started;
  }

  Future<void> _run(Future<void> Function() action) async {
    isBusy = true;
    lastError = null;
    notifyListeners();

    try {
      await action();
    } on Object catch (error) {
      lastError = error.toString();
      exchangeStatus = NearbyExchangeStatus.failed;
      _addLog('error: $error');
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  void _handleEvent(NearbyEvent event) {
    switch (event.type) {
      case NearbyEventType.endpointFound:
        final endpoint = event.endpoint;
        if (endpoint != null) {
          _endpoints[endpoint.id] = endpoint;
          if (exchangeStatus == NearbyExchangeStatus.searching ||
              exchangeStatus == NearbyExchangeStatus.idle) {
            exchangeStatus = NearbyExchangeStatus.devicesFound;
          }
          _addLog('endpoint found: ${endpoint.name}');
        }
        break;
      case NearbyEventType.endpointLost:
        final endpointId = event.endpointId;
        if (endpointId != null) {
          _endpoints.remove(endpointId);
          if (selectedEndpointId == endpointId) {
            selectedEndpointId = null;
          }
          if (_endpoints.isEmpty &&
              exchangeStatus == NearbyExchangeStatus.devicesFound) {
            exchangeStatus = NearbyExchangeStatus.searching;
          }
          _addLog('endpoint lost: $endpointId');
        }
        break;
      case NearbyEventType.connectionInitiated:
        final info = event.connectionInfo;
        _addLog(
          'connection initiated: ${info?.endpointName ?? event.endpointId}',
        );
        break;
      case NearbyEventType.connectionResult:
        isConnecting = false;
        if (event.status == Status.CONNECTED) {
          connectedEndpointId = event.endpointId;
          exchangeStatus = NearbyExchangeStatus.connected;
          _addLog('connected: ${event.endpointId}');

          final endpointId = event.endpointId;
          if (endpointId != null &&
              _pendingOutgoingExchangeEndpointId == endpointId) {
            unawaited(_sendExchangeRequestPayload(endpointId));
          }
        } else {
          exchangeStatus = NearbyExchangeStatus.failed;
          lastError = 'Connection ${event.status?.name.toLowerCase()}';
          _addLog(lastError!);
        }
        break;
      case NearbyEventType.disconnected:
        if (connectedEndpointId == event.endpointId) {
          connectedEndpointId = null;
        }
        if (_pendingOutgoingExchangeEndpointId == event.endpointId) {
          _pendingOutgoingExchangeEndpointId = null;
        }
        if (pendingIncomingEndpointId == event.endpointId) {
          pendingIncomingEndpointId = null;
          incomingExchangeRequest = null;
        }
        if (exchangeStatus != NearbyExchangeStatus.synced &&
            exchangeStatus != NearbyExchangeStatus.failed) {
          exchangeStatus = NearbyExchangeStatus.idle;
        }
        _addLog('disconnected: ${event.endpointId}');
        break;
      case NearbyEventType.payloadReceived:
        _handlePayloadReceived(event.payload);
        break;
      case NearbyEventType.payloadTransferUpdate:
        final update = event.transferUpdate;
        if (update != null &&
            (update.status == PayloadStatus.SUCCESS ||
                update.status == PayloadStatus.FAILURE ||
                update.status == PayloadStatus.CANCELED)) {
          _addLog('payload ${update.id}: ${update.status.name}');
        }
        break;
      case NearbyEventType.log:
        final message = event.message;
        if (message != null) {
          _addLog(message);
        }
        break;
    }
    notifyListeners();
  }

  void _handlePayloadReceived(NearbyDecodedPayload? payload) {
    if (payload == null) {
      _addLog('payload received without data');
      return;
    }
    if (payload.error != null) {
      _addLog('invalid payload from ${payload.endpointId}: ${payload.error}');
      return;
    }
    if (payload.exchangeRequest != null) {
      connectedEndpointId = payload.endpointId;
      pendingIncomingEndpointId = payload.endpointId;
      incomingExchangeRequest = payload.exchangeRequest;
      exchangeStatus = NearbyExchangeStatus.incomingRequest;
      _addLog('exchange request from ${payload.exchangeRequest!.senderName}');
      return;
    }
    if (payload.exchangeResponse != null) {
      final response = payload.exchangeResponse!;
      if (response.accepted) {
        exchangeStatus = NearbyExchangeStatus.syncing;
        _addLog('exchange accepted by ${response.senderName}');
        unawaited(_sendSurvivalSync(payload.endpointId));
      } else {
        exchangeStatus = NearbyExchangeStatus.failed;
        lastError = 'Exchange request rejected by ${response.senderName}.';
        _addLog(lastError!);
        unawaited(_repository.disconnectFromEndpoint(payload.endpointId));
      }
      return;
    }
    if (payload.survivalSync != null) {
      unawaited(_mergeRemoteSurvivalSync(payload.survivalSync!));
      if (_pendingOutgoingExchangeEndpointId == payload.endpointId) {
        unawaited(_sendSurvivalSync(payload.endpointId));
      }
      return;
    }
    if (payload.hello != null) {
      _addLog(
        'hello from ${payload.hello!.senderDeviceId}: '
        '${payload.hello!.message}',
      );
      return;
    }

    _addLog('json payload received: ${payload.payloadType ?? 'UNKNOWN'}');
  }

  Future<void> _sendExchangeRequestPayload(String endpointId) async {
    try {
      exchangeStatus = NearbyExchangeStatus.requesting;
      await _repository.sendExchangeRequest(
        endpointId: endpointId,
        senderDeviceId: deviceId,
        senderName: deviceName,
      );
      _addLog('exchange request sent: $endpointId');
    } on Object catch (error) {
      exchangeStatus = NearbyExchangeStatus.failed;
      lastError = error.toString();
      _addLog('exchange request failed: $error');
    } finally {
      notifyListeners();
    }
  }

  Future<void> _sendSurvivalSync(String endpointId) async {
    if (!_survivalSyncSentEndpointIds.add(endpointId)) {
      return;
    }

    try {
      exchangeStatus = NearbyExchangeStatus.syncing;
      await _repository.sendSurvivalSync(
        endpointId: endpointId,
        senderDeviceId: deviceId,
        senderName: deviceName,
      );
      _addLog('survival sync sent: $endpointId');
    } on Object catch (error) {
      _survivalSyncSentEndpointIds.remove(endpointId);
      exchangeStatus = NearbyExchangeStatus.failed;
      lastError = error.toString();
      _addLog('survival sync failed: $error');
    } finally {
      notifyListeners();
    }
  }

  Future<void> _mergeRemoteSurvivalSync(SurvivalSyncPayload payload) async {
    try {
      await _repository.mergeRemoteSurvivalItems(payload.items);
      exchangeStatus = NearbyExchangeStatus.synced;
      _addLog(
        'survival sync received from ${payload.senderName}: '
        '${payload.items.length} items',
      );
    } on Object catch (error) {
      exchangeStatus = NearbyExchangeStatus.failed;
      lastError = error.toString();
      _addLog('survival sync merge failed: $error');
    } finally {
      notifyListeners();
    }
  }

  void _addLog(String message) {
    final timestamp = DateTime.now().toIso8601String().substring(11, 19);
    _logs.addLast('[$timestamp] $message');
    while (_logs.length > 80) {
      _logs.removeFirst();
    }
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
