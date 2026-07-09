import 'package:latlong2/latlong.dart';

import 'offline_tile_demo_page.dart';

/// SurvivalInfo의 정규화 좌표(x/y, 0..1)와 위경도 사이 변환.
/// 오프라인 지도(mbtiles)의 전국 커버리지 범위를 기준으로 삼아
/// 등록 위치가 지도 위 실제 위치에 고정되도록 한다.
LatLng latLngFromXY(double x, double y) {
  return LatLng(
    OfflineTileDemoPage.koreaMinLat +
        (OfflineTileDemoPage.koreaMaxLat - OfflineTileDemoPage.koreaMinLat) * y,
    OfflineTileDemoPage.koreaMinLon +
        (OfflineTileDemoPage.koreaMaxLon - OfflineTileDemoPage.koreaMinLon) * x,
  );
}

/// 위경도를 정규화 x/y로 바꾼다. 커버리지 밖이면 가장자리로 클램프된다.
({double x, double y}) xyFromLatLng(double latitude, double longitude) {
  final x = (longitude - OfflineTileDemoPage.koreaMinLon) /
      (OfflineTileDemoPage.koreaMaxLon - OfflineTileDemoPage.koreaMinLon);
  final y = (latitude - OfflineTileDemoPage.koreaMinLat) /
      (OfflineTileDemoPage.koreaMaxLat - OfflineTileDemoPage.koreaMinLat);
  return (x: x.clamp(0.0, 1.0), y: y.clamp(0.0, 1.0));
}
