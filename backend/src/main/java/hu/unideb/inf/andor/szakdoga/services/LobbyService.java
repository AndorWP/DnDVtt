package hu.unideb.inf.andor.szakdoga.services;

import hu.unideb.inf.andor.szakdoga.dto.LobbyDto;
import hu.unideb.inf.andor.szakdoga.entity.AppUser;
import hu.unideb.inf.andor.szakdoga.entity.Lobby;
import hu.unideb.inf.andor.szakdoga.entity.Token;
import hu.unideb.inf.andor.szakdoga.repository.AppUserRepository;
import hu.unideb.inf.andor.szakdoga.repository.LobbyRepository;
import hu.unideb.inf.andor.szakdoga.repository.TokenRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

//A szobák létrehozását, listázását, a 6 karakteres kód generálását
// és a csatlakozás / kezelés ellenőrzését végzi, majd az entitásokat LobbyDto-vá alakítja.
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

    //Felhasználóhoz tartozó kampányok (DM vagy csatlakozott játékos) lekérése
    @Transactional(readOnly = true)
    public List<LobbyDto> getUserLobbies(Long userId) {
        return lobbyRepository.findAllForUser(userId)
                .stream()
                .map(this::mapToDto)
                .toList();
    }

    //Egy konkrét kampány legfrissebb adatainak lekérése tagok (DM vagy játékos) számára
    @Transactional(readOnly = true)
    public Optional<LobbyDto> getLobbyForUser(String joinCode, Long userId) {
        String normalizedCode = normalizeJoinCode(joinCode);
        return lobbyRepository.findByJoinCode(normalizedCode)
                .map(lobby -> {
                    if (!isMember(lobby, userId)) {
                        throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Nincs hozzáférésed ehhez a kampányhoz.");
                    }
                    return mapToDto(lobby);
                });
    }

    //Szoba létrehozása, ahhoz kapcsolódó kód legenerálása
    @Transactional
    public LobbyDto createLobby(String name, Long dmId) {
        AppUser dm = appUserRepository.findById(dmId)
                .orElseThrow(() -> new IllegalArgumentException("Such DM ID could not be found: " + dmId));

        String joinCode = generateUniqueJoinCode();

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

    //Csatlakozás kóddal: a játékost elmenti a lobby_players táblába, így később a Lobby Managerben is megjelenik
    @Transactional
    public Optional<LobbyDto> joinLobby(String joinCode, Long userId) {
        String normalizedCode = normalizeJoinCode(joinCode);
        return lobbyRepository.findByJoinCode(normalizedCode)
                .map(lobby -> {
                    if (userId != null && !isDm(lobby, userId) && !isPlayer(lobby, userId)) {
                        AppUser user = appUserRepository.findById(userId)
                                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Érvénytelen felhasználó."));
                        lobby.getPlayers().add(user);
                        lobby = lobbyRepository.save(lobby);
                    }
                    return mapToDto(lobby);
                });
    }

    //Kampány átnevezése (csak DM)
    @Transactional
    public LobbyDto renameLobby(Long lobbyId, String newName, Long userId) {
        if (newName == null || newName.isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "A kampány neve nem lehet üres.");
        }
        Lobby lobby = lobbyRepository.findById(lobbyId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "A kampány nem található."));
        if (!isDm(lobby, userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Csak a DM nevezheti át a kampányt.");
        }
        lobby.setName(newName.trim());
        return mapToDto(lobbyRepository.save(lobby));
    }

    //Kampány törlése (csak DM) - a hozzá tartozó tokeneket és játékoskapcsolatokat is törli
    @Transactional
    public String deleteLobby(Long lobbyId, Long userId) {
        Lobby lobby = lobbyRepository.findById(lobbyId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "A kampány nem található."));
        if (!isDm(lobby, userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Csak a DM törölheti a kampányt.");
        }
        String joinCode = lobby.getJoinCode();
        tokenRepository.deleteByLobbyId(lobbyId);
        tokenRepository.flush();
        lobby.getPlayers().clear();
        lobbyRepository.delete(lobby);
        return joinCode;
    }

    //Kilépés egy kampányból (csak játékos)
    @Transactional
    public void leaveLobby(Long lobbyId, Long userId) {
        Lobby lobby = lobbyRepository.findById(lobbyId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "A kampány nem található."));
        if (isDm(lobby, userId)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "A DM nem léphet ki a saját kampányából, csak törölheti azt.");
        }
        boolean removed = lobby.getPlayers().removeIf(p -> p.getId().equals(userId));
        if (removed) {
            lobbyRepository.save(lobby);
        }
    }

    //szobához térkép hozzáadás
    @Transactional
    public LobbyDto updateLobbyMap(String joinCode, String mapUrl) {
        Lobby lobby = lobbyRepository.findByJoinCode(joinCode)
                .orElseThrow(() -> new IllegalArgumentException("Room could not be found: " + joinCode));
        lobby.setMapUrl(mapUrl);
        return mapToDto(lobbyRepository.save(lobby));
    }

    //rácsbeállítások mentése
    @Transactional
    public LobbyDto updateLobbyGrid(String joinCode, double gridSize, double gridOffsetX, double gridOffsetY) {
        Lobby lobby = lobbyRepository.findByJoinCode(joinCode)
                .orElseThrow(() -> new IllegalArgumentException("Room could not be found: " + joinCode));
        lobby.setGridSize(gridSize);
        lobby.setGridOffsetX(gridOffsetX);
        lobby.setGridOffsetY(gridOffsetY);
        return mapToDto(lobbyRepository.save(lobby));
    }

    private boolean isDm(Lobby lobby, Long userId) {
        return userId != null
                && lobby.getDungeonMaster() != null
                && lobby.getDungeonMaster().getId().equals(userId);
    }

    private boolean isPlayer(Lobby lobby, Long userId) {
        return userId != null
                && lobby.getPlayers() != null
                && lobby.getPlayers().stream().anyMatch(p -> p.getId().equals(userId));
    }

    private boolean isMember(Lobby lobby, Long userId) {
        return isDm(lobby, userId) || isPlayer(lobby, userId);
    }

    private String normalizeJoinCode(String joinCode) {
        return joinCode == null ? "" : joinCode.trim().toUpperCase();
    }

    // Segédmetódus az entitás DTO-vá alakítására
    private LobbyDto mapToDto(Lobby lobby) {
        return new LobbyDto(
                lobby.getId(),
                lobby.getName(),
                lobby.getJoinCode(),
                lobby.getDungeonMaster() != null ? lobby.getDungeonMaster().getId() : null,
                lobby.getDungeonMaster() != null ? lobby.getDungeonMaster().getUsername() : null,
                lobby.getMapUrl(),
                lobby.getGridSize(),
                lobby.getGridOffsetX(),
                lobby.getGridOffsetY(),
                lobby.getPlayers() != null ? lobby.getPlayers().size() : 0
        );
    }

    private String generateUniqueJoinCode() {
        String code;
        do {
            code = UUID.randomUUID().toString().substring(0, 6).toUpperCase();
        } while (lobbyRepository.findByJoinCode(code).isPresent());
        return code;
    }

}
