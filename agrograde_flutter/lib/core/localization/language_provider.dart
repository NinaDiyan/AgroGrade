import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppLanguage {
  english('en', 'English', '🇬🇧'),
  malay('ms', 'Bahasa Melayu', '🇲🇾');

  final String code;
  final String label;
  final String flag;
  const AppLanguage(this.code, this.label, this.flag);

  static AppLanguage fromCode(String code) {
    final lower = code.toLowerCase();
    if (lower == 'ms' || lower == 'my' || lower.contains('malay') || lower.contains('melayu')) {
      return AppLanguage.malay;
    }
    return AppLanguage.english;
  }
}

class LanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() {
    return AppLanguage.english;
  }

  void setLanguage(AppLanguage language) {
    state = language;
  }

  void toggleLanguage() {
    final next = state == AppLanguage.english ? AppLanguage.malay : AppLanguage.english;
    setLanguage(next);
  }
}

final languageProvider =
    NotifierProvider<LanguageNotifier, AppLanguage>(LanguageNotifier.new);
