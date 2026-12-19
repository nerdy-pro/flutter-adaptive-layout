import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('default sizing ignores insets but tracks size and breakpoints',
      (tester) async {
    final calls = <ScreenSize>[];
    AdaptiveBuilder record(ScreenSize size) => (_, __) {
          calls.add(size);
          return const SizedBox.shrink();
        };

    final layout = AdaptiveLayout(
      smallBuilder: record(ScreenSize.small),
      mediumBuilder: record(ScreenSize.medium),
      largeBuilder: record(ScreenSize.large),
    );
    Widget settings(int medium) => BreakpointsSetting(
          smallScreenBreakpoint: 400,
          mediumScreenBreakpoint: medium,
          child: layout,
        );

    await _pump(tester, settings(600));
    expect(calls, [ScreenSize.medium]);

    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(calls, [ScreenSize.medium]);

    tester.view.physicalSize = const Size(700, 900);
    await tester.pump();
    expect(calls, [ScreenSize.medium, ScreenSize.large]);

    await _pump(tester, settings(750), width: 700);
    expect(calls, [ScreenSize.medium, ScreenSize.large, ScreenSize.medium]);
  });

  testWidgets('explicit breakpoints ignore masked changes but track resizes',
      (tester) async {
    var calls = 0;
    final layout = AdaptiveLayout(
      qualifier: const BreakpointsQualifier(smallBreakpoint: 300),
      mediumBuilder: (_, __) {
        calls++;
        return const SizedBox.shrink();
      },
    );
    Widget settings(num small) => BreakpointsSetting(
          smallScreenBreakpoint: small,
          mediumScreenBreakpoint: 600,
          child: layout,
        );

    await _pump(tester, settings(400));
    expect(calls, 1);
    await _pump(tester, settings(550));
    expect(calls, 1);
    tester.view.physicalSize = const Size(525, 900);
    await tester.pump();
    expect(calls, 2);
  });

  testWidgets('a builder reading insets still responds to changes',
      (tester) async {
    final insets = <double>[];
    await _pump(
      tester,
      AdaptiveLayout(
        mediumBuilder: (context, _) {
          insets.add(MediaQuery.of(context).viewInsets.bottom);
          return const SizedBox.shrink();
        },
      ),
    );
    expect(insets, [0]);

    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(insets, [0, 120]);
  });

  testWidgets('only the active builder responds to its inset dependencies',
      (tester) async {
    final child = StatefulBuilder(builder: (_, __) => const SizedBox.shrink());
    final insets = <double>[];
    var largeCalls = 0;
    final layout = AdaptiveLayout(
      mediumBuilder: (context, child) {
        insets.add(MediaQuery.of(context).viewInsets.bottom);
        return child!;
      },
      largeBuilder: (_, child) {
        largeCalls++;
        return child!;
      },
      child: child,
    );

    await _pump(tester, layout);
    final state = tester.state(find.byWidget(child));
    expect(insets, [0]);

    tester.view.physicalSize = const Size(700, 900);
    await tester.pump();
    expect(largeCalls, 1);
    expect(tester.state(find.byWidget(child)), same(state));

    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(largeCalls, 1);
    expect(insets, [0]);

    tester.view.physicalSize = const Size(500, 900);
    await tester.pump();
    expect(insets, [0, 120]);
    expect(tester.state(find.byWidget(child)), same(state));

    tester.view.viewInsets = const FakeViewPadding(bottom: 80);
    await tester.pump();
    expect(insets, [0, 120, 80]);
  });

  testWidgets('a shared builder drops inset reads from the previous category',
      (tester) async {
    final insets = <double?>[];
    Widget shared(BuildContext context, Widget? child) {
      final width = MediaQuery.sizeOf(context).width;
      insets.add(width <= 600 ? MediaQuery.viewInsetsOf(context).bottom : null);
      return const SizedBox.shrink();
    }

    final layout = AdaptiveLayout(mediumBuilder: shared, largeBuilder: shared);
    await _pump(tester, layout);
    await _pump(tester, layout, width: 700);
    expect(insets, [0, null]);
    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(insets, [0, null]);
    await _pump(tester, layout);
    expect(insets, [0, null, 120]);
  });

  testWidgets('replacing a builder at the same size drops its inset dependency',
      (tester) async {
    final insets = <double>[];
    var plainCalls = 0;
    final aware = AdaptiveLayout(
      mediumBuilder: (context, child) {
        insets.add(MediaQuery.of(context).viewInsets.bottom);
        return child!;
      },
      child: const _Probe(),
    );
    final plain = AdaptiveLayout(
      mediumBuilder: (_, child) {
        plainCalls++;
        return child!;
      },
      child: const _Probe(),
    );

    await _pump(tester, aware);
    final state = tester.state(find.byType(_Probe));
    expect(insets, [0]);

    await _pump(tester, plain);
    expect(plainCalls, 1);
    expect(tester.state(find.byType(_Probe)), same(state));
    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(plainCalls, 1);

    tester.view.physicalSize = const Size(525, 900);
    await tester.pump();
    expect(plainCalls, 2);

    await _pump(tester, aware, width: 525);
    expect(insets, [0, 120]);
    tester.view.viewInsets = const FakeViewPadding(bottom: 80);
    await tester.pump();
    expect(insets, [0, 120, 80]);
    expect(tester.state(find.byType(_Probe)), same(state));
  });

  for (final custom in [false, true]) {
    final sizing = custom ? 'custom' : 'default';
    testWidgets(
        'inline builders and fallback keep the child in place ($sizing)',
        (tester) async {
      final calls = <int>[];
      Widget layout([int? revision]) => AdaptiveLayout(
            qualifier: custom ? _AlwaysMedium() : null,
            mediumBuilder: revision == null
                ? null
                : (_, child) {
                    calls.add(revision);
                    return child!;
                  },
            child: const _Probe(),
          );

      await _pump(tester, layout(1));
      final state = tester.state<_ProbeState>(find.byType(_Probe));
      await _pump(tester, layout(2));
      await _pump(tester, layout());
      await _pump(tester, layout(3));
      expect(calls, [1, 2, 3]);
      expect(tester.state(find.byType(_Probe)), same(state));
      expect(state.builds, 1);
      expect(state.deactivations, 0);
    });
  }

  for (final container in [false, true]) {
    final mode = container ? 'container' : 'screen';
    for (final animated in [false, true]) {
      final transition = animated ? 'with fades' : 'without fades';
      testWidgets('$mode keeps the same fallback in place $transition',
          (tester) async {
        final duration =
            animated ? const Duration(milliseconds: 200) : Duration.zero;
        Widget large(BuildContext context, Widget? child) =>
            const SizedBox.expand();
        final layout = container
            ? AdaptiveLayout.container(
                largeBuilder: large,
                transitionDuration: duration,
                child: const _Probe(),
              )
            : AdaptiveLayout(
                largeBuilder: large,
                transitionDuration: duration,
                child: const _Probe(),
              );

        await _pump(tester, layout, width: 360);
        final state = tester.state<_ProbeState>(find.byType(_Probe));
        await _pump(tester, layout, width: 395);
        for (final width in [401.0, 400.0, 401.0, 400.0]) {
          tester.view.physicalSize = Size(width, 900);
          await tester.pump();
          if (animated) {
            final fade =
                tester.widget<FadeTransition>(find.byType(FadeTransition));
            expect(fade.opacity.value, 0);
            await tester.pumpAndSettle();
            expect(fade.opacity.value, 1);
          }
        }
        expect(tester.state(find.byType(_Probe)), same(state));
        expect(state.builds, 1);
        expect(state.dependencyChanges, 1);
        expect(state.deactivations, 0);
        expect(state.activations, 0);
      });
    }
  }

  testWidgets('a fallback follows its own dependencies and child replacements',
      (tester) async {
    final insets = <double>[];
    final layout = AdaptiveLayout(
      largeBuilder: (context, child) {
        insets.add(MediaQuery.of(context).viewInsets.bottom);
        return child!;
      },
      child: const _Probe(),
    );
    await _pump(tester, layout, width: 700);
    expect(insets, [0]);
    await _pump(tester, layout);
    final state = tester.state<_ProbeState>(find.byType(_Probe));
    final builds = state.builds;
    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(insets, [0]);
    expect(state.builds, builds);

    await _pump(tester, layout, direction: TextDirection.rtl);
    expect(tester.state(find.byType(_Probe)), same(state));
    expect(state.builds, builds + 1);

    const replacement = SizedBox.expand();
    final updated =
        AdaptiveLayout(largeBuilder: layout.largeBuilder, child: replacement);
    await _pump(tester, updated, direction: TextDirection.rtl);
    expect(find.byWidget(replacement), findsOneWidget);
    expect(find.byType(_Probe), findsNothing);
    await _pump(tester, updated, width: 700, direction: TextDirection.rtl);
    expect(insets, [0, 120]);
  });

  testWidgets('switching qualifiers drops and restores sizing dependencies',
      (tester) async {
    final child = StatefulBuilder(builder: (_, __) => const SizedBox.shrink());
    final calls = <ScreenSize>[];
    AdaptiveBuilder record(ScreenSize size) => (_, child) {
          calls.add(size);
          return child!;
        };
    Widget layout(ScreenSizeQualifier? qualifier) => AdaptiveLayout(
          qualifier: qualifier,
          mediumBuilder: record(ScreenSize.medium),
          largeBuilder: record(ScreenSize.large),
          child: child,
        );
    Widget settings(Widget layout, int medium) => BreakpointsSetting(
          smallScreenBreakpoint: 400,
          mediumScreenBreakpoint: medium,
          child: layout,
        );

    final defaults = layout(null);
    await _pump(tester, settings(defaults, 600));
    final state = tester.state(find.byWidget(child));
    expect(calls, [ScreenSize.medium]);

    await _pump(tester, settings(layout(_AlwaysMedium()), 600));
    expect(calls, [ScreenSize.medium, ScreenSize.medium]);
    expect(tester.state(find.byWidget(child)), same(state));
    calls.clear();

    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(calls, isEmpty);

    await _pump(tester, settings(defaults, 600));
    expect(calls, [ScreenSize.medium]);
    expect(tester.state(find.byWidget(child)), same(state));

    tester.view.physicalSize = const Size(700, 900);
    await tester.pump();
    expect(calls, [ScreenSize.medium, ScreenSize.large]);

    await _pump(tester, settings(defaults, 750), width: 700);
    expect(calls, [ScreenSize.medium, ScreenSize.large, ScreenSize.medium]);
    expect(tester.state(find.byWidget(child)), same(state));
  });

  testWidgets('reconfiguring the same qualifier type drops stale inset reads',
      (tester) async {
    final aware = _ConditionalInsetQualifier(useInsets: true);
    final fixed = _ConditionalInsetQualifier(useInsets: false);
    final calls = <ScreenSize>[];
    AdaptiveBuilder record(ScreenSize size) => (_, child) {
          calls.add(size);
          return child!;
        };
    final small = record(ScreenSize.small);
    final medium = record(ScreenSize.medium);
    Widget layout(ScreenSizeQualifier qualifier) => AdaptiveLayout(
          qualifier: qualifier,
          smallBuilder: small,
          mediumBuilder: medium,
          child: const _Probe(),
        );

    await _pump(tester, layout(aware));
    final state = tester.state(find.byType(_Probe));
    expect(calls, [ScreenSize.medium]);
    calls.clear();

    await _pump(tester, layout(fixed));
    expect(fixed.calls, 1);
    expect(calls, [ScreenSize.medium]);
    expect(tester.state(find.byType(_Probe)), same(state));
    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(fixed.calls, 1);
    expect(calls, [ScreenSize.medium]);

    calls.clear();
    await _pump(tester, layout(aware));
    expect(calls, [ScreenSize.small]);
    tester.view.resetViewInsets();
    await tester.pump();
    expect(calls, [ScreenSize.small, ScreenSize.medium]);
    expect(tester.state(find.byType(_Probe)), same(state));
  });

  testWidgets('inset-aware qualification stops when default sizing resumes',
      (tester) async {
    await _pump(tester, _layout(_InsetQualifier()));
    _expectSize(ScreenSize.large);

    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    _expectSize(ScreenSize.small);

    var calls = 0;
    await _pump(
      tester,
      AdaptiveLayout(mediumBuilder: (_, __) {
        calls++;
        return const SizedBox.shrink();
      }),
    );
    expect(calls, 1);
    tester.view.viewInsets = const FakeViewPadding(bottom: 80);
    await tester.pump();
    expect(calls, 1);
  });

  testWidgets('a parent can replace the builder and child at the same size',
      (tester) async {
    const first = SizedBox(key: Key('first'));
    const second = SizedBox(key: Key('second'));
    await _pump(
      tester,
      AdaptiveLayout(mediumBuilder: (_, child) => child!, child: first),
    );
    expect(find.byWidget(first), findsOneWidget);

    await _pump(
      tester,
      AdaptiveLayout(
          mediumBuilder: (_, child) => Center(child: child), child: second),
    );
    expect(find.byWidget(first), findsNothing);
    expect(tester.widget<Center>(find.byType(Center)).child, same(second));
  });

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
      child: _layout(const BreakpointsQualifier(smallBreakpoint: 450)),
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
      child: _layout(const BreakpointsQualifier(mediumBreakpoint: 550)),
    );

    await _pump(tester, tree, width: 425);
    _expectSize(ScreenSize.small);
    await _pump(tester, tree, width: 575);
    _expectSize(ScreenSize.large);
  });

  group('resolved breakpoints', () {
    for (final mode in ['direct', 'delegated', 'screen', 'container']) {
      testWidgets('$mode skips masked settings and resumes inheritance',
          (tester) async {
        final calls = <ScreenSize>[];
        Widget record(ScreenSize size) {
          calls.add(size);
          return const SizedBox.shrink();
        }

        Widget medium(BuildContext _, Widget? __) => record(ScreenSize.medium);
        Widget large(BuildContext _, Widget? __) => record(ScreenSize.large);
        Widget reader({num? mediumBreakpoint}) {
          final qualifier = BreakpointsQualifier(
            smallBreakpoint: 400,
            mediumBreakpoint: mediumBreakpoint,
          );
          if (mode == 'direct') {
            return Builder(
                builder: (context) => record(qualifier.qualify(context)));
          }
          if (mode == 'container') {
            return AdaptiveLayout.container(
              smallBreakpoint: 400,
              mediumBreakpoint: mediumBreakpoint,
              mediumBuilder: medium,
              largeBuilder: large,
            );
          }
          return AdaptiveLayout(
            qualifier: mode == 'delegated'
                ? _DelegatingQualifier(qualifier)
                : qualifier,
            mediumBuilder: medium,
            largeBuilder: large,
          );
        }

        Future<void> show(Widget child, int inheritedMedium) => _pump(
              tester,
              BreakpointsSetting(
                smallScreenBreakpoint: 300,
                mediumScreenBreakpoint: inheritedMedium,
                child: child,
              ),
              width: 510,
            );

        final explicit = reader(mediumBreakpoint: 600);
        await show(explicit, 450);
        expect(calls, [ScreenSize.medium]);
        calls.clear();

        // A cached layout can rebuild its selector without calling a builder.
        final previous = debugOnRebuildDirtyWidget;
        addTearDown(() => debugOnRebuildDirtyWidget = previous);
        var rebuilds = 0;
        debugOnRebuildDirtyWidget = (element, builtOnce) {
          previous?.call(element, builtOnce);
          if (element.findAncestorWidgetOfExactType<BreakpointsSetting>() !=
              null) {
            rebuilds++;
          }
        };
        for (var i = 0; i < 20; i++) {
          await show(explicit, i.isEven ? 650 : 450);
        }
        expect(calls, isEmpty);
        expect(rebuilds, 0);

        final partial = reader();
        await show(partial, 450);
        expect(calls, [ScreenSize.large]);
        rebuilds = 0;
        await show(partial, 650);
        expect(calls, [ScreenSize.large, ScreenSize.medium]);
        expect(rebuilds, greaterThan(0));
      });
    }

    testWidgets('qualify and layout agree as inherited thresholds change',
        (tester) async {
      const qualifier = BreakpointsQualifier(mediumBreakpoint: 500.25);
      final layout = _layout(qualifier);
      late ScreenSize direct;
      final reader = Builder(builder: (context) {
        direct = qualifier.qualify(context);
        return layout;
      });

      Future<void> check(num small, ScreenSize expected) async {
        await _pump(
          tester,
          BreakpointsSetting(
            smallScreenBreakpoint: small,
            mediumScreenBreakpoint: double.infinity,
            child: reader,
          ),
          width: 500.25,
        );
        expect(direct, expected);
        _expectSize(expected);
      }

      await check(500, ScreenSize.medium);
      await check(500.25, ScreenSize.small);
      await check(400, ScreenSize.medium);
    });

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
      const explicit =
          BreakpointsQualifier(smallBreakpoint: 700, mediumBreakpoint: 600);
      const partial = BreakpointsQualifier(smallBreakpoint: 700);
      await _pump(tester, _layout(explicit));
      expect(tester.takeException(), isA<ArgumentError>());

      await _pump(tester, _layout(partial));
      expect(tester.takeException(), isA<ArgumentError>());

      await _pump(
        tester,
        BreakpointsSetting(
          smallScreenBreakpoint: 300,
          mediumScreenBreakpoint: 450,
          child: _layout(const BreakpointsQualifier(smallBreakpoint: 500)),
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
          child: _layout(const BreakpointsQualifier(smallBreakpoint: 0)),
        ),
        width: 300,
      );
      _expectSize(ScreenSize.medium);
    });

    testWidgets('fractional thresholds include their upper boundaries',
        (tester) async {
      final layout = _layout(const BreakpointsQualifier(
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
      final layout = _layout(const BreakpointsQualifier(smallBreakpoint: 600));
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

  group('AdaptiveLayout.container', () {
    AdaptiveLayout panel({num? smallBreakpoint}) => AdaptiveLayout.container(
          smallBreakpoint: smallBreakpoint,
          smallBuilder: (_, __) =>
              const SizedBox(key: ValueKey(ScreenSize.small)),
          mediumBuilder: (_, __) =>
              const SizedBox(key: ValueKey(ScreenSize.medium)),
          largeBuilder: (_, __) =>
              const SizedBox(key: ValueKey(ScreenSize.large)),
        );

    testWidgets('nested panels use local widths and leave the view intact',
        (tester) async {
      final inner =
          AdaptiveLayout.container(smallBuilder: (_, __) => _layout());
      final outer = AdaptiveLayout.container(
        mediumBuilder: (_, __) =>
            Center(child: SizedBox(width: 320, child: inner)),
      );

      await _pump(
        tester,
        Center(child: SizedBox(width: 500, height: 100, child: outer)),
        width: 800,
      );
      // The ordinary AdaptiveLayout inside both panels still sees the view.
      _expectSize(ScreenSize.large);
    });

    testWidgets('resizing a panel crosses inclusive boundaries at a fixed view',
        (tester) async {
      final layout = panel();
      Future<void> resize(double width) => _pump(
            tester,
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width),
                child: layout,
              ),
            ),
            width: 800,
          );

      await resize(400);
      _expectSize(ScreenSize.small);
      await resize(400.25);
      _expectSize(ScreenSize.medium);
      await resize(600);
      _expectSize(ScreenSize.medium);
      await resize(600.25);
      _expectSize(ScreenSize.large);
    });

    testWidgets('rebuilds for width changes within a category but skips height',
        (tester) async {
      var calls = 0;
      final layout = AdaptiveLayout.container(
        mediumBuilder: (_, __) {
          calls++;
          return const SizedBox.shrink();
        },
      );
      Future<void> resize(double width, double height) => _pump(
            tester,
            Center(
                child: SizedBox(width: width, height: height, child: layout)),
          );

      await resize(450, 300);
      expect(calls, 1);
      await resize(450, 200);
      expect(calls, 1);
      await resize(475, 200);
      expect(calls, 2);
    });

    testWidgets('handles unbounded axes without a MediaQuery', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(500, 300);
      addTearDown(tester.view.reset);
      final layout = panel();
      Future<void> constrain(Axis axis) => tester.pumpWidget(
            RawView(
              view: tester.view,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: UnconstrainedBox(constrainedAxis: axis, child: layout),
              ),
            ),
            wrapWithView: false,
          );

      await constrain(Axis.horizontal);
      _expectSize(ScreenSize.medium);
      await constrain(Axis.vertical);
      _expectSize(ScreenSize.large);
    });

    testWidgets('tracks inherited thresholds and validates the effective pair',
        (tester) async {
      final layout = panel(smallBreakpoint: 350);
      Widget settings(num medium) => BreakpointsSetting(
            smallScreenBreakpoint: 450,
            mediumScreenBreakpoint: medium,
            child: layout,
          );

      await _pump(tester, settings(500), width: 400);
      _expectSize(ScreenSize.medium);
      await _pump(tester, settings(375), width: 400);
      _expectSize(ScreenSize.large);
      await _pump(tester, settings(300), width: 400);
      expect(tester.takeException(), isA<ArgumentError>());
    });

    testWidgets('keeps child state across screen, container and fallback',
        (tester) async {
      var calls = 0;
      const screen = AdaptiveLayout(child: _Probe());
      final layout = AdaptiveLayout.container(
        mediumBreakpoint: 500.25,
        mediumBuilder: (_, child) {
          calls++;
          return child!;
        },
        child: const _Probe(),
      );

      await _pump(tester, screen, width: 501);
      final state = tester.state(find.byType(_Probe));
      await _pump(tester, layout, width: 501);
      expect(calls, 0);
      expect(tester.state(find.byType(_Probe)), same(state));
      await _pump(tester, layout, width: 500.25);
      expect(calls, 1);
      expect(tester.state(find.byType(_Probe)), same(state));
      await _pump(tester, screen, width: 500.25);
      expect(tester.state(find.byType(_Probe)), same(state));
    });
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

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int builds = 0;
  int dependencyChanges = 0;
  int deactivations = 0;
  int activations = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    dependencyChanges++;
  }

  @override
  void deactivate() {
    deactivations++;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    activations++;
  }

  @override
  Widget build(BuildContext context) {
    builds++;
    Directionality.of(context);
    return const SizedBox.shrink();
  }
}

class _DelegatingQualifier implements ScreenSizeQualifier {
  const _DelegatingQualifier(this.delegate);

  final BreakpointsQualifier delegate;

  @override
  ScreenSize qualify(BuildContext context) => delegate.qualify(context);
}

class _ConditionalInsetQualifier implements ScreenSizeQualifier {
  _ConditionalInsetQualifier({required this.useInsets});

  final bool useInsets;
  int calls = 0;

  @override
  ScreenSize qualify(BuildContext context) {
    calls++;
    if (useInsets && MediaQuery.of(context).viewInsets.bottom > 0) {
      return ScreenSize.small;
    }
    return ScreenSize.medium;
  }
}

class _InsetQualifier extends BreakpointsQualifier {
  @override
  ScreenSize qualify(BuildContext context) =>
      MediaQuery.of(context).viewInsets.bottom > 0
          ? ScreenSize.small
          : ScreenSize.large;
}

class _AlwaysMedium implements ScreenSizeQualifier {
  @override
  ScreenSize qualify(BuildContext context) => ScreenSize.medium;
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
    {double width = 500, TextDirection direction = TextDirection.ltr}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery.fromView(
      view: tester.view,
      child: Directionality(textDirection: direction, child: child),
    ),
  );
}
