import 'package:get/get.dart';

import 'ar.dart';

/// All the app's languages for GetX.
/// English needs no list: the English text is the key, so English shows the key itself.
class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
        'en': const {},
        'ar': ar,
      };
}