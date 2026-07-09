import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:relink_app/app.dart';

void main() {
  testWidgets('shows nearby control surface', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: RelinkApp()));

    expect(find.text('RE:LINK Nearby'), findsOneWidget);
    expect(find.text('Permissions'), findsOneWidget);
    expect(find.text('Nearby controls'), findsOneWidget);
    expect(find.text('Endpoints'), findsOneWidget);
    expect(find.text('Event log'), findsOneWidget);
  });
}
