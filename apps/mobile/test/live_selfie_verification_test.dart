import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:jugaad_mvp/core/utils/face_frame_validator.dart';
import 'package:jugaad_mvp/core/widgets/live_selfie_camera_modal.dart';
import 'package:jugaad_mvp/features/user/widgets/doorstep_selfie_verified_badge.dart';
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

    test('FaceFrameValidator rejects pitch-dark frames and accepts textured frames', () {
      // 1. Pitch-black 160x160 frame
      final darkImg = img.Image(width: 160, height: 160);
      img.fill(darkImg, color: img.ColorRgb8(4, 4, 4));
      final darkBytes = Uint8List.fromList(img.encodeJpg(darkImg, quality: 90));
      final darkRes = FaceFrameValidator.validate(darkBytes);
      expect(darkRes.isValid, isFalse);

      // 2. Textured mid-tone 160x160 frame (simulating well-lit face features)
      final litImg = img.Image(width: 160, height: 160);
      for (int y = 0; y < 160; y++) {
        for (int x = 0; x < 160; x++) {
          final v = ((x + y) % 2 == 0) ? 90 : 185;
          litImg.setPixelRgb(x, y, v, v - 15, v - 30);
        }
      }
      final litBytes = Uint8List.fromList(img.encodeJpg(litImg, quality: 95));
      final litRes = FaceFrameValidator.validate(litBytes);
      expect(litRes.isValid, isTrue);
      expect(litRes.centerContrast, greaterThanOrEqualTo(10.0));
    });

    test('FaceFrameValidator.validateAsync executes safely via background isolate', () async {
      final litImg = img.Image(width: 160, height: 160);
      for (int y = 0; y < 160; y++) {
        for (int x = 0; x < 160; x++) {
          final v = ((x + y) % 2 == 0) ? 85 : 190;
          litImg.setPixelRgb(x, y, v, v - 10, v - 20);
        }
      }
      final bytes = Uint8List.fromList(img.encodeJpg(litImg, quality: 90));
      final result = await FaceFrameValidator.validateAsync(bytes);
      expect(result.isValid, isTrue);
    });

    testWidgets('DoorstepSelfieVerifiedBadge displays customer trust banner', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DoorstepSelfieVerifiedBadge(
              verifiedAtIso: '2026-12-17T10:30:00Z',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Technician Identity Verified at Doorstep'), findsOneWidget);
      expect(find.textContaining('Safe to share PIN'), findsOneWidget);
    });
  });
}
