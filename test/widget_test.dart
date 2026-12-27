import 'package:flutter_test/flutter_test.dart';
import 'package:rogertag/main.dart';

void main() {
  testWidgets('RogerTagApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const RogerTagApp());
  });
}
