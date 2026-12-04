package hu.unideb.inf.andor.szakdoga.dto;

//A WebSocket csatornán utazó üzenetek alapstruktúrája (sender, content, type).
public record LobbyMessage(String sender, String content, String type) {
}
