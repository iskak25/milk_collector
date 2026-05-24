import 'package:flutter_test/flutter_test.dart';
import 'package:milk_collector/app.dart';

void main() {
  testWidgets('App loads login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MilkCollectorApp());
    await tester.pumpAndSettle();
    expect(find.text('Milk Collector'), findsOneWidget);
  });
}
