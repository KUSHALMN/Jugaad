import 'package:flutter_test/flutter_test.dart';
import 'package:jugaad_mvp/features/user/screens/post_job/booking_summary_card.dart';

void main() {
  group('formatReadableLocality', () {
    test('converts raw Mysuru GPS coordinates into readable locality', () {
      expect(
        formatReadableLocality('12.3035, 76.6447'),
        equals('Gokulam 2nd Stage, Mysuru'),
      );
    });

    test('converts raw Bengaluru GPS coordinates into readable locality', () {
      expect(
        formatReadableLocality('12.9716, 77.5946'),
        equals('Indiranagar, Bengaluru'),
      );
    });

    test('preserves already readable street address', () {
      expect(
        formatReadableLocality('12th Main, Indiranagar, Bengaluru'),
        equals('12th Main, Indiranagar, Bengaluru'),
      );
    });
  });
}
