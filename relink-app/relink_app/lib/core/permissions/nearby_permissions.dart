import 'package:permission_handler/permission_handler.dart';

/// Nearby Connections에 필요한 런타임 권한 요청/점검
/// (docs/nearby-policy.md 권한 정책)
class NearbyPermissions {
  const NearbyPermissions();

  /// Android 12+ Bluetooth 권한과 위치 권한.
  /// 하위 버전에서는 해당 없는 권한이 granted로 처리된다.
  static const List<Permission> required = [
    Permission.location,
    Permission.bluetoothScan,
    Permission.bluetoothAdvertise,
    Permission.bluetoothConnect,
    Permission.nearbyWifiDevices,
  ];

  /// 모든 권한을 요청하고 권한별 상태를 돌려준다.
  Future<Map<Permission, PermissionStatus>> requestAll() {
    return required.request();
  }

  /// 현재 모두 허용된 상태인지 확인한다.
  Future<bool> allGranted() async {
    for (final permission in required) {
      if (!await permission.isGranted) return false;
    }
    return true;
  }

  /// 다시 묻지 않음으로 거부된 권한 목록. 설정 화면 안내에 쓴다.
  Future<List<Permission>> permanentlyDenied() async {
    final result = <Permission>[];
    for (final permission in required) {
      if (await permission.isPermanentlyDenied) result.add(permission);
    }
    return result;
  }
}
