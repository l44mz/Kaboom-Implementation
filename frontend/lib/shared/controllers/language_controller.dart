import 'dart:ui';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

/// The app language: English or Arabic. Saved on the phone, so the choice stays.
/// Arabic also turns the whole app right-to-left (done by MaterialApp in app.dart).
class LanguageController extends GetxController {
  LanguageController({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const english = Locale('en');
  static const arabic = Locale('ar');
  static const supported = [english, arabic];
  static const _key = 'language';

  final FlutterSecureStorage _storage;

  /// The current language. app.dart listens to it.
  final locale = english.obs;

  bool get isArabic => locale.value.languageCode == 'ar';

  /// The shared controller (registers it the first time, so tests work without main()).
  static LanguageController get to => Get.isRegistered<LanguageController>()
      ? Get.find<LanguageController>()
      : Get.put(LanguageController(), permanent: true);

  /// Reads the saved language. Called once in main() before the app starts.
  Future<void> load() async {
    String? saved;
    try {
      saved = await _storage.read(key: _key);
    } catch (_) {
      // No storage (for example in tests): keep English.
    }
    final start = saved == 'ar' ? arabic : english;
    locale.value = start;
    Get.locale = start; // the language .tr uses
  }

  /// Changes the language everywhere, at once, and saves it.
  Future<void> change(Locale value) async {
    locale.value = value;
    // Sets Get.locale and redraws every screen, so all the .tr texts update.
    await Get.updateLocale(value);
    try {
      await _storage.write(key: _key, value: value.languageCode);
    } catch (_) {}
  }

  /// English <-> Arabic.
  Future<void> toggle() => change(isArabic ? english : arabic);
}