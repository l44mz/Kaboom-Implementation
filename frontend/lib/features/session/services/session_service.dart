import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../models/focus_session.dart';
import '../models/session_update.dart';

/// API calls for focus sessions.
class SessionService {
  SessionService(this._api);

  final ApiClient _api;

  /// POST /api/v1/focus-sessions/start: starts a session for the logged-in user.
  Future<FocusSession> startSession({
    required int plannedDurationSeconds,
    String? robotId,
  }) async {
    final response = await _api.dio.post(
      '/focus-sessions/start',
      data: {
        'plannedDurationSeconds': plannedDurationSeconds,
        'robotId': ?robotId,
      },
    );
    return FocusSession.fromJson(response.data as Map<String, dynamic>);
  }

  /// GET /api/v1/focus-sessions/{id}: the latest state, the KABOOM warning,
  /// whether Sparky exploded, and the coins once the session is over.
  Future<SessionUpdate> getUpdate(String sessionId) async {
    final response = await _api.dio.get('/focus-sessions/$sessionId');
    return SessionUpdate.fromJson(response.data as Map<String, dynamic>);
  }

  /// The session as it changes on the backend. Asks every [every] (once a second,
  /// so the 3-second KABOOM warning shows in time) and gives a new value only
  /// when something changed. Stops when the listener cancels.
  Stream<SessionUpdate> updates(
    String sessionId, {
    Duration every = const Duration(seconds: 1),
  }) async* {
    SessionUpdate? last;
    while (true) {
      try {
        final update = await getUpdate(sessionId);
        if (update != last) {
          last = update;
          yield update;
        }
      } catch (_) {
        // Network hiccup: keep showing the last update and try again next time.
      }
      await Future<void>.delayed(every);
    }
  }

  /// PUT /api/v1/focus-sessions/{id}/pause
  Future<void> pauseSession(String sessionId) async {
    await _api.dio.put('/focus-sessions/$sessionId/pause');
  }

  /// PUT /api/v1/focus-sessions/{id}/resume
  Future<void> resumeSession(String sessionId) async {
    await _api.dio.put('/focus-sessions/$sessionId/resume');
  }

  /// PUT /api/v1/focus-sessions/{id}/end. Returns the coins earned (rewardEarned).
  Future<int> endSession(String sessionId) async {
    final response = await _api.dio.put('/focus-sessions/$sessionId/end');
    final data = response.data as Map<String, dynamic>;
    return (data['rewardEarned'] as num?)?.toInt() ?? 0;
  }
}

/// The message to show when starting a session fails.
String startSessionErrorMessage(Object error) {
  if (error is DioException && error.response?.statusCode == 409) {
    return 'You already have a session running.'.tr;
  }
  return apiErrorMessage(error);
}
