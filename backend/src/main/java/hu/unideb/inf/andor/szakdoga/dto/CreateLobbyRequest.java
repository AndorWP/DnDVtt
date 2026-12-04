package hu.unideb.inf.andor.szakdoga.dto;

//A Flutter kliensről érkező új szoba létrehozási kérés JSON törzsét (name, dmId) leképező rekord.
public record CreateLobbyRequest(String name, Long dmId) {
}
