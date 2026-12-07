import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'shared/controllers/language_controller.dart';

class KaboomApp extends StatelessWidget {
  const KaboomApp({super.key});

  @override
  Widget build(BuildContext context) {
    final language = LanguageController.to;
    // Obx: when the language changes, MaterialApp gets the new locale.
    // For Arabic it turns everything right-to-left and uses Arabic for
    // Flutter's own texts (date pickers, "Back" tooltips ...).
    return Obx(
      () => MaterialApp.router(
        title: 'Kaboom!',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: appRouter,
        locale: language.locale.value,
        supportedLocales: LanguageController.supported,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
    );
  }
}