import 'package:flutter_test/flutter_test.dart';
import 'package:premiere_application/main.dart';

void main() {
  testWidgets('Guett Guii Track démarre correctement', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GuettGuiiApp());

    await tester.pump();
  });
}
