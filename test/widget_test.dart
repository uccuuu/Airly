import 'package:flutter_test/flutter_test.dart';
import 'package:airly/main.dart';

void main() {
  testWidgets('Airly app builds successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const AirlyApp());

    expect(find.byType(AirlyApp), findsOneWidget);
  });
}
