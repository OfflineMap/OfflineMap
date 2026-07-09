import 'package:geolocator/geolocator.dart';

/// GPS 위치 조회 래퍼. MVP 저장 기준은 지도 상대 좌표(x/y)이므로
/// GPS는 보조 정보로만 쓴다 (docs/data-schema.md 좌표 규칙).
class LocationService {
  const LocationService();

  /// 현재 GPS 위치. 권한 거부/서비스 꺼짐 등 실패 시 null.
  Future<Position?> getCurrentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }
}
