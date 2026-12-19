import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';
import 'package:flutter_test/flutter_test.dart';

const _duration = Duration(milliseconds: 400);
const _quarter = Duration(milliseconds: 100);

void main() {
  testWidgets('category changes are immediate by default', (tester) async {
    var taps = 0;
    final fallback = GestureDetector(onTap: () => taps++);
    await _mount(
      tester,
      AdaptiveLayout(
        mediumBuilder: (_, __) => const SizedBox.expand(),
        child: fallback,
      ),
    );
    expect(find.byWidget(fallback), findsNothing);
    await _resize(tester, 700);
    expect(find.byWidget(fallback), findsOneWidget);
    expect(find.byType(FadeTransition), findsNothing);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.tap(find.byWidget(fallback));
    expect(taps, 1);
  });

  for (final container in [false, true]) {
    final mode = container ? 'container' : 'screen';
    final createLayout =
        container ? AdaptiveLayout.container : AdaptiveLayout.new;
    for (final enableFirst in [false, true]) {
      final timing = enableFirst ? 'one frame before' : 'in the same frame as';
      testWidgets('$mode fades when enabled $timing a category change',
          (tester) async {
        late ScreenSize selected;
        AdaptiveBuilder select(ScreenSize size) => (_, child) {
              selected = size;
              return child!;
            };
        final child = StatefulBuilder(
          builder: (_, __) => const ColoredBox(color: Color(0xff336699)),
        );
        AdaptiveLayout layout(Duration duration) => createLayout(
              transitionDuration: duration,
              transitionCurve: Curves.linear,
              smallBuilder: select(ScreenSize.small),
              mediumBuilder: select(ScreenSize.medium),
              child: child,
            );

        await _mount(tester, layout(Duration.zero), width: 400);
        final state = tester.state(find.byWidget(child));
        expect(selected, ScreenSize.small);
        expect(find.byType(FadeTransition), findsNothing);
        final enabled = layout(_duration);
        if (enableFirst) {
          await _mount(tester, enabled, width: 400);
          expect(_opacity(tester), 1);
        }

        await _mount(tester, enabled, width: 401);
        expect(selected, ScreenSize.medium);
        expect(_opacity(tester), 0);
        expect(find.byWidget(child).hitTestable(), findsNothing);
        await tester.pump(_quarter);
        expect(_opacity(tester), closeTo(0.25, 0.001));
        expect(find.byWidget(child).hitTestable(), findsOneWidget);
        // An unrelated MediaQuery change must not restart the fade.
        tester.view.viewInsets = const FakeViewPadding(bottom: 120);
        await tester.pump(_quarter * 3);
        expect(_opacity(tester), 1);
        expect(tester.state(find.byWidget(child)), same(state));
      });
    }

    testWidgets('$mode ignores taps only while the layout is transparent',
        (tester) async {
      var taps = 0;
      var builds = 0;
      final child = StatefulBuilder(
        builder: (_, __) => GestureDetector(onTap: () => taps++),
      );
      Widget large(BuildContext context, Widget? child) {
        builds++;
        return child!;
      }

      const delay = Interval(0.5, 1);
      final layout = container
          ? AdaptiveLayout.container(
              transitionDuration: _duration,
              transitionCurve: delay,
              largeBuilder: large,
              child: child,
            )
          : AdaptiveLayout(
              transitionDuration: _duration,
              transitionCurve: delay,
              largeBuilder: large,
              child: child,
            );
      Future<void> tapAndExpect(int count) async {
        await tester.tapAt(tester.getCenter(find.byWidget(child)));
        expect(taps, count);
      }

      await _mount(tester, layout);
      final state = tester.state(find.byWidget(child));
      await _resize(tester, 700);
      await tester.pump(_quarter);
      expect(_opacity(tester), 0);
      await tapAndExpect(0);

      // Opacities 0.001 and 0.002 paint with alpha 0 and 1 respectively.
      const step = Duration(microseconds: 200);
      await tester.pump(_quarter + step);
      expect(_opacity(tester), closeTo(0.001, 0.00001));
      await tapAndExpect(0);
      await tester.pump(step);
      expect(_opacity(tester), closeTo(0.002, 0.00001));
      await tapAndExpect(1);
      await tester.pumpAndSettle();
      expect(_opacity(tester), 1);
      await tapAndExpect(2);
      expect(builds, 1);

      await _resize(tester, 500);
      await tester.pump(_quarter * 3);
      await _resize(tester, 700);
      expect(_opacity(tester), 0);
      await tapAndExpect(2);
      addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      expect(_opacity(tester), 1);
      await tapAndExpect(3);
      expect(builds, 2);
      expect(tester.state(find.byWidget(child)), same(state));
    });

    testWidgets('$mode honors the full fade when MediaQuery allows motion',
        (tester) async {
      addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      final layout = container
          ? const AdaptiveLayout.container(
              transitionDuration: _duration,
              transitionCurve: Curves.linear,
              child: SizedBox.shrink(),
            )
          : const AdaptiveLayout(
              transitionDuration: _duration,
              transitionCurve: Curves.linear,
              child: SizedBox.shrink(),
            );

      await _mount(tester, _withReducedMotion(layout, false));
      await _resize(tester, 700);
      expect(_opacity(tester), 0);
      await tester.pump(_quarter);
      expect(_opacity(tester), closeTo(0.25, 0.001));
      await tester.pump(_quarter * 3);
      expect(_opacity(tester), 1);
    });
  }

  testWidgets('only category changes start a fade, preserving compatible state',
      (tester) async {
    final calls = <ScreenSize>[];
    AdaptiveBuilder record(ScreenSize size) => (_, child) {
          calls.add(size);
          return child!;
        };
    final child = StatefulBuilder(builder: (_, __) => const SizedBox.shrink());
    await _mount(
      tester,
      AdaptiveLayout(
        transitionDuration: _duration,
        transitionCurve: Curves.easeIn,
        mediumBuilder: record(ScreenSize.medium),
        largeBuilder: record(ScreenSize.large),
        child: child,
      ),
    );
    final state = tester.state(find.byWidget(child));
    expect(_opacity(tester), 1);
    await _resize(tester, 550);
    expect(_opacity(tester), 1);

    await _resize(tester, 700);
    expect(_opacity(tester), 0);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(Curves.easeIn.transform(0.25), 0.001));
    await _resize(tester, 750);
    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(Curves.easeIn.transform(0.5), 0.001));
    await tester.pump(_quarter * 2);
    expect(_opacity(tester), 1);
    expect(tester.state(find.byWidget(child)), same(state));
    expect(calls, [
      ScreenSize.medium,
      ScreenSize.medium,
      ScreenSize.large,
      ScreenSize.large,
    ]);
  });

  testWidgets('rapid changes keep one keyed child in the latest layout',
      (tester) async {
    final child = StatefulBuilder(
      key: GlobalKey(),
      builder: (_, __) => const SizedBox.shrink(),
    );
    await _mount(
      tester,
      AdaptiveLayout(
        transitionDuration: _duration,
        transitionCurve: Curves.linear,
        smallBuilder: (_, child) => Center(child: child),
        largeBuilder: (_, child) => Padding(
          padding: const EdgeInsets.all(8),
          child: child,
        ),
        child: child,
      ),
    );
    final state = tester.state(find.byWidget(child));
    await _resize(tester, 700);
    await tester.pump(_quarter);
    expect(find.byType(Padding), findsOneWidget);
    expect(_opacity(tester), closeTo(0.25, 0.001));
    await _resize(tester, 350);
    expect(find.byType(Padding), findsNothing);
    expect(find.byType(Center), findsOneWidget);
    expect(_opacity(tester), 0);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(0.25, 0.001));
    await _resize(tester, 500);
    expect(find.byType(Center), findsNothing);
    expect(_opacity(tester), 0);
    expect(tester.state(find.byWidget(child)), same(state));
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
    expect(tester.state(find.byWidget(child)), same(state));
  });

  testWidgets('a custom qualifier can trigger a fade without resizing',
      (tester) async {
    await _mount(
      tester,
      AdaptiveLayout(
        transitionDuration: _duration,
        qualifier: const _InsetQualifier(),
        smallBuilder: (_, __) => const Center(),
        child: const SizedBox.shrink(),
      ),
    );
    expect(find.byType(Center), findsNothing);
    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(find.byType(Center), findsOneWidget);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(Curves.easeOut.transform(0.25), 0.001));
    await tester.pumpAndSettle();
  });

  testWidgets('switching sizing strategies keeps a same-category fade running',
      (tester) async {
    final child = StatefulBuilder(builder: (_, __) => const SizedBox.shrink());
    final screen = AdaptiveLayout(
      transitionDuration: _duration,
      transitionCurve: Curves.linear,
      child: child,
    );
    final panel = AdaptiveLayout.container(
      transitionDuration: _duration,
      transitionCurve: Curves.linear,
      child: child,
    );

    await _mount(tester, screen);
    final state = tester.state(find.byWidget(child));
    await _resize(tester, 700);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(0.25, 0.001));
    await _mount(tester, panel, width: 700);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(0.5, 0.001));
    await _mount(tester, screen, width: 700);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(0.75, 0.001));
    expect(tester.state(find.byWidget(child)), same(state));
    await tester.pumpAndSettle();
  });

  testWidgets('containers follow platform motion settings without a MediaQuery',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(800, 900);
    addTearDown(tester.view.reset);
    const panel = AdaptiveLayout.container(
      transitionDuration: _duration,
      transitionCurve: Curves.linear,
      child: SizedBox.shrink(),
    );
    Future<void> resizePanel(double width) => tester.pumpWidget(
          RawView(
            view: tester.view,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Center(child: SizedBox(width: width, child: panel)),
            ),
          ),
          wrapWithView: false,
        );

    await resizePanel(500);
    await resizePanel(600);
    expect(_opacity(tester), 1);
    await resizePanel(601);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(0.25, 0.001));

    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    expect(_opacity(tester), 1);
    await resizePanel(500);
    expect(_opacity(tester), 1);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('a fading container switches to inherited motion settings',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(500, 900);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final child = StatefulBuilder(builder: (_, __) => const SizedBox.shrink());
    final panel = AdaptiveLayout.container(
      key: GlobalKey(),
      transitionDuration: _duration,
      transitionCurve: Curves.linear,
      child: child,
    );
    Future<void> mount([MediaQueryData? media]) => tester.pumpWidget(
          RawView(
            view: tester.view,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child:
                  media == null ? panel : MediaQuery(data: media, child: panel),
            ),
          ),
          wrapWithView: false,
        );

    await mount();
    final state = tester.state(find.byWidget(child));
    await _resize(tester, 700);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(0.25, 0.001));

    await mount(const MediaQueryData(disableAnimations: false));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump(_quarter);
    expect(_opacity(tester), closeTo(0.5, 0.001));
    expect(tester.state(find.byWidget(child)), same(state));

    await mount(const MediaQueryData(disableAnimations: true));
    expect(_opacity(tester), 1);
    expect(tester.state(find.byWidget(child)), same(state));
    expect(tester.binding.transientCallbackCount, 0);
  });

  void verifyDisabled(
    String reason,
    Widget Function(AdaptiveLayout layout, bool disabled) configure,
  ) {
    testWidgets('$reason stops an active fade and skips subsequent changes',
        (tester) async {
      final child =
          StatefulBuilder(builder: (_, __) => const SizedBox.shrink());
      final layout =
          AdaptiveLayout(transitionDuration: _duration, child: child);
      await _mount(tester, configure(AdaptiveLayout(child: child), true),
          width: 400);
      await _mount(tester, configure(layout, true));
      expect(_opacity(tester), 1);
      expect(tester.binding.transientCallbackCount, 0);

      await _mount(tester, configure(layout, false));
      expect(_opacity(tester), 1);
      expect(tester.binding.transientCallbackCount, 0);
      final state = tester.state(find.byWidget(child));
      await _resize(tester, 700);
      await tester.pump(_quarter);
      expect(_opacity(tester), inExclusiveRange(0, 1));

      await _mount(tester, configure(layout, true), width: 700);
      expect(_opacity(tester), 1);
      expect(tester.binding.transientCallbackCount, 0);
      await _resize(tester, 350);
      expect(_opacity(tester), 1);
      expect(tester.binding.transientCallbackCount, 0);
      await _mount(tester, configure(layout, false), width: 350);
      expect(_opacity(tester), 1);
      expect(tester.state(find.byWidget(child)), same(state));
      await _resize(tester, 500);
      expect(_opacity(tester), 0);
      await tester.pumpAndSettle();
    });
  }

  verifyDisabled(
      'zero duration',
      (layout, disabled) =>
          disabled ? AdaptiveLayout(child: layout.child) : layout);
  verifyDisabled('reduced motion', _withReducedMotion);
  verifyDisabled('muted TickerMode',
      (layout, disabled) => TickerMode(enabled: !disabled, child: layout));
}

Widget _withReducedMotion(AdaptiveLayout layout, bool disabled) => Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: disabled),
        child: layout,
      ),
    );

class _InsetQualifier extends ScreenSizeQualifier {
  const _InsetQualifier();

  @override
  ScreenSize qualify(BuildContext context) =>
      MediaQuery.of(context).viewInsets.bottom > 0
          ? ScreenSize.small
          : ScreenSize.medium;
}

double _opacity(WidgetTester tester) {
  final fade = find.byType(FadeTransition);
  return fade.evaluate().isEmpty
      ? 1
      : tester.widget<FadeTransition>(fade).opacity.value;
}

Future<void> _mount(WidgetTester tester, Widget layout,
    {double width = 500}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery.fromView(
      view: tester.view,
      child: Directionality(textDirection: TextDirection.ltr, child: layout),
    ),
  );
}

Future<void> _resize(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 900);
  await tester.pump();
}
