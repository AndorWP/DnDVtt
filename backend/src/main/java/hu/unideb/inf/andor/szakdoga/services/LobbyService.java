package hu.unideb.inf.andor.szakdoga.services;

import hu.unideb.inf.andor.szakdoga.dto.LobbyDto;
import hu.unideb.inf.andor.szakdoga.entity.Token;
import hu.unideb.inf.andor.szakdoga.repository.AppUserRepository;
import hu.unideb.inf.andor.szakdoga.repository.LobbyRepository;
import hu.unideb.inf.andor.szakdoga.entity.AppUser;
import hu.unideb.inf.andor.szakdoga.entity.Lobby;
import hu.unideb.inf.andor.szakdoga.repository.TokenRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

//A szobák létrehozását, a 6 karakteres kód generálását
// és a csatlakozás ellenőrzését végzi, majd az entitásokat LobbyDto-vá alakítja.
@Service
public class LobbyService {

    private final LobbyRepository lobbyRepository;
    private final AppUserRepository appUserRepository;
    private final TokenRepository tokenRepository;

    public LobbyService(LobbyRepository lobbyRepository, AppUserRepository appUserRepository, TokenRepository tokenRepository) {
        this.lobbyRepository = lobbyRepository;
        this.appUserRepository = appUserRepository;
        this.tokenRepository = tokenRepository;
    }

    //Szoba létrehozása, ahhoz kapcsolódó kód legenerálása
    @Transactional
    public LobbyDto createLobby(String name, Long dmId) {
        AppUser dm = appUserRepository.findById(dmId)
                .orElseThrow(() -> new IllegalArgumentException("Nem található DM ilyen azonosítóval: " + dmId));

        String joinCode = generateJoinCode();

        Lobby lobby = new Lobby();
        String lobbyName = (name != null && !name.isBlank()) ? name.trim() : "Névtelen kaland";
        lobby.setName(lobbyName);
        lobby.setJoinCode(joinCode);
        lobby.setDungeonMaster(dm);

        Lobby savedLobby = lobbyRepository.save(lobby);
        tokenRepository.save(new Token("1", "Gimli", 75.0, 75.0, "red", savedLobby));
        tokenRepository.save(new Token("2", "Gandalf", 175.0, 125.0, "blue", savedLobby));
        return mapToDto(savedLobby);
    }

    @Transactional(readOnly = true)
    public Optional<LobbyDto> joinLobby(String joinCode) {
        return lobbyRepository.findByJoinCode(joinCode)
                .map(this::mapToDto);
    }
    //szobához térkép hozzáadás
    @Transactional
    public LobbyDto updateLobbyMap(String joinCode, String mapUrl) {
        Lobby lobby = lobbyRepository.findByJoinCode(joinCode)
                .orElseThrow(() -> new IllegalArgumentException("Nem található szoba: " + joinCode));
        lobby.setMapUrl(mapUrl);
        return mapToDto(lobbyRepository.save(lobby));
    }
    //rácsbeállítások mentése
    @Transactional
    public LobbyDto updateLobbyGrid(String joinCode, double gridSize, double gridOffsetX, double gridOffsetY) {
        Lobby lobby = lobbyRepository.findByJoinCode(joinCode)
                .orElseThrow(() -> new IllegalArgumentException("Nem található szoba: " + joinCode));
        lobby.setGridSize(gridSize);
        lobby.setGridOffsetX(gridOffsetX);
        lobby.setGridOffsetY(gridOffsetY);
        return mapToDto(lobbyRepository.save(lobby));
    }

    // Segédmetódus az entitás DTO-vá alakítására
    private LobbyDto mapToDto(Lobby lobby) {
        return new LobbyDto(
                lobby.getId(),
                lobby.getName(),
                lobby.getJoinCode(),
                lobby.getDungeonMaster() != null ? lobby.getDungeonMaster().getId() : null,
                lobby.getMapUrl(),
                lobby.getGridSize(),
                lobby.getGridOffsetX(),
                lobby.getGridOffsetY()
        );
    }

    private String generateJoinCode() {
        return UUID.randomUUID().toString().substring(0, 6).toUpperCase();
    }

}
