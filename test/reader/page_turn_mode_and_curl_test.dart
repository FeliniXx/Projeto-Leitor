import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projeto_leitor/features/reader/domain/page_turn_mode.dart';
import 'package:projeto_leitor/features/reader/presentation/widgets/page_curl_viewport.dart';
import 'package:projeto_leitor/features/settings/domain/app_settings.dart';

void main() {
  group('PageTurnMode & AppSettings persistence', () {
    test('round-trips storage values, labels, and defaults cleanly', () {
      for (final mode in PageTurnMode.values) {
        expect(PageTurnMode.fromStorage(mode.storageValue), mode);
        expect(mode.label, isNotEmpty);
        expect(mode.shortLabel, isNotEmpty);
        expect(mode.description, isNotEmpty);
      }
      expect(PageTurnMode.fromStorage('unknown_mode'), PageTurnMode.curl);
      expect(PageTurnMode.fromStorage(null), PageTurnMode.curl);

      const settings = AppSettings(pageTurnMode: PageTurnMode.slideVertical);
      final json = settings.toJson();
      expect(json['pageTurnMode'], 'slide_vertical');
      expect(AppSettings.fromJson(json), settings);
      expect(
        settings.copyWith(pageTurnMode: PageTurnMode.none).pageTurnMode,
        PageTurnMode.none,
      );
    });

    test('bookend choices per shelf survive the JSON round trip', () {
      const settings = AppSettings(shelfBookends: {'s1': 'nook', 's2': 'arch'});
      final decoded = AppSettings.fromJson(
        jsonDecode(jsonEncode(settings.toJson())) as Map<String, dynamic>,
      );
      expect(decoded, settings);
      expect(decoded.shelfBookends['s1'], 'nook');
      expect(AppSettings.fromJson(const {}).shelfBookends, isEmpty);
    });
  });

  group('PageCurlViewport', () {
    Widget buildHarness({
      required int spreadCount,
      required int currentSpread,
      bool isDoublePage = false,
      bool blockSwipe = false,
      PageCurlController? controller,
      required ValueChanged<int> onSpreadChanged,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 600,
            child: PageCurlViewport(
              spreadCount: spreadCount,
              currentSpread: currentSpread,
              isDoublePage: isDoublePage,
              blockSwipe: blockSwipe,
              curlBackColor: const Color(0xFFEDE4D3),
              controller: controller,
              onSpreadChanged: onSpreadChanged,
              itemBuilder: (_, index) => Center(
                key: ValueKey('spread-content-$index'),
                child: Text('Spread $index'),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
        'commits forward drag, cancels small drag, and handles backward drag',
        (tester) async {
      var reportedSpread = 0;

      await tester.pumpWidget(
        buildHarness(
          spreadCount: 4,
          currentSpread: reportedSpread,
          onSpreadChanged: (next) => reportedSpread = next,
        ),
      );
      expect(find.text('Spread 0'), findsOneWidget);

      // Small drag (<28%) should snap back without changing spread.
      await tester.dragFrom(
        const Offset(360, 300),
        const Offset(-40, 0),
      );
      await tester.pumpAndSettle();
      expect(reportedSpread, equals(0));
      expect(find.text('Spread 0'), findsOneWidget);

      // Full leftward drag (>28%) commits forward turn to spread 1.
      await tester.dragFrom(
        const Offset(360, 300),
        const Offset(-220, 0),
      );
      await tester.pumpAndSettle();
      expect(reportedSpread, equals(1));
      expect(find.text('Spread 1'), findsOneWidget);

      // Rebuild with updated external currentSpread & swipe backward to spread 0.
      await tester.pumpWidget(
        buildHarness(
          spreadCount: 4,
          currentSpread: reportedSpread,
          onSpreadChanged: (next) => reportedSpread = next,
        ),
      );
      await tester.dragFrom(
        const Offset(40, 300),
        const Offset(220, 0),
      );
      await tester.pumpAndSettle();
      expect(reportedSpread, equals(0));
      expect(find.text('Spread 0'), findsOneWidget);
    });

    testWidgets('ignores drags when blockSwipe is true (zoom / finger lock)',
        (tester) async {
      var reportedSpread = 0;
      await tester.pumpWidget(
        buildHarness(
          spreadCount: 4,
          currentSpread: 0,
          blockSwipe: true,
          onSpreadChanged: (next) => reportedSpread = next,
        ),
      );

      await tester.dragFrom(
        const Offset(360, 300),
        const Offset(-250, 0),
      );
      await tester.pumpAndSettle();
      expect(reportedSpread, equals(0));
    });

    testWidgets(
      'supports programmatic animateTurnBy, landscape spreads, and spreadCount clamping',
      (tester) async {
        var reportedSpread = 0;
        final curlController = PageCurlController();

        await tester.pumpWidget(
          buildHarness(
            spreadCount: 3,
            currentSpread: 0,
            isDoublePage: true,
            controller: curlController,
            onSpreadChanged: (next) => reportedSpread = next,
          ),
        );
        expect(curlController.isAttached, isTrue);

        curlController.animateTurnBy(1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 160));
        expect(find.byKey(const ValueKey('page-fold-flap')), findsOneWidget);
        await tester.pumpAndSettle();
        expect(reportedSpread, equals(1));

        curlController.animateTurnBy(-1);
        await tester.pumpAndSettle();
        expect(reportedSpread, equals(0));

        // Jump to spread 2, then shrink spreadCount to 2 -> clamps cleanly.
        curlController.jumpToSpread(2);
        await tester.pump();
        expect(find.text('Spread 2'), findsOneWidget);

        await tester.pumpWidget(
          buildHarness(
            spreadCount: 2,
            currentSpread: 1,
            isDoublePage: true,
            controller: curlController,
            onSpreadChanged: (next) => reportedSpread = next,
          ),
        );
        await tester.pump();
        expect(find.text('Spread 1'), findsOneWidget);
      },
    );
  });
}
