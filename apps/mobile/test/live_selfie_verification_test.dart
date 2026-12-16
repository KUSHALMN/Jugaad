import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jugaad_mvp/core/widgets/live_selfie_camera_modal.dart';
import 'package:jugaad_mvp/features/worker/screens/registration/step2_screen.dart';
import 'package:jugaad_mvp/features/worker/screens/registration/worker_registration_state.dart';
import 'package:jugaad_mvp/features/worker/widgets/doorstep_bypass_modal.dart';

void main() {
  group('Live Selfie Verification Tests', () {
    test('LiveSelfieResult captures bytes, name, faceHash, and UTC timestamp', () {
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final result = LiveSelfieResult(bytes: bytes, name: 'selfie.jpg');

      expect(result.bytes, bytes);
      expect(result.name, 'selfie.jpg');
      expect(result.capturedAt.isUtc, isTrue);
      expect(result.faceHash.length, 64);
    });

    test('WorkerRegistrationNotifier tracks live selfie verification state', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(workerRegistrationProvider.notifier);
      expect(container.read(workerRegistrationProvider).isLiveSelfieVerified, isFalse);

      final now = DateTime.now().toUtc();
      notifier.setProfilePhoto(
        Uint8List.fromList([10, 20, 30]),
        'live_selfie.jpg',
        isLiveVerified: true,
        capturedAt: now,
      );

      final updated = container.read(workerRegistrationProvider);
      expect(updated.isLiveSelfieVerified, isTrue);
      expect(updated.liveSelfieCapturedAt, now);
      expect(updated.profilePhotoName, 'live_selfie.jpg');

      notifier.reset();
      final resetState = container.read(workerRegistrationProvider);
      expect(resetState.isLiveSelfieVerified, isFalse);
      expect(resetState.liveSelfieCapturedAt, isNull);
      expect(resetState.profilePhotoBytes, isNull);
    });

    testWidgets('WorkerRegistrationStep2 enforces live selfie without Gallery option', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: WorkerRegistrationStep2(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1. Live Verification Selfie'), findsOneWidget);
      expect(find.text('Take Live Selfie'), findsOneWidget);
      // Gallery bypass must not be present for registration selfie
      expect(find.text('Gallery'), findsNothing);

      final nextButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Next: Review Verification Details →'),
      );
      expect(nextButton.onPressed, isNull);
    });

    testWidgets('DoorstepBypassModal requires live selfie before Confirm Bypass', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DoorstepBypassModal(
              jobId: 'job-123',
              distanceMeters: 25,
              onConfirmBypass: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Take Live Doorstep Selfie (Required)'), findsOneWidget);
      final confirmButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Confirm Bypass'),
      );
      expect(confirmButton.onPressed, isNull);
    });
  });
}
