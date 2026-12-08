package com.example.kaboom.dtos;

import io.swagger.v3.oas.annotations.media.Schema;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Represents the response returned when a focus session is created
 * or its status is updated.
 */
@Schema(description = "Response containing focus session details.")
public class SessionResponse {

    @Schema(
            description = "Unique ID of the focus session",
            example = "123e4567-e89b-12d3-a456-426614174000"
    )
    private UUID id;

    @Schema(
            description = "ID of the associated robot, if available",
            example = "123e4567-e89b-12d3-a456-426614174001",
            nullable = true
    )
    private UUID robotId;

    @Schema(
            description = "Planned session duration in seconds",
            example = "1800"
    )
    private Integer plannedDurationSeconds;

    @Schema(
            description = "Session start timestamp",
            example = "2026-10-07T14:00:00"
    )
    private LocalDateTime startTime;

    @Schema(
            description = "Current session status: active, paused, or completed",
            example = "active"
    )
    private String status;

    @Schema(
            description = "Last state reported by the robot: FOCUSED, DISTRACTED or AWAY "
                    + "(null until the robot sends its first state)",
            example = "FOCUSED",
            nullable = true
    )
    private String currentState;

    @Schema(
            description = "Whether Sparky has exploded during this session",
            example = "false"
    )
    private boolean explosionTriggered = false;

    @Schema(
            description = "True during the 3-second warning before the KABOOM",
            example = "false"
    )
    private boolean kaboomWarning = false;

    @Schema(
            description = "Coins earned, once the session is completed (0 before)",
            example = "0"
    )
    private int rewardEarned = 0;

    public SessionResponse() {
    }

    public SessionResponse(
            UUID id,
            UUID robotId,
            Integer plannedDurationSeconds,
            LocalDateTime startTime,
            String status) {
        this(id, robotId, plannedDurationSeconds, startTime, status, null, false);
    }

    public SessionResponse(
            UUID id,
            UUID robotId,
            Integer plannedDurationSeconds,
            LocalDateTime startTime,
            String status,
            String currentState) {
        this(id, robotId, plannedDurationSeconds, startTime, status, currentState, false);
    }

    public SessionResponse(
            UUID id,
            UUID robotId,
            Integer plannedDurationSeconds,
            LocalDateTime startTime,
            String status,
            String currentState,
            boolean explosionTriggered) {
        this.id = id;
        this.robotId = robotId;
        this.plannedDurationSeconds = plannedDurationSeconds;
        this.startTime = startTime;
        this.status = status;
        this.currentState = currentState;
        this.explosionTriggered = explosionTriggered;
    }

    public UUID getId() {
        return id;
    }

    public void setId(UUID id) {
        this.id = id;
    }

    public UUID getRobotId() {
        return robotId;
    }

    public void setRobotId(UUID robotId) {
        this.robotId = robotId;
    }

    public Integer getPlannedDurationSeconds() {
        return plannedDurationSeconds;
    }

    public void setPlannedDurationSeconds(Integer plannedDurationSeconds) {
        this.plannedDurationSeconds = plannedDurationSeconds;
    }

    public LocalDateTime getStartTime() {
        return startTime;
    }

    public void setStartTime(LocalDateTime startTime) {
        this.startTime = startTime;
    }

    public String getStatus() {
        return status;
    }

    public void setStatus(String status) {
        this.status = status;
    }

    public String getCurrentState() {
        return currentState;
    }

    public void setCurrentState(String currentState) {
        this.currentState = currentState;
    }

    public boolean isExplosionTriggered() {
        return explosionTriggered;
    }

    public void setExplosionTriggered(boolean explosionTriggered) {
        this.explosionTriggered = explosionTriggered;
    }

    public boolean isKaboomWarning() {
        return kaboomWarning;
    }

    public void setKaboomWarning(boolean kaboomWarning) {
        this.kaboomWarning = kaboomWarning;
    }

    public int getRewardEarned() {
        return rewardEarned;
    }

    public void setRewardEarned(int rewardEarned) {
        this.rewardEarned = rewardEarned;
    }
}