package hu.unideb.inf.andor.szakdoga.dto;

public record AuthResponse(
        String token,
        Long id,
        String username,
        String role
) {}
