import 'package:flutter/widgets.dart';
import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';
import 'package:flutter_test/flutter_test.dart';

import '../benchmark/scenarios.dart';

void main() {
  void verify(
    Scenario scenario, {
    double? resizedWidth,
    ScreenSize alternate = ScreenSize.medium,
    bool ignoresInsets = false,
    bool container = false,
  }) {
    testWidgets('${scenario.name} drives the same layout through two cycles',
        (tester) async {
      // The synthetic widths must work even in a smaller host window.
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 480);

      final workload = Workload(scenario);
      final layout = find.byType(AdaptiveLayout);
      Widget? initial;
      Element? mounted;
      for (var step = 0; step <= 4; step++) {
        await tester.pumpWidget(workload.build(step));
        final element = tester.element(layout);
        initial ??= element.widget;
        mounted ??= element;
        expect(element, same(mounted));
        expect(element.widget, same(initial));

        final media = element.getInheritedWidgetOfExactType<MediaQuery>()!.data;
        final width = step.isOdd ? resizedWidth ?? 500.0 : 500.0;
        expect(media.size, Size(container ? 800 : width, 900));
        expect(tester.getSize(layout), Size(width, 900));
        expect(media.viewInsets.bottom,
            step.isOdd && resizedWidth == null ? 240 : 0);

        expect(workload.selected, step.isOdd ? alternate : ScreenSize.medium);
        expect(workload.builderCalls, ignoresInsets ? 1 : step + 1);
        expect(workload.qualifierCalls,
            scenario == Scenario.customQualifier ? step + 1 : 0);
      }
    });
  }

  verify(Scenario.screenResize, resizedWidth: 550);
  verify(Scenario.screenSwitch, resizedWidth: 650, alternate: ScreenSize.large);
  verify(Scenario.screenInsets, ignoresInsets: true);
  verify(Scenario.insetBuilder);
  verify(Scenario.customQualifier, alternate: ScreenSize.small);
  verify(Scenario.containerResize, container: true, resizedWidth: 550);
  verify(Scenario.containerSwitch,
      container: true, resizedWidth: 650, alternate: ScreenSize.large);
  verify(Scenario.containerInsets, container: true, ignoresInsets: true);
}
