import 'dart:ui' show SemanticsAction;

import 'package:flutter/services.dart';
import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';
import 'package:flutter_adaptive_layout_example/demo/main.dart';
import 'package:flutter_adaptive_layout_example/demo/preview.dart';
import 'package:flutter_adaptive_layout_example/src/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _initial = Size(880, 560);

Future<void> _open(WidgetTester tester,
    {Size window = const Size(1366, 850)}) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = window;
  await tester.pumpWidget(const Playground());
}

Future<void> _tap(WidgetTester tester, String label,
    {bool settle = true}) async {
  final control = find.text(label);
  await tester.ensureVisible(control);
  await tester.tap(control);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Future<void> _slide(WidgetTester tester, String name, double dx) async {
  final slider = find.byKey(Key(name));
  await tester.ensureVisible(slider);
  await tester.drag(slider, Offset(dx, 0));
  await tester.pumpAndSettle();
}

void _expectPreview(WidgetTester tester, Size size, ScreenSize category) {
  final preview = find.byType(TrailPreview);
  expect(tester.getSize(preview), size);
  expect(tester.widget<TrailPreview>(preview).category, category);
  final badge = tester.widget<Text>(find.byKey(const Key('category')));
  expect(badge.data?.toLowerCase(), category.name);
  expect(find.text('${size.width.toInt()} × ${size.height.toInt()}'),
      findsOneWidget);
}

Finder get _previewFade => find.descendant(
      of: find.byKey(const Key('viewport')),
      matching: find.byType(FadeTransition),
    );

double _opacity(WidgetTester tester) =>
    tester.widget<FadeTransition>(_previewFade).opacity.value;

void main() {
  for (final mode in ['Screen', 'Container']) {
    testWidgets('$mode starts a fade only when the category changes',
        (tester) async {
      await _open(tester);
      if (mode == 'Container') await _tap(tester, mode);
      await _tap(tester, '400');
      expect(_previewFade, findsNothing);
      await _slide(tester, 'duration', 350);
      expect(find.text('1000 ms'), findsOneWidget);

      await _tap(tester, '401', settle: false);
      expect(_opacity(tester), 0);
      await tester.pump(const Duration(milliseconds: 500));
      final halfway = _opacity(tester);
      expect(halfway, inExclusiveRange(0, 1));

      await _tap(tester, '600', settle: false);
      final size =
          mode == 'Container' ? const Size(600, 560) : const Size(880, 600);
      _expectPreview(tester, size, ScreenSize.medium);
      expect(_opacity(tester), halfway);
      await tester.pump(const Duration(milliseconds: 500));
      expect(_opacity(tester), 1);
    });

    testWidgets('Reset from $mode restores the accessible fade duration',
        (tester) async {
      await _open(tester);
      if (mode == 'Container') await _tap(tester, mode);
      await _tap(tester, '400');
      await _slide(tester, 'duration', 350);
      final duration = find.semantics.byLabel('Fade duration');

      void expectDuration(String label, String value) {
        expect(find.text(label), findsOneWidget);
        expect(duration.evaluate().single,
            isSemantics(isSlider: true, value: value));
      }

      expectDuration('1000 ms', '1000 milliseconds');

      await _tap(tester, 'Reset', settle: false);
      expectDuration('Instant', 'Instant');
      expect(_previewFade, findsNothing);

      tester.semantics.increase(duration);
      await tester.pump();
      expectDuration('50 ms', '50 milliseconds');

      tester.semantics.performAction(duration, SemanticsAction.focus);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expectDuration('Instant', 'Instant');
    });
  }

  testWidgets(
      'reduced motion stops the preview fade and Reset restores defaults',
      (tester) async {
    await _open(tester);
    final duration = find.byKey(const Key('duration'));
    await tester.ensureVisible(duration);
    await tester.tap(duration);
    await tester.pumpAndSettle();
    expect(find.text('500 ms'), findsOneWidget);
    expect(
        tester
            .widget<AdaptiveLayout>(find.byType(AdaptiveLayout))
            .transitionDuration,
        const Duration(milliseconds: 500));
    await _tap(tester, '400', settle: false);
    await tester.pump(const Duration(milliseconds: 250));
    expect(_opacity(tester), inExclusiveRange(0, 1));

    await _tap(tester, 'Reduce motion', settle: false);
    expect(_opacity(tester), 1);
    final preview = find.byType(TrailPreview);
    final toggle = find.byKey(const Key('reduce-motion'));
    expect(MediaQuery.of(tester.element(preview)).disableAnimations, isTrue);
    expect(MediaQuery.of(tester.element(toggle)).disableAnimations, isFalse);
    await _tap(tester, '401', settle: false);
    expect(_opacity(tester), 1);

    await _tap(tester, 'Reset');
    expect(MediaQuery.of(tester.element(preview)).disableAnimations, isFalse);
    expect(find.text('Instant'), findsOneWidget);
    expect(_previewFade, findsNothing);
  });

  testWidgets('reset respects the system reduced motion preference',
      (tester) async {
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await _open(tester);
    await _tap(tester, 'Reset');
    final toggle =
        tester.widget<SwitchListTile>(find.byKey(const Key('reduce-motion')));
    expect(toggle.value, isTrue);
    expect(toggle.onChanged, isNull);
    await _slide(tester, 'duration', 350);
    await _tap(tester, '400', settle: false);
    expect(_opacity(tester), 1);
  });

  testWidgets('shortcuts show both inclusive boundaries and one pixel above',
      (tester) async {
    await _open(tester);
    for (final entry in const {
      400: ScreenSize.small,
      401: ScreenSize.medium,
      600: ScreenSize.medium,
      601: ScreenSize.large,
    }.entries) {
      await _tap(tester, '${entry.key}');
      _expectPreview(tester, Size(880, entry.key.toDouble()), entry.value);

      // Check the gallery itself reflows as the badge changes.
      final columns = {
        for (final title in ['Lake Louise', 'Monument Valley', 'Mount Fuji'])
          tester.getTopLeft(find.text(title)).dx.round(),
      };
      expect(columns, hasLength(entry.value.index + 1));
    }
  });

  testWidgets('rotation preserves screen size but can change container layout',
      (tester) async {
    await _open(tester);
    _expectPreview(tester, _initial, ScreenSize.medium);
    await _tap(tester, 'Rotate');
    _expectPreview(tester, _initial.flipped, ScreenSize.medium);
    await _tap(tester, 'Container');
    _expectPreview(tester, _initial.flipped, ScreenSize.medium);
    await _tap(tester, 'Rotate');
    _expectPreview(tester, _initial, ScreenSize.large);
    await _tap(tester, '600');
    _expectPreview(tester, const Size(600, 560), ScreenSize.medium);
    await _tap(tester, '601');
    _expectPreview(tester, const Size(601, 560), ScreenSize.large);
    await _tap(tester, 'Screen');
    _expectPreview(tester, const Size(601, 560), ScreenSize.medium);
  });

  testWidgets('breakpoint sliders update the preview and shortcuts together',
      (tester) async {
    await _open(tester);

    // The small limit stops at the medium limit, skipping medium.
    await _slide(tester, 'small', 350);
    _expectPreview(tester, _initial, ScreenSize.small);
    await _tap(tester, '600');
    _expectPreview(tester, const Size(880, 600), ScreenSize.small);
    await _tap(tester, '601');
    _expectPreview(tester, const Size(880, 601), ScreenSize.large);
    await _slide(tester, 'medium', 350);
    _expectPreview(tester, const Size(880, 601), ScreenSize.medium);
    await _tap(tester, '1001');
    _expectPreview(tester, const Size.square(1001), ScreenSize.large);
    await _tap(tester, 'Reset');
    _expectPreview(tester, _initial, ScreenSize.medium);
    await _tap(tester, '401');
    _expectPreview(tester, const Size(880, 401), ScreenSize.medium);
  });

  testWidgets('dragging the corner resizes the preview across categories',
      (tester) async {
    await _open(tester);
    await tester.drag(
        find.byKey(const Key('resize')), const Offset(-240, -240));
    await tester.pumpAndSettle();
    final size = tester.getSize(find.byType(TrailPreview));
    expect(size.width, lessThan(_initial.width));
    expect(size.height, lessThanOrEqualTo(400));
    _expectPreview(tester, size, ScreenSize.small);
    final width = tester.widget<Slider>(find.byKey(const Key('width')));
    final height = tester.widget<Slider>(find.byKey(const Key('height')));
    expect(Size(width.value, height.value), size);
  });

  testWidgets('a narrow browser keeps the preview visible with enlarged text',
      (tester) async {
    const window = Size(320, 640);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await _open(tester, window: window);
    _expectPreview(tester, _initial, ScreenSize.medium);
    await _slide(tester, 'duration', 350);
    expect(find.text('1000 ms'), findsOneWidget);
    await _tap(tester, 'Reduce motion');
    await _tap(tester, '400', settle: false);
    expect(_opacity(tester), 1);
    _expectPreview(tester, const Size(880, 400), ScreenSize.small);
    final badge = tester.getRect(find.byKey(const Key('category')));
    expect(badge.intersect(Offset.zero & window), badge);
    await _tap(tester, 'Rotate');
    _expectPreview(tester, const Size(400, 880), ScreenSize.small);
    await _slide(tester, 'width', -300);
    _expectPreview(tester, const Size(280, 880), ScreenSize.small);
    await _slide(tester, 'height', -300);
    _expectPreview(tester, const Size.square(280), ScreenSize.small);
  });
}
