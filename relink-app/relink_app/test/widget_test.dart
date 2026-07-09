import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/features/map/map_screen.dart';

void main() {
  testWidgets('지도 홈 화면이 헤더와 목록을 표시한다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));

    expect(find.text('생존 정보를 입력해주세요'), findsOneWidget);
    expect(find.text('식수'), findsOneWidget);
    expect(find.text('대피소'), findsOneWidget);
    expect(find.text('성수 대피소 급수지'), findsNWidgets(2));
    expect(find.text('좋음'), findsNWidgets(2));
  });

  testWidgets('탭을 누르면 선택 상태가 바뀐다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));

    await tester.tap(find.text('식량'));
    await tester.pump();

    final selected = tester.widget<Text>(find.text('식량'));
    expect(selected.style?.fontWeight, FontWeight.w600);
  });
}
