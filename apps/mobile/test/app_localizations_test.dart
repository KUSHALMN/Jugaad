import 'package:flutter_test/flutter_test.dart';
import 'package:jugaad_mvp/core/localization/app_localizations.dart';
import 'package:jugaad_mvp/core/providers/locale_provider.dart';

void main() {
  group('AppTranslations multilanguage coverage (EN / KN / HI)', () {
    final languages = [
      AppLanguage.english,
      AppLanguage.kannada,
      AppLanguage.hindi,
    ];

    test('core navigation, auth, matching, payment, and worker strings are non-empty and localized', () {
      final en = AppTranslations.of(AppLanguage.english);
      final kn = AppTranslations.of(AppLanguage.kannada);
      final hi = AppTranslations.of(AppLanguage.hindi);

      for (final lang in languages) {
        final t = AppTranslations.of(lang);
        expect(t.home.isNotEmpty, isTrue);
        expect(t.chooseLanguage.isNotEmpty, isTrue);
        expect(t.findAWorker.isNotEmpty, isTrue);
        expect(t.urgentLabel.isNotEmpty, isTrue);
        expect(t.bookNow.isNotEmpty, isTrue);
        expect(t.continueWithGoogle.isNotEmpty, isTrue);
        expect(t.continueWithEmail.isNotEmpty, isTrue);
        expect(t.payNow.isNotEmpty, isTrue);
        expect(t.liveTracking.isNotEmpty, isTrue);
        expect(t.incomingJobRequest.isNotEmpty, isTrue);
        expect(t.acceptLabel.isNotEmpty, isTrue);
        expect(t.declineLabel.isNotEmpty, isTrue);
        expect(t.bookPersonNow('Ravi').contains('Ravi'), isTrue);
      }

      expect(kn.findAWorker, isNot(equals(en.findAWorker)));
      expect(hi.findAWorker, isNot(equals(en.findAWorker)));
      expect(kn.urgentLabel, isNot(equals(en.urgentLabel)));
      expect(hi.urgentLabel, isNot(equals(en.urgentLabel)));
      expect(kn.chooseLanguage, isNot(equals(en.chooseLanguage)));
      expect(hi.chooseLanguage, isNot(equals(en.chooseLanguage)));
      expect(kn.payNow, isNot(equals(en.payNow)));
      expect(hi.payNow, isNot(equals(en.payNow)));
    });

    test('recommendation reason tags translate cleanly across all 3 languages', () {
      const reasons = [
        'Previously Hired',
        'Fastest Dispatch',
        'Closest (<2 km)',
        'Nearby',
        'Top Rated',
        'Face ID Verified',
        'KYC Verified',
        'High Reliability',
        'Best Value',
        'Online Now',
      ];
      final en = AppTranslations.of(AppLanguage.english);
      final kn = AppTranslations.of(AppLanguage.kannada);
      final hi = AppTranslations.of(AppLanguage.hindi);

      for (final r in reasons) {
        expect(en.translateRecommendationReason(r), r);
        expect(kn.translateRecommendationReason(r), isNot(equals(r)));
        expect(hi.translateRecommendationReason(r), isNot(equals(r)));
      }
    });

    test('service titles and categories translate across EN / KN / HI', () {
      final kn = AppTranslations.of(AppLanguage.kannada);
      final hi = AppTranslations.of(AppLanguage.hindi);

      expect(kn.translateServiceTitle('AC Service'), isNot(equals('AC Service')));
      expect(hi.translateServiceTitle('AC Service'), isNot(equals('AC Service')));
      expect(kn.translateServiceTitle('Plumber'), isNot(equals('Plumber')));
      expect(hi.translateServiceTitle('Electrician'), isNot(equals('Electrician')));
      expect(kn.translateCategory('All'), kn.allCategory);
      expect(hi.translateCategory('Home'), hi.homeCategory);
    });
  });
}
