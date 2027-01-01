import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jugaad_mvp/core/utils/app_logger.dart';
import 'package:jugaad_mvp/core/widgets/jugaad_design_tokens.dart';

void main() {
  testWidgets('JugaadPulseLoader renders semantic loading indicator', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: JugaadPulseLoader()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(JugaadPulseLoader), findsOneWidget);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
  });

  testWidgets('JugaadEmptyState shows title, subtitle, and triggers CTA callback', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JugaadEmptyState(
            icon: Icons.history_rounded,
            title: 'No bookings found',
            subtitle: 'Book a verified pro anytime.',
            actionLabel: 'Book a Service',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('No bookings found'), findsOneWidget);
    expect(find.text('Book a verified pro anytime.'), findsOneWidget);
    await tester.tap(find.text('Book a Service'));
    expect(tapped, isTrue);
  });

  test('AppLogger methods execute safely without throwing', () {
    expect(() => AppLogger.log('test message', tag: 'UNIT'), returnsNormally);
    expect(() => AppLogger.warn('warn message', tag: 'UNIT'), returnsNormally);
    expect(() => AppLogger.error('err message', error: Exception('boom'), tag: 'UNIT'), returnsNormally);
  });
}
