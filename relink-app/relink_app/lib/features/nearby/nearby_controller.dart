import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/permissions/nearby_permission_service.dart';
import '../../data/local/hive_boxes.dart';
import '../../data/local/local_survival_store.dart';
import '../../data/models/nearby_survival_item.dart';
import '../../data/repositories/hive_survival_info_exchange_source.dart';
import '../../data/repositories/nearby_repository.dart';
import '../../services/nearby_service.dart';
import '../qr/qr_invite.dart';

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

const noNearbyPeopleMessage = '현재 주변에 사람이 없습니다. 나중에 다시 요청해주세요.';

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
  NearbyController(
    this._repository, {
    this.qrDiscoveryTimeout = const Duration(seconds: 30),
    this.sosDiscoveryTimeout = const Duration(seconds: 5),
    this.sosConnectionTimeout = const Duration(seconds: 10),
  }) {
    _subscription = _repository.events.listen(_handleEvent);
  }

  final NearbyRepositoryContract _repository;
  final Duration qrDiscoveryTimeout;
  final Duration sosDiscoveryTimeout;
  final Duration sosConnectionTimeout;
  late final StreamSubscription<NearbyEvent> _subscription;
  final _endpoints = <String, NearbyEndpoint>{};
  final _logs = ListQueue<String>();

  NearbyPermissionSnapshot? permissionSnapshot;
  NearbyExchangeStatus exchangeStatus = NearbyExchangeStatus.idle;
  ExchangeRequestPayload? incomingExchangeRequest;
  SosRequestPayload? incomingSosRequest;
  RelinkQrInvite? activeQrInvite;
  RelinkQrInvite? pendingScannedQrInvite;
  bool isBusy = false;
  bool isAdvertising = false;
  bool isDiscovering = false;
  bool isConnecting = false;
  String? selectedEndpointId;
  String? connectedEndpointId;
  String? pendingIncomingEndpointId;
  String? lastError;

  String? _pendingOutgoingExchangeEndpointId;
  String? _pendingOutgoingExchangeMode;
  String? _pendingOutgoingExchangeToken;
  Timer? _qrDiscoveryTimer;
  Timer? _sosDiscoveryTimer;
  final _survivalSyncSentEndpointIds = <String>{};
  final _sosFoundEndpointIds = <String>{};
  final _sosConnectionRequestedEndpointIds = <String>{};
  final _sosRequestSentEndpointIds = <String>{};
  SosRequestPayload? _activeOutgoingSosRequest;
  bool _isWaitingForSosConnections = false;

  final String deviceId =
      'device-${DateTime.now().millisecondsSinceEpoch.remainder(1000000)}';

  String get deviceName => 'RELINK-${deviceId.split('-').last}';

  List<NearbyEndpoint> get endpoints =>
      _endpoints.values.toList(growable: false)
        ..sort((a, b) => a.name.compareTo(b.name));

  NearbyEndpoint? get selectedEndpoint =>
      selectedEndpointId == null ? null : _endpoints[selectedEndpointId];

  List<String> get logs => _logs.toList(growable: false).reversed.toList();

  String? get activeQrInviteText => activeQrInvite?.encode();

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
        await _resetStaleSessionOnce();
        await _startPassiveAdvertising();
      }
    });
  }

  Future<void> requestPermissions() async {
    await _run(() async {
      permissionSnapshot = await _repository.requestPermissions();
      _addLog(permissionSummary);
      if (permissionSnapshot?.canUseNearby ?? false) {
        await _resetStaleSessionOnce();
        await _startPassiveAdvertising();
      }
    });
  }

  bool _didResetStaleSession = false;

  /// 이전 실행이 남긴 광고/연결이 블루투스 레벨에 살아있으면
  /// 새 광고 등록이 실패해 연결을 받지 못하는 상태가 된다.
  /// 첫 사용 전에 한 번 전부 정리한다.
  Future<void> _resetStaleSessionOnce() async {
    if (_didResetStaleSession) return;
    _didResetStaleSession = true;
    await _repository.stopDiscovery();
    await _repository.stopAdvertising();
    await _repository.stopAllEndpoints();
  }

  Future<void> openSettings() async {
    await openAppSettings();
  }

  Future<void> createQrInvite() async {
    if (!await _ensureNearbyReady()) {
      return;
    }

    await _run(() async {
      // 직전 교환이 남긴 synced/failed 상태가 새 QR 흐름에 새어들지 않게 한다.
      exchangeStatus = NearbyExchangeStatus.idle;

      var advertisingStarted = await _startPassiveAdvertising();
      if (!advertisingStarted) {
        // 라디오가 꼬여 광고 등록이 실패할 수 있어 한 번 재시도한다.
        await _repository.stopAdvertising();
        isAdvertising = false;
        await Future<void>.delayed(const Duration(seconds: 1));
        advertisingStarted = await _startPassiveAdvertising();
      }
      if (!advertisingStarted) {
        exchangeStatus = NearbyExchangeStatus.failed;
        lastError = 'QR 수신 대기를 시작하지 못했습니다. 블루투스를 껐다 켜고 다시 시도해주세요.';
        return;
      }

      final now = DateTime.now().toUtc();
      activeQrInvite = RelinkQrInvite(
        serviceId: relinkNearbyServiceId,
        inviterDeviceId: deviceId,
        inviterName: deviceName,
        exchangeToken: _newExchangeToken(),
        createdAt: now,
        expiresAt: now.add(const Duration(minutes: 5)),
      );
      _addLog('QR invite created');
    });
  }

  Future<void> handleQrInviteScanned(String rawValue) async {
    RelinkQrInvite invite;
    try {
      invite = RelinkQrInvite.decode(rawValue);
    } on Object catch (error) {
      exchangeStatus = NearbyExchangeStatus.failed;
      lastError = 'Invalid RE:LINK QR: $error';
      _addLog(lastError!);
      notifyListeners();
      return;
    }

    if (invite.isExpired()) {
      exchangeStatus = NearbyExchangeStatus.failed;
      lastError = 'QR invite has expired.';
      _addLog(lastError!);
      notifyListeners();
      return;
    }

    if (invite.inviterDeviceId == deviceId) {
      exchangeStatus = NearbyExchangeStatus.failed;
      lastError = 'Cannot scan your own QR invite.';
      _addLog(lastError!);
      notifyListeners();
      return;
    }

    if (!await _ensureNearbyReady()) {
      return;
    }

    await _run(() async {
      pendingScannedQrInvite = invite;
      _endpoints.clear();
      selectedEndpointId = null;
      incomingExchangeRequest = null;
      incomingSosRequest = null;
      pendingIncomingEndpointId = null;
      _pendingOutgoingExchangeEndpointId = null;
      _pendingOutgoingExchangeMode = 'QR';
      _pendingOutgoingExchangeToken = invite.exchangeToken;
      _survivalSyncSentEndpointIds.clear();
      exchangeStatus = NearbyExchangeStatus.searching;

      // 직전 교환이 남긴 연결이 있으면 상대가 탐색 결과에 다시 잡히지 않아
      // 초대자를 영영 찾지 못한다. 새 흐름 시작 전에 연결을 정리한다.
      await _repository.stopAllEndpoints();
      connectedEndpointId = null;

      await _startPassiveAdvertising();
      final started = await _repository.startDiscovery(deviceName);
      isDiscovering = started;
      if (!started) {
        exchangeStatus = NearbyExchangeStatus.failed;
        lastError = 'Nearby discovery failed to start for QR exchange.';
        return;
      }

      _addLog('QR invite scanned: ${invite.inviterName}');
      _startQrDiscoveryTimeout();
      _connectToPendingQrInviteIfFound();
    });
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
      incomingSosRequest = null;
      pendingIncomingEndpointId = null;
      _pendingOutgoingExchangeEndpointId = null;
      _pendingOutgoingExchangeMode = null;
      _pendingOutgoingExchangeToken = null;
      pendingScannedQrInvite = null;
      _survivalSyncSentEndpointIds.clear();
      exchangeStatus = NearbyExchangeStatus.searching;

      // 직전 교환이 남긴 연결이 있으면 상대가 탐색 결과에 잡히지 않는다.
      await _repository.stopAllEndpoints();
      connectedEndpointId = null;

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
      incomingSosRequest = null;
      _pendingOutgoingExchangeEndpointId = null;
      _pendingOutgoingExchangeMode = null;
      _pendingOutgoingExchangeToken = null;
      pendingScannedQrInvite = null;
      activeQrInvite = null;
      _cancelQrDiscoveryTimeout();
      _clearOutgoingSos();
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
      _pendingOutgoingExchangeMode = null;
      _pendingOutgoingExchangeToken = null;

      if (connectedEndpointId == endpointId) {
        await _sendExchangeRequestPayload(endpointId);
        return;
      }

      isConnecting = true;
      final requested = await _connectWithRetry(endpointId);
      if (!requested) {
        isConnecting = false;
        exchangeStatus = NearbyExchangeStatus.failed;
        lastError = 'Connection request failed.';
      }
    });
  }

  /// 연결 요청 전 탐색을 멈춰 블루투스 소켓 경합을 줄이고,
  /// 실패하면 2초 뒤 한 번만 더 시도한다. 그래도 실패하면
  /// 남은 소켓을 정리해 다음 시도가 깨끗하게 시작되게 한다.
  /// 광고는 유지한다 — 껐다 켜면 endpoint ID가 바뀐다.
  Future<bool> _connectWithRetry(String endpointId) async {
    if (isDiscovering) {
      await _repository.stopDiscovery();
      isDiscovering = false;
    }

    var requested = await _repository.connect(
      deviceName: deviceName,
      endpointId: endpointId,
    );
    if (!requested) {
      await Future<void>.delayed(const Duration(seconds: 2));
      requested = await _repository.connect(
        deviceName: deviceName,
        endpointId: endpointId,
      );
    }
    if (!requested) {
      await _repository.stopAllEndpoints();
    }
    return requested;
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

  Future<void> sendSosRequest({
    required String requesterName,
    String? message,
    double? latitude,
    double? longitude,
  }) async {
    if (!await _ensureNearbyReady()) {
      return;
    }

    await _run(() async {
      _endpoints.clear();
      selectedEndpointId = null;
      incomingExchangeRequest = null;
      incomingSosRequest = null;
      pendingIncomingEndpointId = null;
      pendingScannedQrInvite = null;
      _pendingOutgoingExchangeEndpointId = null;
      _pendingOutgoingExchangeMode = null;
      _pendingOutgoingExchangeToken = null;
      _survivalSyncSentEndpointIds.clear();
      _clearOutgoingSos();

      // 직전 교환/SOS가 남긴 연결이 있으면 상대가 탐색에 다시 잡히지 않아
      // 두 번째 SOS부터 실패한다. 새 흐름 시작 전에 연결을 정리한다.
      await _repository.stopAllEndpoints();
      connectedEndpointId = null;

      final trimmedRequesterName = requesterName.trim();
      final now = DateTime.now().toUtc();
      _activeOutgoingSosRequest = SosRequestPayload(
        requestId: 'sos-${_newExchangeToken()}',
        senderDeviceId: deviceId,
        senderName: trimmedRequesterName.isEmpty
            ? deviceName
            : trimmedRequesterName,
        sentAt: now,
        message: message,
        latitude: latitude,
        longitude: longitude,
      );
      exchangeStatus = NearbyExchangeStatus.searching;

      await _startPassiveAdvertising();
      final started = await _repository.startDiscovery(deviceName);
      isDiscovering = started;
      if (!started) {
        _clearOutgoingSos();
        exchangeStatus = NearbyExchangeStatus.failed;
        lastError = 'Nearby discovery failed to start.';
        return;
      }

      _addLog('SOS discovery started');
      _startSosDiscoveryTimeout();
      _connectToSosEndpointsIfNeeded();
    });
  }

  void dismissIncomingSosRequest() {
    incomingSosRequest = null;
    notifyListeners();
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
          _connectToPendingQrInviteIfFound();
          if (_activeOutgoingSosRequest != null) {
            _sosFoundEndpointIds.add(endpoint.id);
          }
          _connectToSosEndpointsIfNeeded();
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
        final endpointId = event.endpointId;
        if (event.status == Status.CONNECTED) {
          connectedEndpointId = endpointId;
          exchangeStatus = NearbyExchangeStatus.connected;
          _cancelQrDiscoveryTimeout();
          _addLog('connected: $endpointId');

          if (endpointId != null &&
              _pendingOutgoingExchangeEndpointId == endpointId) {
            unawaited(_sendExchangeRequestPayload(endpointId));
          }
          if (endpointId != null &&
              _sosConnectionRequestedEndpointIds.contains(endpointId)) {
            unawaited(_sendSosPayload(endpointId));
          }
        } else {
          if (endpointId != null &&
              _sosConnectionRequestedEndpointIds.contains(endpointId)) {
            _addLog('SOS connection failed: ${event.status?.name}');
            break;
          }
          exchangeStatus = NearbyExchangeStatus.failed;
          lastError = 'Connection ${event.status?.name.toLowerCase()}';
          _addLog(lastError!);
          _pendingOutgoingExchangeEndpointId = null;
          _pendingOutgoingExchangeMode = null;
          _pendingOutgoingExchangeToken = null;
          // 실패한 소켓을 정리해 다음 시도가 깨끗하게 시작되게 한다.
          unawaited(_repository.stopAllEndpoints());
        }
        break;
      case NearbyEventType.disconnected:
        if (connectedEndpointId == event.endpointId) {
          connectedEndpointId = null;
        }
        if (_pendingOutgoingExchangeEndpointId == event.endpointId) {
          _pendingOutgoingExchangeEndpointId = null;
          _pendingOutgoingExchangeMode = null;
          _pendingOutgoingExchangeToken = null;
        }
        if (pendingIncomingEndpointId == event.endpointId) {
          pendingIncomingEndpointId = null;
          incomingExchangeRequest = null;
        }
        if (!_sosRequestSentEndpointIds.contains(event.endpointId)) {
          _sosConnectionRequestedEndpointIds.remove(event.endpointId);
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
    if (payload.sosRequest != null) {
      connectedEndpointId = payload.endpointId;
      incomingSosRequest = payload.sosRequest;
      _addLog('SOS request from ${payload.sosRequest!.senderName}');
      unawaited(_mergeRemoteSosRequest(payload.sosRequest!));
      return;
    }
    if (payload.exchangeRequest != null) {
      if (_handleQrExchangeRequest(
        payload.endpointId,
        payload.exchangeRequest!,
      )) {
        return;
      }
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
        _cancelQrDiscoveryTimeout();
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
        exchangeMode: _pendingOutgoingExchangeMode,
        exchangeToken: _pendingOutgoingExchangeToken,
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

  Future<void> _sendSosPayload(String endpointId) async {
    final request = _activeOutgoingSosRequest;
    if (request == null || !_sosRequestSentEndpointIds.add(endpointId)) {
      return;
    }

    try {
      await _repository.sendSosRequest(
        endpointId: endpointId,
        request: request,
      );
      _addLog('SOS request sent: $endpointId');
      _completeOutgoingSosIfReady();
    } on Object catch (error) {
      _sosRequestSentEndpointIds.remove(endpointId);
      _addLog('SOS request failed for $endpointId: $error');
    } finally {
      notifyListeners();
    }
  }

  Future<void> _mergeRemoteSurvivalSync(SurvivalSyncPayload payload) async {
    try {
      await _repository.mergeRemoteSurvivalItems(payload.items);
      _cancelQrDiscoveryTimeout();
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

  Future<void> _mergeRemoteSosRequest(SosRequestPayload request) async {
    try {
      final message = request.message?.trim();
      await _repository.mergeRemoteSurvivalItems([
        SurvivalInfoItem(
          id: 'sos-${request.requestId}',
          type: SurvivalInfoType.rescueRequest,
          title: '구조 요청',
          description: message == null || message.isEmpty
              ? '${request.senderName}님의 구조 요청'
              : message,
          updatedAt: request.sentAt,
          sourceDeviceId: request.senderDeviceId,
          latitude: request.latitude,
          longitude: request.longitude,
        ),
      ]);
      _addLog('SOS request saved from ${request.senderName}');
    } on Object catch (error) {
      _addLog('SOS request merge failed: $error');
    } finally {
      notifyListeners();
    }
  }

  bool _handleQrExchangeRequest(
    String endpointId,
    ExchangeRequestPayload request,
  ) {
    if (!request.isQrExchange) {
      return false;
    }

    final invite = activeQrInvite;
    if (invite == null ||
        invite.isExpired() ||
        request.exchangeToken != invite.exchangeToken) {
      _addLog('QR exchange token mismatch from ${request.senderName}');
      unawaited(
        _repository.sendExchangeResponse(
          endpointId: endpointId,
          senderDeviceId: deviceId,
          senderName: deviceName,
          accepted: false,
        ),
      );
      return true;
    }

    connectedEndpointId = endpointId;
    exchangeStatus = NearbyExchangeStatus.syncing;
    activeQrInvite = null;
    _addLog('QR exchange auto accepted: ${request.senderName}');
    unawaited(
      _repository.sendExchangeResponse(
        endpointId: endpointId,
        senderDeviceId: deviceId,
        senderName: deviceName,
        accepted: true,
      ),
    );
    unawaited(_sendSurvivalSync(endpointId));
    return true;
  }

  void _connectToSosEndpointsIfNeeded() {
    if (_activeOutgoingSosRequest == null) {
      return;
    }

    for (final endpoint in _endpoints.values) {
      if (_sosConnectionRequestedEndpointIds.add(endpoint.id)) {
        unawaited(_connectToSosEndpoint(endpoint.id));
      }
    }
  }

  Future<void> _connectToSosEndpoint(String endpointId) async {
    isConnecting = true;
    notifyListeners();

    final requested = await _repository.connect(
      deviceName: deviceName,
      endpointId: endpointId,
    );
    if (!requested) {
      _sosConnectionRequestedEndpointIds.remove(endpointId);
      _addLog('SOS connection request failed: $endpointId');
      notifyListeners();
    }
  }

  void _connectToPendingQrInviteIfFound() {
    final invite = pendingScannedQrInvite;
    if (invite == null ||
        isConnecting ||
        _pendingOutgoingExchangeEndpointId != null) {
      return;
    }

    for (final endpoint in _endpoints.values) {
      if (endpoint.name == invite.inviterName) {
        unawaited(_connectToQrInviteEndpoint(endpoint.id));
        return;
      }
    }
  }

  Future<void> _connectToQrInviteEndpoint(String endpointId) async {
    isConnecting = true;
    selectedEndpointId = endpointId;
    _pendingOutgoingExchangeEndpointId = endpointId;
    _pendingOutgoingExchangeMode = 'QR';
    _pendingOutgoingExchangeToken = pendingScannedQrInvite?.exchangeToken;
    exchangeStatus = NearbyExchangeStatus.requesting;
    notifyListeners();

    final requested = await _connectWithRetry(endpointId);
    if (!requested) {
      isConnecting = false;
      _pendingOutgoingExchangeEndpointId = null;
      _pendingOutgoingExchangeMode = null;
      _pendingOutgoingExchangeToken = null;
      exchangeStatus = NearbyExchangeStatus.failed;
      lastError = 'QR exchange connection request failed.';
      _addLog(lastError!);
      notifyListeners();
    }
  }

  void _startQrDiscoveryTimeout() {
    _cancelQrDiscoveryTimeout();
    _qrDiscoveryTimer = Timer(qrDiscoveryTimeout, () {
      if (pendingScannedQrInvite == null ||
          connectedEndpointId != null ||
          exchangeStatus == NearbyExchangeStatus.synced) {
        return;
      }

      pendingScannedQrInvite = null;
      _pendingOutgoingExchangeEndpointId = null;
      _pendingOutgoingExchangeMode = null;
      _pendingOutgoingExchangeToken = null;
      isConnecting = false;
      isDiscovering = false;
      unawaited(_repository.stopDiscovery());
      exchangeStatus = NearbyExchangeStatus.failed;
      lastError = 'QR invite endpoint was not found nearby.';
      _addLog(lastError!);
      notifyListeners();
    });
  }

  void _cancelQrDiscoveryTimeout() {
    _qrDiscoveryTimer?.cancel();
    _qrDiscoveryTimer = null;
  }

  void _startSosDiscoveryTimeout() {
    _cancelSosDiscoveryTimeout();
    _isWaitingForSosConnections = false;
    _sosDiscoveryTimer = Timer(sosDiscoveryTimeout, _handleSosDiscoveryTimeout);
  }

  void _handleSosDiscoveryTimeout() {
    if (_activeOutgoingSosRequest == null) {
      return;
    }

    unawaited(_repository.stopDiscovery());
    isDiscovering = false;

    if (_sosFoundEndpointIds.isEmpty) {
      _failOutgoingSos(noNearbyPeopleMessage);
      return;
    }

    _isWaitingForSosConnections = true;
    if (_completeOutgoingSosIfReady()) {
      return;
    }

    exchangeStatus = NearbyExchangeStatus.requesting;
    _addLog('SOS endpoint found; waiting for connection');
    notifyListeners();
    _startSosConnectionTimeout();
  }

  void _startSosConnectionTimeout() {
    _cancelSosDiscoveryTimeout();
    _sosDiscoveryTimer = Timer(sosConnectionTimeout, () {
      if (_activeOutgoingSosRequest == null) {
        return;
      }

      if (_sosRequestSentEndpointIds.isNotEmpty) {
        _completeOutgoingSosSuccess();
      } else {
        _failOutgoingSos('주변 기기를 찾았지만 SOS 전송에 실패했습니다. 다시 요청해주세요.');
      }
    });
  }

  void _cancelSosDiscoveryTimeout() {
    _sosDiscoveryTimer?.cancel();
    _sosDiscoveryTimer = null;
  }

  bool _completeOutgoingSosIfReady() {
    if (!_isWaitingForSosConnections || _sosFoundEndpointIds.isEmpty) {
      return false;
    }
    if (!_sosFoundEndpointIds.every(_sosRequestSentEndpointIds.contains)) {
      return false;
    }

    _completeOutgoingSosSuccess();
    return true;
  }

  void _completeOutgoingSosSuccess() {
    final sentCount = _sosRequestSentEndpointIds.length;
    _cancelSosDiscoveryTimeout();
    unawaited(_repository.stopDiscovery());
    isConnecting = false;
    isDiscovering = false;
    _activeOutgoingSosRequest = null;
    _sosFoundEndpointIds.clear();
    _sosConnectionRequestedEndpointIds.clear();
    _sosRequestSentEndpointIds.clear();
    _isWaitingForSosConnections = false;
    exchangeStatus = NearbyExchangeStatus.synced;
    _addLog('SOS request sent to $sentCount nearby endpoint(s).');
    notifyListeners();
  }

  void _failOutgoingSos(String message) {
    _cancelSosDiscoveryTimeout();
    unawaited(_repository.stopDiscovery());
    isConnecting = false;
    isDiscovering = false;
    _activeOutgoingSosRequest = null;
    _sosFoundEndpointIds.clear();
    _sosConnectionRequestedEndpointIds.clear();
    _sosRequestSentEndpointIds.clear();
    _isWaitingForSosConnections = false;
    exchangeStatus = NearbyExchangeStatus.failed;
    lastError = message;
    _addLog(lastError!);
    notifyListeners();
  }

  void _clearOutgoingSos() {
    _cancelSosDiscoveryTimeout();
    _activeOutgoingSosRequest = null;
    _sosFoundEndpointIds.clear();
    _sosConnectionRequestedEndpointIds.clear();
    _sosRequestSentEndpointIds.clear();
    _isWaitingForSosConnections = false;
  }

  String _newExchangeToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(12, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  void _addLog(String message) {
    final timestamp = DateTime.now().toIso8601String().substring(11, 19);
    _logs.addLast('[$timestamp] $message');
    while (_logs.length > 80) {
      _logs.removeFirst();
    }
    // 실기기 릴리즈 빌드에서도 logcat으로 흐름을 추적할 수 있게 남긴다.
    debugPrint('[nearby] $message');
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    _cancelQrDiscoveryTimeout();
    _cancelSosDiscoveryTimeout();
    super.dispose();
  }
}
