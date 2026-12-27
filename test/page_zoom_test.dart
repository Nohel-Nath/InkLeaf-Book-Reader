import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_zoom.dart';

void main() {
  group('Zoom button steps', () {
    test('go 100, 120, 140, 160, 180, 200 and then back to 100', () {
      var zoom = 100;
      final seen = <int>[];
      for (var i = 0; i < 7; i++) {
        zoom = PageZoom.nextStep(zoom);
        seen.add(zoom);
      }
      expect(seen, [120, 140, 160, 180, 200, 100, 120]);
    });

    test('a zoom between two steps goes up to the next step', () {
      expect(PageZoom.nextStep(130), 140);
    });

    test('a zoom past the last step goes back to 100', () {
      expect(PageZoom.nextStep(250), 100);
    });
  });

  group('PageZoom', () {
    const size = Size(400, 800);

    test('the whole page is not zoomed', () {
      expect(PageZoom.fit.isZoomed, isFalse);
      expect(const PageZoom(1.25, Offset.zero).isZoomed, isTrue);
    });

    test('zooming about a point keeps that point where it is', () {
      const focal = Offset(300, 600);
      final zoom = PageZoom.fit.zoomedAbout(2, focal, size);

      // A point at q on the page is drawn at offset + scale * q.
      final drawnAt = zoom.offset + focal * zoom.scale;
      expect(drawnAt.dx, closeTo(focal.dx, 0.001));
      expect(drawnAt.dy, closeTo(focal.dy, 0.001));
      expect(zoom.scale, 2);
    });

    test('zooming near a corner never pulls the page off the screen', () {
      final zoom = PageZoom.fit.zoomedAbout(2, const Offset(400, 800), size);

      expect(zoom.offset, const Offset(-400, -800));
    });

    test('zooming back out returns to the whole page', () {
      final zoomedIn =
          PageZoom.fit.zoomedAbout(2, const Offset(300, 600), size);
      final zoomedOut = zoomedIn.zoomedAbout(1, const Offset(300, 600), size);

      expect(zoomedOut, PageZoom.fit);
    });

    test('the zoom stays between 100% and 400%', () {
      expect(PageZoom.fit.zoomedAbout(9, Offset.zero, size).scale, 4);
      expect(PageZoom.fit.zoomedAbout(0.2, Offset.zero, size).scale, 1);
    });

    test('moving the page keeps it covering the screen', () {
      const zoom = PageZoom(2, Offset(-100, -100));

      expect(zoom.movedTo(const Offset(-5000, -5000), size).offset,
          const Offset(-400, -800),);
      expect(zoom.movedTo(const Offset(50, 50), size).offset, Offset.zero);
      expect(zoom.movedTo(const Offset(-30, -60), size).offset,
          const Offset(-30, -60),);
    });

    test('two zooms with the same scale and offset are equal', () {
      expect(const PageZoom(2, Offset(-10, -20)),
          const PageZoom(2, Offset(-10, -20)),);
      expect(const PageZoom(2, Offset(-10, -20)),
          isNot(const PageZoom(2, Offset(-10, -21))),);
    });
  });

  group('Pinch', () {
    const size = Size(400, 800);

    test('spreading the fingers zooms in about their midpoint', () {
      const focal = Offset(200, 400);
      final zoom = PageZoom.pinched(
        start: PageZoom.fit,
        startFocal: focal,
        factor: 2,
        focal: focal,
        size: size,
      );

      expect(zoom.scale, 2);
      // The point that was under the fingers is still under them.
      final drawnAt = zoom.offset + focal * zoom.scale;
      expect(drawnAt.dx, closeTo(focal.dx, 0.001));
      expect(drawnAt.dy, closeTo(focal.dy, 0.001));
    });

    test('moving both fingers together moves the page', () {
      const start = PageZoom(2, Offset(-200, -400));
      final zoom = PageZoom.pinched(
        start: start,
        startFocal: const Offset(200, 400),
        factor: 1,
        focal: const Offset(250, 450),
        size: size,
      );

      expect(zoom.scale, 2);
      expect(zoom.offset, const Offset(-150, -350));
    });

    test('pinching can not go below 100% or above 400%', () {
      final out = PageZoom.pinched(
        start: PageZoom.fit,
        startFocal: const Offset(200, 400),
        factor: 0.3,
        focal: const Offset(200, 400),
        size: size,
      );
      final far = PageZoom.pinched(
        start: PageZoom.fit,
        startFocal: const Offset(200, 400),
        factor: 20,
        focal: const Offset(200, 400),
        size: size,
      );

      expect(out, PageZoom.fit);
      expect(far.scale, 4);
    });

    test('the page always covers the screen while pinching', () {
      final zoom = PageZoom.pinched(
        start: PageZoom.fit,
        startFocal: const Offset(400, 800),
        factor: 3,
        focal: const Offset(0, 0),
        size: size,
      );

      expect(zoom.offset.dx, inInclusiveRange(-800, 0));
      expect(zoom.offset.dy, inInclusiveRange(-1600, 0));
    });

    test('a pinch that ends below 110% goes back to 100%', () {
      expect(PageZoom.snapBelow, 1.1);
      expect(1.05 < PageZoom.snapBelow, isTrue);
      expect(1.1 < PageZoom.snapBelow, isFalse);
      expect(1.5 < PageZoom.snapBelow, isFalse);
    });
  });

  group('Page turns and zoom', () {
    test('pages turn at 100%', () {
      expect(PageZoom.fit.allowsPageTurn, isTrue);
    });

    test('the zoom is judged as it is shown, in whole percent', () {
      // Shown as 100%.
      expect(const PageZoom(1.004, Offset.zero).allowsPageTurn, isTrue);
      // Shown as 101%.
      expect(const PageZoom(1.006, Offset.zero).allowsPageTurn, isFalse);
    });

    test('at any zoom above 100% no page can be turned', () {
      expect(const PageZoom(1.01, Offset.zero).allowsPageTurn, isFalse);
      expect(const PageZoom(1.1, Offset.zero).allowsPageTurn, isFalse);
      expect(const PageZoom(1.2, Offset.zero).allowsPageTurn, isFalse);
      expect(const PageZoom(2, Offset.zero).allowsPageTurn, isFalse);
      expect(const PageZoom(4, Offset.zero).allowsPageTurn, isFalse);
    });

    test('only the first Zoom button step allows turns', () {
      for (final step in PageZoom.steps) {
        final zoom = PageZoom(step / 100, Offset.zero);
        expect(zoom.allowsPageTurn, step == 100, reason: '$step%');
      }
    });
  });
}
