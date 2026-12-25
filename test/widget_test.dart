import 'package:flutter_test/flutter_test.dart';
import 'package:rogertag/main.dart';
import 'package:rogertag/services/theme_controller.dart';

void main() {
  testWidgets('RogerTagApp smoke test', (WidgetTester tester) async {
    final themeController = ThemeController();
    await tester.pumpWidget(RogerTagApp(themeController: themeController));
  });
}
