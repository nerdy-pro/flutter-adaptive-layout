import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout_example/home_page.dart';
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

  testWidgets('Counter survives a medium to small and back resize',
      (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1.0;
    const medium = Size(500, 800);
    tester.view.physicalSize = medium;
    await tester.pumpWidget(const MyApp());
    final page = find.byType(MyHomePage);
    expect(tester.getSize(page).width, 400);

    await tester.tap(find.text('Increment'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    tester.view.physicalSize = const Size(350, 800);
    await tester.pumpAndSettle();
    expect(tester.getSize(page).width, 350);
    expect(find.text('1'), findsOneWidget);

    tester.view.physicalSize = medium;
    await tester.pumpAndSettle();
    expect(tester.getSize(page).width, 400);
    expect(find.text('1'), findsOneWidget);
  });
}
