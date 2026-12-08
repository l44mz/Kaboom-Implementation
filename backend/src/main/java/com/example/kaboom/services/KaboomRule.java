package com.example.kaboom.services;

import com.example.kaboom.entities.FocusSession;
import com.example.kaboom.enums.FocusState;

import java.time.Duration;
import java.time.LocalDateTime;

/**
 * When Sparky explodes. The same rule for robot and phone camera sessions.
 *
 * <ol>
 *   <li>Going Away twice, or Distracted four times, starts a 3-second warning.</li>
 *   <li>Back to Focused within the 3 seconds: no KABOOM (the next slip warns again).</li>
 *   <li>Still away or distracted after 3 seconds: Sparky explodes and the session ends,
 *       with the coins earned so far.</li>
 * </ol>
 *
 * The warning is checked on every state report, and by {@link KaboomTimer} every second,
 * so the session ends on time even when no report arrives.
 */
public final class KaboomRule {

    public static final int AWAY_LIMIT = 2;
    public static final int DISTRACTION_LIMIT = 4;
    public static final Duration WARNING = Duration.ofSeconds(3);

    /** What a new state means for the KABOOM. */
    public enum Outcome { NONE, WARNING, EXPLODE }

    private KaboomRule() {
    }

    /**
     * Applies a new state. Call it after the away and distraction counts include it,
     * and before the session's current state is replaced.
     */
    public static Outcome apply(
            FocusSession session, FocusState previous, FocusState next, LocalDateTime now) {
        if (session.isExplosionTriggered()) {
            return Outcome.NONE;
        }

        if (session.getKaboomWarningAt() != null) {
            if (warningOver(session, now)) {
                return Outcome.EXPLODE;
            }
            if (next == FocusState.FOCUSED) {
                session.setKaboomWarningAt(null); // saved just in time
                return Outcome.NONE;
            }
            return Outcome.WARNING;
        }

        boolean newSlip = next != FocusState.FOCUSED && next != previous;
        if (newSlip && limitReached(session)) {
            session.setKaboomWarningAt(now);
            return Outcome.WARNING;
        }
        return Outcome.NONE;
    }

    public static boolean limitReached(FocusSession session) {
        return session.getAwayCount() >= AWAY_LIMIT
                || session.getDistractionCount() >= DISTRACTION_LIMIT;
    }

    public static boolean warningOver(FocusSession session, LocalDateTime now) {
        LocalDateTime warningAt = session.getKaboomWarningAt();
        return warningAt != null && !now.isBefore(warningAt.plus(WARNING));
    }

    /** True while the warning is running (started, not over, no explosion yet). */
    public static boolean warningRunning(FocusSession session, LocalDateTime now) {
        return !session.isExplosionTriggered()
                && session.getKaboomWarningAt() != null
                && !warningOver(session, now);
    }
}
