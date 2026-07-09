import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/app.dart';
import 'package:relink_app/features/map/offline_tile_demo_page.dart';

void main() {
  testWidgets('app opens the offline tile map', (tester) async {
    final neverCompletes = Completer<Never>();

    await tester.pumpWidget(
      RelinkApp(
        tileProviderLoader: () => neverCompletes.future,
        locationStreamLoader: () => const Stream.empty(),
      ),
    );

    expect(find.byType(OfflineTileDemoPage), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
