import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_app/main.dart';

void main() {
  testWidgets('Simbo Delivery Smoke Test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: SimboDeliveryApp(),
      ),
    );

    // Verify that the splash or initial progress loader starts up
    expect(find.byType(SimboDeliveryApp), findsOneWidget);
  });
}
