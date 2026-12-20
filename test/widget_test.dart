import 'package:flutter_test/flutter_test.dart';
import 'package:rogertag/main.dart';

void main() {
  testWidgets('RogerTag loads lookup screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RogerTagApp());
    expect(find.text('RogerTag'), findsOneWidget);
    expect(find.text('Scan'), findsOneWidget);
  });
}
