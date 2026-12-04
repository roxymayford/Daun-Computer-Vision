import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/main.dart';

void main() {
  // T1.1 / NFR-04: Verify root app widget renders cleanly after scaffold.
  testWidgets('TomasickApp renders initial placeholder', (tester) async {
    await tester.pumpWidget(const TomasickApp());

    expect(find.text('tomasick'), findsOneWidget);
  });
}
