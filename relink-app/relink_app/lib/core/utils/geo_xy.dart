import 'package:latlong2/latlong.dart';

/// SurvivalInfo의 정규화 좌표(x/y, 0..1)와 위경도 사이 변환.
/// 오프라인 지도(mbtiles)의 전국 커버리지 범위를 기준으로 삼아
/// 저장된 좌표가 지도 위 실제 위치에 고정되도록 한다.
/// 범위는 OfflineTileDemoPage의 korea* 상수와 같아야 한다.
const double geoMinLat = 33.0;
const double geoMaxLat = 39.5;
const double geoMinLon = 124.0;
const double geoMaxLon = 132.0;

LatLng latLngFromXY(double x, double y) {
  return LatLng(
    geoMinLat + (geoMaxLat - geoMinLat) * y,
    geoMinLon + (geoMaxLon - geoMinLon) * x,
  );
}

/// 위경도를 정규화 x/y로 바꾼다. 커버리지 밖이면 가장자리로 클램프된다.
({double x, double y}) xyFromLatLng(double latitude, double longitude) {
  final x = (longitude - geoMinLon) / (geoMaxLon - geoMinLon);
  final y = (latitude - geoMinLat) / (geoMaxLat - geoMinLat);
  return (x: x.clamp(0.0, 1.0), y: y.clamp(0.0, 1.0));
}
