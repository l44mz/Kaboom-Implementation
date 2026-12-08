import 'focus_state.dart';

/// What the backend says about a running session: the latest state and the KABOOM.
///
/// The KABOOM rule (backend KaboomRule): going Away twice, or Distracted four
/// times, starts a 3-second warning. Back to Focused in time saves Sparky.
/// Otherwise Sparky explodes and the session ends, with the coins earned so far.
class SessionUpdate {
  const SessionUpdate({
    this.state,
    this.kaboomWarning = false,
    this.exploded = false,
    this.status,
    this.rewardEarned,
  });

  /// Reads the JSON of GET /focus-sessions/{id}, GET /camera-sessions/{id}
  /// or POST /camera-sessions/{id}/state. The field names are the same in all three.
  factory SessionUpdate.fromJson(Map<String, dynamic> json) {
    final state = json['currentState'] ?? json['state'];
    final reward = json['rewardEarned'];
    return SessionUpdate(
      state: state is String ? FocusState.fromApi(state) : null,
      kaboomWarning: json['kaboomWarning'] == true,
      exploded: json['explosionTriggered'] == true,
      status: json['status'] as String?,
      rewardEarned: reward is num ? reward.toInt() : null,
    );
  }

  /// The user's latest state, or null before the first one arrives.
  final FocusState? state;

  /// True during the 3 seconds before the KABOOM.
  final bool kaboomWarning;

  /// True once Sparky exploded (the session is then over).
  final bool exploded;

  /// "active", "paused" or "completed".
  final String? status;

  /// The coins the session earned. Final only once [isCompleted].
  final int? rewardEarned;

  bool get isCompleted => status?.toLowerCase() == 'completed';

  @override
  bool operator ==(Object other) =>
      other is SessionUpdate &&
      other.state == state &&
      other.kaboomWarning == kaboomWarning &&
      other.exploded == exploded &&
      other.status == status &&
      other.rewardEarned == rewardEarned;

  @override
  int get hashCode =>
      Object.hash(state, kaboomWarning, exploded, status, rewardEarned);
}
