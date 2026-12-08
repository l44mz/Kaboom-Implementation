package com.example.kaboom.dtos;

import com.example.kaboom.enums.FocusState;

public record CameraStateResponse(
        String message,
        FocusState currentState,
        Long sequenceNumber,
        boolean explosionTriggered,
        // true during the 3-second warning before the KABOOM
        boolean kaboomWarning,
        // active, paused or completed (completed right after a KABOOM)
        String status) {}
