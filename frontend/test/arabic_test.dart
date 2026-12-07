import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kaboom_app/core/l10n/app_translations.dart';
import 'package:kaboom_app/core/l10n/ar.dart';
import 'package:kaboom_app/features/history/models/history.dart';

void main() {
  setUp(() => Get.addTranslations(AppTranslations().keys));
  tearDown(() => Get.locale = null);

  test('Arabic shows the Arabic text', () {
    Get.locale = const Locale('ar');
    expect('Log In'.tr, 'تسجيل الدخول');
    expect('Hi @name!'.trParams({'name': 'سارة'}), 'أهلاً سارة!');
    expect('@coins coins'.trParams({'coins': '340'}), '340 عملة');
  });

  test('English shows the key itself', () {
    Get.locale = const Locale('en');
    expect('Log In'.tr, 'Log In');
    expect('Hi @name!'.trParams({'name': 'Sara'}), 'Hi Sara!');
  });

  test('every Arabic text is filled in', () {
    for (final entry in ar.entries) {
      expect(entry.value.trim(), isNotEmpty, reason: entry.key);
    }
  });

  test('History numbers and chart labels in Arabic', () {
    Get.locale = const Locale('ar');
    expect(HistoryFormat.duration(5 * 3600), '5 س 00 د');
    expect(HistoryFormat.duration(45 * 60), '45 د');
    expect(HistoryRange.week.label, 'أسبوع');
    final week = [
      for (final l in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
        HistoryBar(label: l, focusMinutes: 0, current: false),
    ];
    expect(HistoryFormat.barLabel(week, 0), 'ن'); // Monday
    expect(HistoryFormat.barLabel(week, 3), 'خ'); // Thursday, not Tuesday
    final day = [const HistoryBar(label: '4p', focusMinutes: 0, current: false)];
    expect(HistoryFormat.barLabel(day, 0), '4م');
  });

  test('History stays the same in English', () {
    Get.locale = const Locale('en');
    expect(HistoryFormat.duration(5 * 3600), '5h 00m');
    expect(HistoryFormat.duration(45 * 60), '45m');
    final day = [const HistoryBar(label: '4p', focusMinutes: 0, current: false)];
    expect(HistoryFormat.barLabel(day, 0), '4p');
  });
}
