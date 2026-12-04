package hu.unideb.inf.andor.szakdoga.dto;

//A kliens felé visszaküldött biztonságos szobaadatokat (id, name, joinCode, dmId) tartalmazó rekord.
public record LobbyDto(Long id, String name, String joinCode, Long dmId, String mapUrl, double gridSize,
                       double gridOffsetx, double gridOffsety) {
}
