import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jugaad_mvp/features/user/widgets/jugaad_stories_tray.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: child,
        ),
      ),
    );
  }

  group('Watch Tip Videos Redesign Widget Tests', () {
    testWidgets('renders Watch Tip Videos header, subtitle, and 30s record pill', (tester) async {
      await tester.pumpWidget(buildTestableWidget(const JugaadStoriesTray()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      // Check header title (RichText "Watch Tip Videos") and subtitle
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText() == 'Watch Tip Videos',
        ),
        findsOneWidget,
      );
      expect(find.text('30s'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsWidgets);
      expect(find.byIcon(Icons.videocam_rounded), findsOneWidget);
      expect(
        find.text('Quick and practical tips to maintain your home appliances'),
        findsOneWidget,
      );
    });

    testWidgets('renders all 5 tip video cards with titles, subtitles, and play icons', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestableWidget(const JugaadStoriesTray()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      // Verify all 5 tip video cards exist
      expect(find.text('AC'), findsOneWidget);
      expect(find.text('Cooling & Repair'), findsOneWidget);
      expect(find.byIcon(Icons.ac_unit_rounded), findsWidgets);

      expect(find.text('FAN'), findsOneWidget);
      expect(find.text('Service & Fix'), findsOneWidget);
      expect(find.byIcon(Icons.toys_rounded), findsWidgets);

      expect(find.text('WATER LEAKAGE'), findsOneWidget);
      expect(find.text('Water & Pipe'), findsOneWidget);
      expect(find.byIcon(Icons.water_drop_rounded), findsWidgets);

      expect(find.text('MCB'), findsOneWidget);
      expect(find.text('Electrical'), findsOneWidget);
      expect(find.byIcon(Icons.bolt_rounded), findsWidgets);

      expect(find.text('GEYSER'), findsOneWidget);
      expect(find.text('Heating & Repair'), findsOneWidget);
      expect(find.byIcon(Icons.device_thermostat_rounded), findsWidgets);

      expect(find.byIcon(Icons.play_arrow_rounded), findsNWidgets(6));
    });

    testWidgets('tapping an issue card opens full-screen blurred video player without step text', (tester) async {
      await tester.pumpWidget(buildTestableWidget(const JugaadStoriesTray()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      // Tap the AC issue card
      await tester.tap(find.text('AC'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Full-screen blurred player opens without text step instructions
      expect(find.text('30-SECOND QUICK DIAGNOSIS GUIDE'), findsNothing);
      expect(find.textContaining('Turn off the AC indoor unit immediately'), findsNothing);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      expect(find.textContaining('Book Verified Technician (₹299)'), findsOneWidget);
    });

    testWidgets('tapping camera button opens 30s video recording sheet', (tester) async {
      await tester.pumpWidget(buildTestableWidget(const JugaadStoriesTray()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      // Tap the video camera badge
      await tester.tap(find.byIcon(Icons.videocam_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Video recording bottom sheet appears
      expect(find.text('AI AUDIO/VIDEO'), findsOneWidget);
      expect(find.text('MAX 30s'), findsOneWidget);
      expect(find.text('Record 30s Video'), findsOneWidget);
      expect(find.text('Upload Video'), findsOneWidget);
    });

    test('each diagnosis story maps accurately to its local 30s MP4 video asset', () {
      final map = {for (final s in JugaadStoriesTray.stories) s.id: s.videoAssetPath};
      expect(map['ac_leak'], 'assets/videos/ac.mp4');
      expect(map['fan_hum'], 'assets/videos/fan.mp4');
      expect(map['tap_low'], 'assets/videos/plumber.mp4');
      expect(map['mcb_trip'], 'assets/videos/mcb.mp4');
      expect(map['geyser_cold'], 'assets/videos/gyser.mp4');
    });
  });
}
