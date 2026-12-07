import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// What the robot sees during a session (Stage 3: FOCUSED, DISTRACTED, AWAY).
enum FocusState {
  focused(
    labelKey: 'Focused',
    messageKey: "Sparky's counting on you!",
    chipColor: Color(0xFF6D8CFF),
    chipBorder: Color(0xFF4F6BFF),
  ),
  distracted(
    labelKey: 'Distracted',
    messageKey: '3... 2... get back\nto work!',
    chipColor: Color(0xFFAA91FD),
    chipBorder: Color(0xFF8B5CF6),
  ),
  away(
    labelKey: 'Away',
    messageKey: 'Face Not Detected\nGet Back In Frame',
    chipColor: Color(0xFF757575),
    chipBorder: Color(0xFF5C5C5C),
  );

  const FocusState({
    required this.labelKey,
    required this.messageKey,
    required this.chipColor,
    required this.chipBorder,
  });

  // The English texts. An enum is const, so .tr can't run here; it runs in the getters below.
  final String labelKey;
  final String messageKey;

  /// Text on the status chip, in the app's language.
  String get label => labelKey.tr;

  /// Text under the timer (Figma "Focused / Distracted / Away Status In Session").
  String get message => messageKey.tr;

  final Color chipColor;
  final Color chipBorder;

  /// Reads the backend's value ("FOCUSED", "focused", ...). Unknown values count as focused.
  static FocusState fromApi(String value) => FocusState.values.firstWhere(
        (s) => s.name == value.toLowerCase(),
        orElse: () => FocusState.focused,
      );
}
