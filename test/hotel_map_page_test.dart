import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/hotel_map_page.dart';

void main() {
  testWidgets('HotelMapPage renders header, map, and retry action', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HotelMapPage()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Nearby Hotels Map'), findsOneWidget);
    expect(find.byIcon(Icons.my_location), findsOneWidget);

    final retryButton = find.text('Retry');
    if (retryButton.evaluate().isNotEmpty) {
      await tester.tap(retryButton);
      await tester.pump(const Duration(milliseconds: 200));
    }

    // Dispose the map cleanly so no background timers remain
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
