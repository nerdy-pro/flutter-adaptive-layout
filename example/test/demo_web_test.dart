// @dart = 3.3
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter_adaptive_layout_example/demo/main.dart';
import 'package:flutter_test/flutter_test.dart';

@JS('document.querySelector')
external _Element? _select(String selector);

extension type _Element(JSObject _) implements JSObject {
  external String? getAttribute(String name);
}

@JS('PointerEvent')
extension type _PointerEvent._(JSObject _) implements JSObject {
  external _PointerEvent(String type);
}

@JS('window.dispatchEvent')
external bool _dispatchEvent(_PointerEvent event);

void main() {
  testWidgets('a pointer reset updates the duration exposed to Chrome',
      (tester) async {
    // Widget tests normally skip the browser's accessibility DOM. Enable it
    // while leaving testWidgets in charge of the framework semantics handle.
    final original = ui_web.TestEnvironment.instance;
    ui_web.TestEnvironment.setUp(const ui_web.TestEnvironment(
      ignorePlatformMessages: true,
      forceTestFonts: true,
      disableFontFallbacks: true,
      keepSemanticsDisabledOnUpdate: false,
      defaultToTestUrlStrategy: true,
    ));
    addTearDown(() => ui_web.TestEnvironment.setUp(original));
    tester.platformDispatcher.semanticsEnabledTestValue = false;
    addTearDown(tester.platformDispatcher.clearSemanticsEnabledTestValue);

    await tester.pumpWidget(const Playground());
    final duration = find.semantics.byLabel('Fade duration');
    const selector = '[aria-label="Fade duration"] input[type="range"]';
    String? value() => _select(selector)?.getAttribute('aria-valuetext');
    expect(value(), 'Instant');
    for (var i = 0; i < 20; i++) {
      tester.semantics.increase(duration);
      await tester.pump();
    }
    expect(value(), '1000 milliseconds');

    // tester.tap alone bypasses the web engine's switch to pointer mode.
    _dispatchEvent(_PointerEvent('pointermove'));
    expect(_select(selector)?.getAttribute('disabled'), isNotNull,
        reason: 'Flutter temporarily disables the range input in pointer mode');
    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(value(), 'Instant');

    tester.semantics.increase(duration);
    await tester.pump();
    expect(value(), '50 milliseconds');

    // Drain browser announcement timers only after checking the first frame.
    await tester.pump(const Duration(seconds: 1));
  });
}
