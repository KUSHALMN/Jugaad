import 'package:flutter_test/flutter_test.dart';
import 'package:jugaad_mvp/core/config/service_issue_prompts.dart';
import 'package:jugaad_mvp/core/config/services_list.dart';

void main() {
  group('getIssuePromptForSkill', () {
    test('Plumber receives plumbing-specific suggestions without phone issues', () {
      final prompt = getIssuePromptForSkill('Plumber');
      expect(prompt.hint.toLowerCase(), contains('tap'));
      expect(prompt.suggestions, contains('Tap leaking'));
      expect(prompt.suggestions, isNot(contains('Battery drains fast')));
      expect(prompt.suggestions, isNot(contains('Screen flickering')));
    });

    test('Every core service has non-empty hint and suggestions', () {
      for (final service in kAllServices) {
        final prompt = getIssuePromptForSkill(service.title);
        expect(prompt.hint, isNotEmpty, reason: 'Empty hint for ${service.title}');
        expect(prompt.suggestions.length, greaterThanOrEqualTo(4),
            reason: 'Too few suggestions for ${service.title}');
      }
    });

    test('Each trade receives tailored suggestions and unknown falls back safely', () {
      expect(getIssuePromptForSkill('Electrician').suggestions, contains('MCB tripping'));
      expect(getIssuePromptForSkill('AC Service').suggestions, contains('AC not cooling'));
      expect(getIssuePromptForSkill('Laptop Repair').suggestions, contains('Slow performance'));
      expect(getIssuePromptForSkill('Phone Repair').suggestions, contains('Battery drains fast'));
      expect(getIssuePromptForSkill('Carpenter').suggestions, contains('Door lock jammed'));
      expect(getIssuePromptForSkill('Stove Repair').suggestions, contains('Low burner flame'));
      expect(getIssuePromptForSkill('Other').suggestions, contains('Needs inspection'));
    });
  });
}
