import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/permissions/nearby_permission_service.dart';
import '../../data/repositories/nearby_repository.dart';
import '../../services/nearby_service.dart';

final nearbyRepositoryProvider = Provider<NearbyRepository>((ref) {
  final repository = NearbyRepository();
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

class NearbyController extends ChangeNotifier {
  NearbyController(this._repository) {
    _subscription = _repository.events.listen(_handleEvent);
  }

  final NearbyRepository _repository;
  late final StreamSubscription<NearbyEvent> _subscription;
  final _endpoints = <String, NearbyEndpoint>{};
  final _logs = ListQueue<String>();

  NearbyPermissionSnapshot? permissionSnapshot;
  bool isBusy = false;
  bool isAdvertising = false;
  bool isDiscovering = false;
  bool isConnecting = false;
  String? connectedEndpointId;
  String? lastError;

  final String deviceId =
      'device-${DateTime.now().millisecondsSinceEpoch.remainder(1000000)}';

  String get deviceName => 'RELINK-${deviceId.split('-').last}';

  List<NearbyEndpoint> get endpoints =>
      _endpoints.values.toList(growable: false)
        ..sort((a, b) => a.name.compareTo(b.name));

  List<String> get logs => _logs.toList(growable: false).reversed.toList();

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
    });
  }

  Future<void> requestPermissions() async {
    await _run(() async {
      permissionSnapshot = await _repository.requestPermissions();
      _addLog(permissionSummary);
    });
  }

  Future<void> openSettings() async {
    await openAppSettings();
  }

  Future<void> startAdvertising() async {
    if (!await _ensureNearbyReady()) {
      return;
    }

    await _run(() async {
      final started = await _repository.startAdvertising(deviceName);
      isAdvertising = started;
      if (!started) {
        lastError = 'Advertising failed to start.';
      }
    });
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
    await _run(() async {
      isConnecting = true;
      final requested = await _repository.connect(
        deviceName: deviceName,
        endpointId: endpointId,
      );
      if (!requested) {
        isConnecting = false;
        lastError = 'Connection request failed.';
      }
    });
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
    permissionSnapshot ??= await _repository.checkPermissions();

    if (permissionSnapshot?.canUseNearby ?? false) {
      return true;
    }

    _addLog(permissionSummary);
    notifyListeners();
    return false;
  }

  Future<void> _run(Future<void> Function() action) async {
    isBusy = true;
    lastError = null;
    notifyListeners();

    try {
      await action();
    } on Object catch (error) {
      lastError = error.toString();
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
          _addLog('endpoint found: ${endpoint.name}');
        }
        break;
      case NearbyEventType.endpointLost:
        final endpointId = event.endpointId;
        if (endpointId != null) {
          _endpoints.remove(endpointId);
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
          _addLog('connected: ${event.endpointId}');
        } else {
          lastError = 'Connection ${event.status?.name.toLowerCase()}';
          _addLog(lastError!);
        }
        break;
      case NearbyEventType.disconnected:
        if (connectedEndpointId == event.endpointId) {
          connectedEndpointId = null;
        }
        _addLog('disconnected: ${event.endpointId}');
        break;
      case NearbyEventType.payloadReceived:
        final payload = event.payload;
        if (payload == null) {
          _addLog('payload received without data');
        } else if (payload.error != null) {
          _addLog(
            'invalid payload from ${payload.endpointId}: ${payload.error}',
          );
        } else if (payload.hello != null) {
          _addLog(
            'hello from ${payload.hello!.senderDeviceId}: '
            '${payload.hello!.message}',
          );
        } else {
          final payloadType = payload.json?['payloadType'] ?? 'UNKNOWN';
          _addLog('json payload received: $payloadType');
        }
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
