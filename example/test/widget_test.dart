import 'package:flutter_adaptive_layout_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Increment changes the counter from 0 to 1', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    await tester.tap(find.text('Increment'));
    await tester.pump();

    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });
}
