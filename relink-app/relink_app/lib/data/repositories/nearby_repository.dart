import '../../core/permissions/nearby_permission_service.dart';
import '../../services/nearby_service.dart';

class NearbyRepository {
  NearbyRepository({
    NearbyService? nearbyService,
    NearbyPermissionService? permissionService,
  }) : _nearbyService = nearbyService ?? NearbyService(),
       _permissionService = permissionService ?? NearbyPermissionService();

  final NearbyService _nearbyService;
  final NearbyPermissionService _permissionService;

  Stream<NearbyEvent> get events => _nearbyService.events;

  Future<NearbyPermissionSnapshot> checkPermissions() =>
      _permissionService.check();

  Future<NearbyPermissionSnapshot> requestPermissions() =>
      _permissionService.request();

  Future<bool> startAdvertising(String deviceName) =>
      _nearbyService.startAdvertising(deviceName: deviceName);

  Future<bool> startDiscovery(String deviceName) =>
      _nearbyService.startDiscovery(deviceName: deviceName);

  Future<void> stopAdvertising() => _nearbyService.stopAdvertising();

  Future<void> stopDiscovery() => _nearbyService.stopDiscovery();

  Future<bool> connect({
    required String deviceName,
    required String endpointId,
  }) => _nearbyService.requestConnection(
    deviceName: deviceName,
    endpointId: endpointId,
  );

  Future<void> sendHello({
    required String endpointId,
    required String senderDeviceId,
  }) => _nearbyService.sendHello(
    endpointId: endpointId,
    senderDeviceId: senderDeviceId,
  );

  Future<void> dispose() => _nearbyService.dispose();
}
