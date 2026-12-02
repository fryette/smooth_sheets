import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:smooth_sheets/smooth_sheets.dart';

import 'src/flutter_test_x.dart';

void main() {
  group('SheetController.jumpTo', () {
    late SheetController controller;

    setUp(() => controller = SheetController());

    tearDown(() => controller.dispose());

    Widget boilerplate({required double height}) {
      return Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          height: height,
          child: SheetViewport(
            child: Sheet(
              key: Key('sheet'),
              controller: controller,
              initialOffset: SheetOffset(1),
              snapGrid: SheetSnapGrid(
                snaps: [
                  SheetOffset.proportionalToViewport(0.2),
                  SheetOffset(1),
                ],
              ),
              child: SizedBox.fromSize(size: Size.fromHeight(300)),
            ),
          ),
        ),
      );
    }

    testWidgets('moves the sheet immediately without an animation', (
      tester,
    ) async {
      await tester.pumpWidget(boilerplate(height: 600));

      controller.jumpTo(SheetOffset.proportionalToViewport(0.5));

      expect(controller.metrics?.offset, 300);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pump();
      expect(tester.getRect(find.byId('sheet')).top, 300);
    });

    testWidgets('keeps resolving the target when the viewport changes', (
      tester,
    ) async {
      await tester.pumpWidget(boilerplate(height: 600));
      controller.jumpTo(SheetOffset.proportionalToViewport(0.5));
      await tester.pump();

      await tester.pumpWidget(boilerplate(height: 500));

      expect(controller.metrics?.offset, 250);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pump(Duration(seconds: 1));
      expect(controller.metrics?.offset, 250);
    });

    testWidgets('completes the future of an animation it interrupts', (
      tester,
    ) async {
      await tester.pumpWidget(boilerplate(height: 600));
      var isDone = false;
      unawaited(
        controller
            .animateTo(SheetOffset.proportionalToViewport(0.2))
            .then((_) => isDone = true),
      );
      await tester.pump();
      await tester.pump(Duration(milliseconds: 50));

      controller.jumpTo(SheetOffset.proportionalToViewport(0.5));
      await tester.pump();

      expect(isDone, isTrue);
      expect(controller.metrics?.offset, 300);
    });

    testWidgets('lets a later drag take over', (tester) async {
      await tester.pumpWidget(boilerplate(height: 600));
      controller.jumpTo(SheetOffset.proportionalToViewport(0.5));
      await tester.pump();

      await tester.fling(find.byId('sheet'), Offset(0, 50), 1000);
      await tester.pumpAndSettle();

      expect(controller.metrics?.offset, 120);
    });
  });

  group('SheetController.animateTo', () {
    late SheetController controller;

    setUp(() => controller = SheetController());

    tearDown(() => controller.dispose());

    testWidgets('applies the curve exactly once', (tester) async {
      await tester.pumpWidget(
        Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: 600,
            child: SheetViewport(
              child: Sheet(
                controller: controller,
                initialOffset: SheetOffset(1),
                snapGrid: SheetSnapGrid(
                  snaps: [
                    SheetOffset.proportionalToViewport(0.2),
                    SheetOffset(1),
                  ],
                ),
                child: SizedBox.fromSize(size: Size.fromHeight(300)),
              ),
            ),
          ),
        ),
      );

      unawaited(
        controller.animateTo(
          SheetOffset.proportionalToViewport(0.2),
          duration: Duration(milliseconds: 1000),
          curve: Curves.easeIn,
        ),
      );
      await tester.pump();
      await tester.pump(Duration(milliseconds: 500));

      final progress = Curves.easeIn.transform(0.5);
      expect(
        controller.metrics?.offset,
        closeTo(300 + (120 - 300) * progress, 0.01),
      );
      await tester.pumpAndSettle();
    });
  });

  group('SheetController.value and viewportSize', () {
    late SheetController controller;

    setUp(() => controller = SheetController());

    tearDown(() => controller.dispose());

    test('are null when no sheet is attached', () {
      expect(controller.value, isNull);
      expect(controller.viewportSize, isNull);
    });

    testWidgets('are null before the first layout and set after it', (
      tester,
    ) async {
      final valuesBeforeLayout = <double?>[];
      final viewportSizesBeforeLayout = <Size?>[];

      await tester.pumpWidget(
        Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: 600,
            child: SheetViewport(
              child: Sheet(
                controller: controller,
                initialOffset: SheetOffset(1),
                child: Builder(
                  builder: (context) {
                    valuesBeforeLayout.add(controller.value);
                    viewportSizesBeforeLayout.add(controller.viewportSize);
                    return SizedBox.fromSize(size: Size.fromHeight(300));
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(valuesBeforeLayout.first, isNull);
      expect(viewportSizesBeforeLayout.first, isNull);
      expect(controller.value, 300);
      expect(controller.viewportSize?.height, 600);
    });
  });
}
