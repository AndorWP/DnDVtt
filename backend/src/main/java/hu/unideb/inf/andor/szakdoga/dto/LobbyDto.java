package hu.unideb.inf.andor.szakdoga.dto;

//A kliens felé visszaküldött biztonságos szobaadatokat tartalmazó rekord.
public record LobbyDto(
        Long id,
        String name,
        String joinCode,
        Long dmId,
        String dmUsername,
        String mapUrl,
        double gridSize,
        double gridOffsetX,
        double gridOffsetY,
        int playerCount
) {
}
