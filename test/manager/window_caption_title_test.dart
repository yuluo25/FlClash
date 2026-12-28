import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/manager/window_manager.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  for (final width in [380.0, 900.0]) {
    testWidgets('Quality is visible and draggable at width $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 600);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var dragged = false;
      var tapped = false;
      const buttons = Key('buttons');
      await tester.pumpWidget(
        TestApp(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: WindowHeaderBar(
                height: 32,
                onDragStart: () => dragged = true,
                title: const WindowCaptionTitle(title: appName),
                actions: GestureDetector(
                  key: buttons,
                  behavior: HitTestBehavior.opaque,
                  onTap: () => tapped = true,
                  child: const SizedBox(width: 170),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final text = find.text('FlClash Quality');
      final icon = find.descendant(
        of: find.byType(WindowCaptionTitle),
        matching: find.byType(Image),
      );
      expect(tester.getRect(icon).right, lessThan(tester.getRect(text).left));
      expect(
        tester.getRect(text).right,
        lessThan(tester.getRect(find.byKey(buttons)).left),
      );
      await tester.timedDragFrom(
        tester.getCenter(text),
        const Offset(0, 40),
        const Duration(milliseconds: 100),
      );
      expect(dragged, isTrue);
      await tester.tap(find.byKey(buttons));
      expect(tapped, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
