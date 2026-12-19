import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';
import 'package:flutter_test/flutter_test.dart';

// Keep these regressions runnable on the minimum Flutter SDK.
void main() {
  testWidgets('a simultaneous resize and breakpoint change needs only medium',
      (tester) async {
    final panel = AdaptiveLayout.container(
      mediumBuilder: (_, __) => const SizedBox.shrink(),
    );

    await tester.pumpWidget(_mediumPanel(panel, wide: false));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(_mediumPanel(panel, wide: true));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a simultaneous resize keeps medium state with a distinct fallback',
      (tester) async {
    final medium = StatefulBuilder(builder: (_, __) => const SizedBox.shrink());
    const fallback = SizedBox.expand();
    final panel = AdaptiveLayout.container(
      mediumBuilder: (_, __) => medium,
      child: fallback,
    );

    await tester.pumpWidget(_mediumPanel(panel, wide: false));
    final state = tester.state(find.byWidget(medium));
    await tester.pumpWidget(_mediumPanel(panel, wide: true));
    expect(find.byWidget(fallback), findsNothing);
    expect(tester.state(find.byWidget(medium)), same(state));
  });

  testWidgets('rapid resizes select medium once per frame without fading',
      (tester) async {
    final calls = <ScreenSize>[];
    final panel = AdaptiveLayout.container(
      smallBuilder: _record(calls, ScreenSize.small),
      mediumBuilder: _record(calls, ScreenSize.medium),
      largeBuilder: _record(calls, ScreenSize.large),
      transitionDuration: const Duration(milliseconds: 200),
    );
    final wide = ValueNotifier(false);
    addTearDown(wide.dispose);
    await tester.pumpWidget(ValueListenableBuilder<bool>(
      valueListenable: wide,
      builder: (_, value, __) => _mediumPanel(panel, wide: value),
    ));
    expect(calls, [ScreenSize.medium]);
    for (var i = 0; i < 20; i++) {
      calls.clear();
      wide.value = !wide.value;
      await tester.pump(const Duration(milliseconds: 16));
      expect(calls, [ScreenSize.medium]);
      final fade = tester.widget<FadeTransition>(find.byType(FadeTransition));
      expect(fade.opacity.value, 1);
    }
  });

  testWidgets('validates simultaneous inherited and explicit changes together',
      (tester) async {
    final calls = <ScreenSize>[];
    await tester.pumpWidget(_settings(400, _fixedPanel(600, calls)));
    expect(calls, [ScreenSize.medium]);
    // The new small breakpoint exceeds the old medium breakpoint.
    await tester.pumpWidget(_settings(650, _fixedPanel(800, calls)));
    expect(tester.takeException(), isNull);
    expect(calls, [ScreenSize.medium, ScreenSize.small]);
  });

  testWidgets('a fixed panel tracks only effective breakpoint changes',
      (tester) async {
    final calls = <ScreenSize>[];
    final panel = _fixedPanel(600, calls);
    await tester.pumpWidget(_settings(400, panel, medium: 450));
    // The explicit medium breakpoint masks this inherited change.
    await tester.pumpWidget(_settings(400, panel));
    expect(calls, [ScreenSize.medium]);
    await tester.pumpWidget(_settings(500, panel));
    expect(calls, [ScreenSize.medium, ScreenSize.small]);
    await tester.pumpWidget(_settings(650, panel));
    expect(tester.takeException(), isA<ArgumentError>());
  });
}

Widget _mediumPanel(Widget panel, {required bool wide}) => BreakpointsSetting(
      smallScreenBreakpoint: wide ? 600 : 400,
      mediumScreenBreakpoint: wide ? 800 : 600,
      child: Center(child: SizedBox(width: wide ? 700 : 500, child: panel)),
    );

Widget _settings(int small, Widget panel, {int medium = 900}) =>
    BreakpointsSetting(
      smallScreenBreakpoint: small,
      mediumScreenBreakpoint: medium,
      child: panel,
    );

AdaptiveBuilder _record(List<ScreenSize> calls, ScreenSize size) => (_, __) {
      calls.add(size);
      return const SizedBox.expand();
    };

Widget _fixedPanel(int medium, List<ScreenSize> calls) => Center(
      child: SizedBox(
        width: 500,
        child: AdaptiveLayout.container(
          mediumBreakpoint: medium,
          smallBuilder: _record(calls, ScreenSize.small),
          mediumBuilder: _record(calls, ScreenSize.medium),
        ),
      ),
    );
