import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class FaceFrameValidationResult {
  final bool isValid;
  final String? errorMessage;
  final double meanLuma;
  final double centerContrast;

  const FaceFrameValidationResult({
    required this.isValid,
    this.errorMessage,
    this.meanLuma = 0,
    this.centerContrast = 0,
  });
}

/// Top-level isolate entrypoint so JPEG decoding never blocks UI frames.
FaceFrameValidationResult _validateFrameIsolate(Uint8List bytes) {
  return FaceFrameValidator.validate(bytes);
}

/// Validates a captured live selfie frame on-device to reject covered lenses,
/// pitch-dark frames, or flat/untextured surfaces before upload.
class FaceFrameValidator {
  /// Runs frame validation on a background isolate to prevent UI jank.
  static Future<FaceFrameValidationResult> validateAsync(Uint8List bytes) {
    return compute(_validateFrameIsolate, bytes);
  }

  static FaceFrameValidationResult validate(Uint8List bytes) {
    if (bytes.length < 1500) {
      return const FaceFrameValidationResult(
        isValid: false,
        errorMessage: 'Captured frame is too small. Please hold steady and retake.',
      );
    }

    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return const FaceFrameValidationResult(
        isValid: false,
        errorMessage: 'Unable to read camera frame. Please retake your selfie.',
      );
    }

    if (decoded.width < 120 || decoded.height < 120) {
      return const FaceFrameValidationResult(
        isValid: false,
        errorMessage: 'Resolution too low. Please use your front camera in good light.',
      );
    }

    // Sample center 50% region where the oval face guide sits
    final startX = (decoded.width * 0.25).floor();
    final endX = (decoded.width * 0.75).floor();
    final startY = (decoded.height * 0.20).floor();
    final endY = (decoded.height * 0.80).floor();
    final stepX = math.max(1, ((endX - startX) / 24).floor());
    final stepY = math.max(1, ((endY - startY) / 24).floor());

    double sum = 0;
    double sumSq = 0;
    int count = 0;

    for (int y = startY; y < endY; y += stepY) {
      for (int x = startX; x < endX; x += stepX) {
        final pixel = decoded.getPixel(x, y);
        final luma = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
        sum += luma;
        sumSq += luma * luma;
        count++;
      }
    }

    if (count == 0) {
      return const FaceFrameValidationResult(
        isValid: false,
        errorMessage: 'Unable to analyze face frame. Please retake.',
      );
    }

    final mean = sum / count;
    final variance = math.max(0.0, (sumSq / count) - (mean * mean));
    final stdDev = math.sqrt(variance);

    if (mean < 22.0) {
      return FaceFrameValidationResult(
        isValid: false,
        errorMessage: 'Too dark or lens covered. Move to a brighter area and retake.',
        meanLuma: mean,
        centerContrast: stdDev,
      );
    }

    if (mean > 245.0) {
      return FaceFrameValidationResult(
        isValid: false,
        errorMessage: 'Image overexposed. Avoid direct glare and retake.',
        meanLuma: mean,
        centerContrast: stdDev,
      );
    }

    if (stdDev < 10.0) {
      return FaceFrameValidationResult(
        isValid: false,
        errorMessage: 'No face detail detected in center oval. Center your face and retake.',
        meanLuma: mean,
        centerContrast: stdDev,
      );
    }

    return FaceFrameValidationResult(
      isValid: true,
      meanLuma: mean,
      centerContrast: stdDev,
    );
  }
}
