import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/locale_provider.dart';
import 'app_locale.dart' as loc;
import 'app_translations.dart';

export '../providers/locale_provider.dart';

/// Reactive string-key translation lookup provider backed by the unified
/// [localeProvider] from `core/providers/locale_provider.dart`.
final translationProvider = Provider.family<String, String>((ref, key) {
  final lang = ref.watch(localeProvider);
  return AppTranslations.get(
    key,
    language: loc.AppLanguage.fromCode(lang.code),
  );
});
