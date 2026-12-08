import 'dart:math' as math;

import 'package:get/get.dart';

/// What the Session Complete screen shows about a finished session.
class SessionResult {
  const SessionResult({
    required this.focusedSeconds,
    required this.coinsEarned,
    required this.endedEarly,
    this.exploded = false,
  });

  /// Built in the app until PUT /focus-sessions/{id}/end works, using the
  /// server's coin rule so the numbers match later.
  factory SessionResult.local({
    required int focusedSeconds,
    required bool endedEarly,
    bool exploded = false,
  }) =>
      SessionResult(
        focusedSeconds: focusedSeconds,
        coinsEarned: coinsFor(focusedSeconds),
        endedEarly: endedEarly,
        exploded: exploded,
      );

  final int focusedSeconds;
  final int coinsEarned;

  /// True when the user tapped End Session before the timer finished (US-09).
  final bool endedEarly;

  /// True when Sparky exploded (KABOOM) and ended the session.
  /// The coins earned before the explosion still count.
  final bool exploded;

  /// Server rule (FocusSessionService.endSession): one coin per focused minute, max 30.
  static int coinsFor(int focusedSeconds) => math.min(30, focusedSeconds ~/ 60);

  /// "60 minutes", "1 minute", or "45 seconds" under a minute.
  String get timeFocusedLabel {
    final minutes = focusedSeconds ~/ 60;
    if (minutes == 0) return '@seconds seconds'.trParams({'seconds': '$focusedSeconds'});
    return minutes == 1 ? '1 minute'.tr : '@minutes minutes'.trParams({'minutes': '$minutes'});
  }
}
