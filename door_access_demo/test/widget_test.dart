import 'package:flutter_test/flutter_test.dart';

import 'package:door_access_demo/main.dart';

void main() {
  testWidgets('app builds', (WidgetTester tester) async {
    await tester.pumpWidget(const DoorAccessApp());
    // BLE stack schedules short timers on first frame; advance past them before teardown.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Door access'), findsOneWidget);
  });
}
