import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('changes to either inherited breakpoint update the same layout',
      (tester) async {
    final layout = _layout();
    Widget settings(int small, int medium) => BreakpointsSetting(
          smallScreenBreakpoint: small,
          mediumScreenBreakpoint: medium,
          child: layout,
        );

    await _pump(tester, settings(500, 600));
    _expectSize(ScreenSize.small);
    final element = tester.element(find.byType(AdaptiveLayout));

    await _pump(tester, settings(300, 600));
    _expectSize(ScreenSize.medium);

    await _pump(tester, settings(300, 450));
    _expectSize(ScreenSize.large);
    expect(tester.element(find.byType(AdaptiveLayout)), same(element));
  });

  testWidgets('explicit small breakpoint wins and medium is inherited',
      (tester) async {
    final tree = BreakpointsSetting(
      smallScreenBreakpoint: 350,
      mediumScreenBreakpoint: 550,
      child: _layout(BreakpointsQualifier(smallBreakpoint: 450)),
    );

    await _pump(tester, tree, width: 425);
    _expectSize(ScreenSize.small);
    await _pump(tester, tree, width: 575);
    _expectSize(ScreenSize.large);
  });

  testWidgets('explicit medium breakpoint wins and small is inherited',
      (tester) async {
    final tree = BreakpointsSetting(
      smallScreenBreakpoint: 450,
      mediumScreenBreakpoint: 650,
      child: _layout(BreakpointsQualifier(mediumBreakpoint: 550)),
    );

    await _pump(tester, tree, width: 425);
    _expectSize(ScreenSize.small);
    await _pump(tester, tree, width: 575);
    _expectSize(ScreenSize.large);
  });

  group('resolved breakpoints', () {
    for (final value in [
      -1,
      double.nan,
      double.infinity,
      double.negativeInfinity,
    ]) {
      testWidgets('rejects $value as the small breakpoint', (tester) async {
        await _pump(
            tester, _layout(BreakpointsQualifier(smallBreakpoint: value)));
        expect(tester.takeException(), isA<ArgumentError>());
      });

      testWidgets('rejects $value as the inherited medium breakpoint',
          (tester) async {
        await _pump(
          tester,
          BreakpointsSetting(
            smallScreenBreakpoint: 500,
            mediumScreenBreakpoint: value,
            child: _layout(),
          ),
        );
        expect(tester.takeException(), isA<ArgumentError>());
      });
    }

    testWidgets('rejects reversed explicit, default and inherited pairs',
        (tester) async {
      final explicit =
          BreakpointsQualifier(smallBreakpoint: 700, mediumBreakpoint: 600);
      final partial = BreakpointsQualifier(smallBreakpoint: 700);
      await _pump(tester, _layout(explicit));
      expect(tester.takeException(), isA<ArgumentError>());

      await _pump(tester, _layout(partial));
      expect(tester.takeException(), isA<ArgumentError>());

      await _pump(
        tester,
        BreakpointsSetting(
          smallScreenBreakpoint: 300,
          mediumScreenBreakpoint: 450,
          child: _layout(BreakpointsQualifier(smallBreakpoint: 500)),
        ),
      );
      expect(
        tester.takeException(),
        isA<ArgumentError>().having(
          (error) => error.message,
          'resolved thresholds',
          allOf(contains('smallBreakpoint=500'),
              contains('mediumBreakpoint=450')),
        ),
      );
    });

    testWidgets('zero overrides an invalid inherited breakpoint',
        (tester) async {
      await _pump(
        tester,
        BreakpointsSetting(
          smallScreenBreakpoint: double.nan,
          mediumScreenBreakpoint: 600,
          child: _layout(BreakpointsQualifier(smallBreakpoint: 0)),
        ),
        width: 300,
      );
      _expectSize(ScreenSize.medium);
    });

    testWidgets('fractional thresholds include their upper boundaries',
        (tester) async {
      final layout = _layout(BreakpointsQualifier(
        smallBreakpoint: 450.25,
        mediumBreakpoint: 650.25,
      ));
      await _pump(tester, layout, width: 450.25);
      _expectSize(ScreenSize.small);
      await _pump(tester, layout, width: 650.25);
      _expectSize(ScreenSize.medium);
    });

    testWidgets('equal breakpoints keep the boundary small and skip medium',
        (tester) async {
      final layout = _layout(BreakpointsQualifier(smallBreakpoint: 600));
      await _pump(tester, layout, width: 600);
      _expectSize(ScreenSize.small);
      await _pump(tester, layout, width: 600.25);
      _expectSize(ScreenSize.large);
    });
  });

  testWidgets('fractional sizes above each breakpoint enter the next bucket',
      (tester) async {
    final layout = _layout();
    await _pump(tester, layout, width: 400.25);
    _expectSize(ScreenSize.medium);
    await _pump(tester, layout, width: 600.25);
    _expectSize(ScreenSize.large);
  });

  testWidgets('a custom qualifier selects the builder', (tester) async {
    await _pump(tester, _layout(_AlwaysLarge()));
    _expectSize(ScreenSize.large);
  });

  testWidgets('an unrelated builder cannot replace a missing builder and child',
      (tester) async {
    await _pump(
      tester,
      AdaptiveLayout(smallBuilder: (_, __) => const SizedBox.shrink()),
    );
    expect(tester.takeException(), isA<UnimplementedError>());
  });
}

class _AlwaysLarge implements ScreenSizeQualifier {
  @override
  ScreenSize qualify(BuildContext context) => ScreenSize.large;
}

AdaptiveLayout _layout([ScreenSizeQualifier? qualifier]) => AdaptiveLayout(
      qualifier: qualifier,
      smallBuilder: (_, __) => const SizedBox(key: ValueKey(ScreenSize.small)),
      mediumBuilder: (_, __) =>
          const SizedBox(key: ValueKey(ScreenSize.medium)),
      largeBuilder: (_, __) => const SizedBox(key: ValueKey(ScreenSize.large)),
    );

void _expectSize(ScreenSize size) {
  expect(find.byKey(ValueKey(size)), findsOneWidget);
}

Future<void> _pump(WidgetTester tester, Widget child,
    {double width = 500}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery.fromView(
      view: tester.view,
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    ),
  );
}
