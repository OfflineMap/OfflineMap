import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/app.dart';
import 'package:relink_app/features/map/offline_tile_demo_page.dart';

void main() {
  testWidgets('renders bundled offline tile map', (tester) async {
    await tester.pumpWidget(const RelinkApp());

    expect(find.byType(OfflineTileDemoPage), findsOneWidget);

    final tileLayer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(tileLayer.urlTemplate, OfflineTileDemoPage.tileUrlTemplate);
    expect(tileLayer.tileProvider, isA<AssetTileProvider>());
  });
}
