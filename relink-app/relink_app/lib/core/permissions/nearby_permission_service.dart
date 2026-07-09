import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class NearbyPermissionSnapshot {
  const NearbyPermissionSnapshot({
    required this.androidSdkInt,
    required this.statuses,
    required this.locationServiceEnabled,
  });

  final int? androidSdkInt;
  final Map<Permission, PermissionStatus> statuses;
  final bool locationServiceEnabled;

  bool get allGranted => statuses.values.every(_isUsable);

  bool get canUseNearby => allGranted && locationServiceEnabled;

  List<Permission> get deniedPermissions => statuses.entries
      .where((entry) => !_isUsable(entry.value))
      .map((entry) => entry.key)
      .toList(growable: false);

  bool get hasPermanentDenial => statuses.values.any(
    (status) => status.isPermanentlyDenied || status.isRestricted,
  );

  static bool _isUsable(PermissionStatus status) =>
      status.isGranted || status.isLimited;
}

class NearbyPermissionService {
  NearbyPermissionService({DeviceInfoPlugin? deviceInfo})
    : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _deviceInfo;

  Future<NearbyPermissionSnapshot> check() async {
    final androidSdkInt = await _androidSdkInt();
    final permissions = _permissionsFor(androidSdkInt);
    final statuses = <Permission, PermissionStatus>{};

    for (final permission in permissions) {
      statuses[permission] = await permission.status;
    }

    return NearbyPermissionSnapshot(
      androidSdkInt: androidSdkInt,
      statuses: statuses,
      locationServiceEnabled: await _isLocationServiceEnabled(),
    );
  }

  Future<NearbyPermissionSnapshot> request() async {
    final androidSdkInt = await _androidSdkInt();
    final permissions = _permissionsFor(androidSdkInt);
    final statuses = await permissions.request();

    return NearbyPermissionSnapshot(
      androidSdkInt: androidSdkInt,
      statuses: statuses,
      locationServiceEnabled: await _isLocationServiceEnabled(),
    );
  }

  List<Permission> _permissionsFor(int? androidSdkInt) {
    if (!Platform.isAndroid) {
      return const <Permission>[];
    }

    final permissions = <Permission>[Permission.locationWhenInUse];

    if (androidSdkInt == null || androidSdkInt >= 31) {
      permissions.addAll([
        Permission.bluetoothScan,
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
      ]);
    }

    if (androidSdkInt == null || androidSdkInt >= 32) {
      permissions.add(Permission.nearbyWifiDevices);
    }

    return permissions;
  }

  Future<int?> _androidSdkInt() async {
    if (!Platform.isAndroid) {
      return null;
    }
    final info = await _deviceInfo.androidInfo;
    return info.version.sdkInt;
  }

  Future<bool> _isLocationServiceEnabled() async {
    if (!Platform.isAndroid) {
      return true;
    }
    return Permission.locationWhenInUse.serviceStatus.isEnabled;
  }
}

String nearbyPermissionLabel(Permission permission) {
  if (permission == Permission.locationWhenInUse) {
    return 'location';
  }
  if (permission == Permission.bluetoothScan) {
    return 'bluetooth scan';
  }
  if (permission == Permission.bluetoothAdvertise) {
    return 'bluetooth advertise';
  }
  if (permission == Permission.bluetoothConnect) {
    return 'bluetooth connect';
  }
  if (permission == Permission.nearbyWifiDevices) {
    return 'nearby wi-fi devices';
  }
  return permission.toString();
}
