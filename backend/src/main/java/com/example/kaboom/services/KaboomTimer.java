package com.example.kaboom.services;

import com.example.kaboom.entities.FocusSession;
import com.example.kaboom.enums.SessionSource;
import com.example.kaboom.repositories.FocusSessionRepository;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;

/**
 * Every second, explodes the sessions whose 3-second KABOOM warning ran out.
 * Without this, a session would only explode at the next state report
 * (the robot and the phone send one every 10 seconds when nothing changes).
 */
@Component
public class KaboomTimer {

    private final FocusSessionRepository focusSessionRepository;
    private final FocusSessionService focusSessionService;
    private final CameraSessionService cameraSessionService;

    public KaboomTimer(
            FocusSessionRepository focusSessionRepository,
            FocusSessionService focusSessionService,
            CameraSessionService cameraSessionService) {
        this.focusSessionRepository = focusSessionRepository;
        this.focusSessionService = focusSessionService;
        this.cameraSessionService = cameraSessionService;
    }

    @Scheduled(fixedDelay = 1000)
    public void explodeOverdueWarnings() {
        LocalDateTime cutoff = LocalDateTime.now().minus(KaboomRule.WARNING);
        for (FocusSession session : focusSessionRepository
                .findByStatusAndExplosionTriggeredFalseAndKaboomWarningAtLessThanEqual(
                        FocusSession.SessionStatus.active, cutoff)) {
            try {
                if (session.getSource() == SessionSource.CAMERA) {
                    cameraSessionService.explodeIfWarningOver(session.getId());
                } else {
                    focusSessionService.explodeIfWarningOver(session.getId());
                }
            } catch (RuntimeException e) {
                // One bad session must not stop the others.
                System.err.println("KABOOM timer could not end session "
                        + session.getId() + ": " + e.getMessage());
            }
        }
    }
}
