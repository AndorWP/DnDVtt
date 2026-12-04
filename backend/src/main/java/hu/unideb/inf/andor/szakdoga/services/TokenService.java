package hu.unideb.inf.andor.szakdoga.services;

import hu.unideb.inf.andor.szakdoga.dto.TokenDto;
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
import java.util.UUID;

//A tokenek lekérdezését és a WebSocket mozgatások tranzakcionális (@Transactional) adatbázis-mentését kezeli.
@Service
public class TokenService {

    private final TokenRepository tokenRepository;
    private final LobbyRepository lobbyRepository;
    private final AppUserRepository appUserRepository;


    public TokenService(TokenRepository tokenRepository, LobbyRepository lobbyRepository, AppUserRepository appUserRepository) {
        this.tokenRepository = tokenRepository;
        this.lobbyRepository = lobbyRepository;
        this.appUserRepository = appUserRepository;
    }

    //Tokenek lekérése DTO listaként szobakód alapján
    @Transactional(readOnly = true)
    public List<TokenDto> getTokensByJoinCode(String joinCode) {
        return tokenRepository.findByLobbyJoinCode(joinCode)
                .stream()
                .map(this::mapToDto).toList();

    }

    @Transactional
    public TokenDto createToken(String joinCode, TokenDto dto, Long userId) {
        Lobby lobby = lobbyRepository.findByJoinCode(joinCode)
                .orElseThrow(() -> new IllegalArgumentException("Nem található szoba: " + joinCode));

        String generatedId = (dto.id() != null && !dto.id().isBlank())
                ? dto.id()
                : UUID.randomUUID().toString();

        Token token = new Token(generatedId, dto.name(), dto.x(), dto.y(), dto.color(), lobby);
        applyStats(token, dto);

        // Tulajdonos rögzítése a bejelentkezett AppUser vagy a DTO alapján
        if (userId != null) {
            AppUser owner = appUserRepository.findById(userId)
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Érvénytelen felhasználó."));
            token.setOwnerId(owner.getId());
            token.setOwnerName(owner.getUsername());
        }

        return mapToDto(tokenRepository.save(token));
    }

    @Transactional
    public TokenDto updateToken(String joinCode, String tokenId, TokenDto dto, Long userId) {
        Token token = tokenRepository.findByLobbyJoinCodeAndTokenId(joinCode, tokenId)
                .orElseThrow(() -> new IllegalArgumentException("Nem található token: " + tokenId));

        if (!canModifyToken(token.getLobby(), token, userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Nincs jogosultságod a karakter módosításához.");
        }

        token.setName(dto.name());
        token.setColor(dto.color());
        applyStats(token, dto);
        // Az ownerId és ownerName szándékosan változatlan marad, így DM szerkesztésnél is megmarad a tulajdonos

        return mapToDto(tokenRepository.save(token));
    }

    @Transactional
    public void deleteToken(String joinCode, String tokenId, Long userId) {
        Token token = tokenRepository.findByLobbyJoinCodeAndTokenId(joinCode, tokenId)
                .orElseThrow(() -> new IllegalArgumentException("Nem található token: " + tokenId));

        if (!canModifyToken(token.getLobby(), token, userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Nincs jogosultságod a karakter törléséhez.");
        }

        tokenRepository.delete(token);
    }

    //Token pozíciójának frissítése WebSocket mozgatáskor
    @Transactional
    public boolean updateTokenPosition(String joinCode, String tokenId, double x, double y, Long userId) {
        return tokenRepository.findByLobbyJoinCodeAndTokenId(joinCode, tokenId)
                .filter(token -> canModifyToken(token.getLobby(), token, userId))
                .map(token -> {
                    token.setPositionX(x);
                    token.setPositionY(y);
                    tokenRepository.save(token);
                    return true;
                })
                .orElse(false);
    }

    private boolean canModifyToken(Lobby lobby, Token token, Long userId) {
        if (userId == null) return false;
        boolean isDm = lobby.getDungeonMaster() != null && lobby.getDungeonMaster().getId().equals(userId);
        if (isDm) return true;
        return token.getOwnerId() != null && token.getOwnerId().equals(userId);
    }


    private void applyStats(Token token, TokenDto dto) {
        token.setMaxHp(dto.maxHp());
        token.setCurrentHp(dto.currentHp());
        token.setArmorClass(dto.armorClass());
        token.setSpeed(dto.speed());
        token.setStrength(dto.strength());
        token.setDexterity(dto.dexterity());
        token.setConstitution(dto.constitution());
        token.setIntelligence(dto.intelligence());
        token.setWisdom(dto.wisdom());
        token.setCharisma(dto.charisma());
    }


    private TokenDto mapToDto(Token t) {
        return new TokenDto(
                t.getTokenId(),
                t.getName(),
                t.getPositionX(),
                t.getPositionY(),
                t.getColor(),
                t.getOwnerId(),
                t.getOwnerName(),
                t.getMaxHp(),
                t.getCurrentHp(),
                t.getArmorClass(),
                t.getSpeed(),
                t.getStrength(),
                t.getDexterity(),
                t.getConstitution(),
                t.getIntelligence(),
                t.getWisdom(),
                t.getCharisma()
        );
    }

}
