import '../../core/permissions/nearby_permission_service.dart';
import '../models/nearby_survival_item.dart';
import 'survival_info_exchange_source.dart';
import '../../services/nearby_service.dart';

abstract class NearbyRepositoryContract {
  Stream<NearbyEvent> get events;

  Future<NearbyPermissionSnapshot> checkPermissions();

  Future<NearbyPermissionSnapshot> requestPermissions();

  Future<bool> startAdvertising(String deviceName);

  Future<bool> startDiscovery(String deviceName);

  Future<void> stopAdvertising();

  Future<void> stopDiscovery();

  Future<void> stopAllEndpoints();

  Future<void> disconnectFromEndpoint(String endpointId);

  Future<bool> connect({
    required String deviceName,
    required String endpointId,
  });

  Future<void> sendHello({
    required String endpointId,
    required String senderDeviceId,
  });

  Future<void> sendExchangeRequest({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    String? exchangeMode,
    String? exchangeToken,
  });

  Future<void> sendExchangeResponse({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    required bool accepted,
  });

  Future<void> sendSosRequest({
    required String endpointId,
    required SosRequestPayload request,
  });

  Future<void> sendSurvivalSync({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
  });

  Future<void> mergeRemoteSurvivalItems(List<SurvivalInfoItem> items);

  Future<void> dispose();
}

class NearbyRepository implements NearbyRepositoryContract {
  NearbyRepository({
    NearbyService? nearbyService,
    NearbyPermissionService? permissionService,
    SurvivalInfoExchangeSource? survivalInfoSource,
  }) : _nearbyService = nearbyService ?? NearbyService(),
       _permissionService = permissionService ?? NearbyPermissionService(),
       _survivalInfoSource =
           survivalInfoSource ?? InMemorySurvivalInfoExchangeSource();

  final NearbyService _nearbyService;
  final NearbyPermissionService _permissionService;
  final SurvivalInfoExchangeSource _survivalInfoSource;

  @override
  Stream<NearbyEvent> get events => _nearbyService.events;

  @override
  Future<NearbyPermissionSnapshot> checkPermissions() =>
      _permissionService.check();

  @override
  Future<NearbyPermissionSnapshot> requestPermissions() =>
      _permissionService.request();

  @override
  Future<bool> startAdvertising(String deviceName) =>
      _nearbyService.startAdvertising(deviceName: deviceName);

  @override
  Future<bool> startDiscovery(String deviceName) =>
      _nearbyService.startDiscovery(deviceName: deviceName);

  @override
  Future<void> stopAdvertising() => _nearbyService.stopAdvertising();

  @override
  Future<void> stopDiscovery() => _nearbyService.stopDiscovery();

  @override
  Future<void> stopAllEndpoints() => _nearbyService.stopAllEndpoints();

  @override
  Future<void> disconnectFromEndpoint(String endpointId) =>
      _nearbyService.disconnectFromEndpoint(endpointId);

  @override
  Future<bool> connect({
    required String deviceName,
    required String endpointId,
  }) => _nearbyService.requestConnection(
    deviceName: deviceName,
    endpointId: endpointId,
  );

  @override
  Future<void> sendHello({
    required String endpointId,
    required String senderDeviceId,
  }) => _nearbyService.sendHello(
    endpointId: endpointId,
    senderDeviceId: senderDeviceId,
  );

  @override
  Future<void> sendExchangeRequest({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    String? exchangeMode,
    String? exchangeToken,
  }) => _nearbyService.sendExchangeRequest(
    endpointId: endpointId,
    senderDeviceId: senderDeviceId,
    senderName: senderName,
    exchangeMode: exchangeMode,
    exchangeToken: exchangeToken,
  );

  @override
  Future<void> sendExchangeResponse({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    required bool accepted,
  }) => _nearbyService.sendExchangeResponse(
    endpointId: endpointId,
    senderDeviceId: senderDeviceId,
    senderName: senderName,
    accepted: accepted,
  );

  @override
  Future<void> sendSosRequest({
    required String endpointId,
    required SosRequestPayload request,
  }) => _nearbyService.sendSosRequest(endpointId: endpointId, request: request);

  @override
  Future<void> sendSurvivalSync({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
  }) async {
    final items = await _survivalInfoSource.loadLocalItems();
    await _nearbyService.sendSurvivalSync(
      endpointId: endpointId,
      senderDeviceId: senderDeviceId,
      senderName: senderName,
      items: items,
    );
  }

  @override
  Future<void> mergeRemoteSurvivalItems(List<SurvivalInfoItem> items) =>
      _survivalInfoSource.mergeRemoteItems(items);

  @override
  Future<void> dispose() => _nearbyService.dispose();
}
