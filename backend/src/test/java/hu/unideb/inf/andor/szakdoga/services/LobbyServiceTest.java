package hu.unideb.inf.andor.szakdoga.services;

import hu.unideb.inf.andor.szakdoga.dto.LobbyDto;
import hu.unideb.inf.andor.szakdoga.entity.AppUser;
import hu.unideb.inf.andor.szakdoga.entity.Lobby;
import hu.unideb.inf.andor.szakdoga.repository.AppUserRepository;
import hu.unideb.inf.andor.szakdoga.repository.LobbyRepository;
import hu.unideb.inf.andor.szakdoga.repository.TokenRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class LobbyServiceTest {

    @Mock
    private LobbyRepository lobbyRepository;
    @Mock
    private AppUserRepository appUserRepository;
    @Mock
    private TokenRepository tokenRepository;

    private LobbyService lobbyService;
    private AppUser dm;
    private AppUser player;
    private Lobby lobby;

    @BeforeEach
    void setUp() {
        lobbyService = new LobbyService(lobbyRepository, appUserRepository, tokenRepository);

        dm = new AppUser();
        dm.setId(1L);
        dm.setUsername("DungeonMaster");
        dm.setRole("PLAYER");

        player = new AppUser();
        player.setId(2L);
        player.setUsername("Adventurer");
        player.setRole("PLAYER");

        lobby = new Lobby();
        lobby.setId(10L);
        lobby.setName("Goblin Barlang");
        lobby.setJoinCode("ABC123");
        lobby.setDungeonMaster(dm);
    }

    @Test
    void getUserLobbiesReturnsMappedDtosWithDmUsernameAndPlayerCount() {
        lobby.getPlayers().add(player);
        when(lobbyRepository.findAllForUser(2L)).thenReturn(List.of(lobby));

        List<LobbyDto> result = lobbyService.getUserLobbies(2L);

        assertEquals(1, result.size());
        LobbyDto dto = result.get(0);
        assertEquals(10L, dto.id());
        assertEquals("Goblin Barlang", dto.name());
        assertEquals("ABC123", dto.joinCode());
        assertEquals(1L, dto.dmId());
        assertEquals("DungeonMaster", dto.dmUsername());
        assertEquals(1, dto.playerCount());
    }

    @Test
    void joinLobbyPersistsJoiningPlayerAndNormalizesCode() {
        when(lobbyRepository.findByJoinCode("ABC123")).thenReturn(Optional.of(lobby));
        when(appUserRepository.findById(2L)).thenReturn(Optional.of(player));
        when(lobbyRepository.save(any(Lobby.class))).thenAnswer(inv -> inv.getArgument(0));

        Optional<LobbyDto> result = lobbyService.joinLobby(" abc123 ", 2L);

        assertTrue(result.isPresent());
        assertEquals(1, result.get().playerCount());
        assertTrue(lobby.getPlayers().contains(player));
        verify(lobbyRepository).save(lobby);
    }

    @Test
    void joinLobbyDoesNotAddDmToPlayersSet() {
        when(lobbyRepository.findByJoinCode("ABC123")).thenReturn(Optional.of(lobby));

        Optional<LobbyDto> result = lobbyService.joinLobby("ABC123", 1L);

        assertTrue(result.isPresent());
        assertEquals(0, result.get().playerCount());
        verify(lobbyRepository, never()).save(any());
    }

    @Test
    void getLobbyForUserForbidsNonMember() {
        when(lobbyRepository.findByJoinCode("ABC123")).thenReturn(Optional.of(lobby));

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> lobbyService.getLobbyForUser("ABC123", 99L)
        );
        assertEquals(HttpStatus.FORBIDDEN, ex.getStatusCode());
    }

    @Test
    void renameLobbyAllowsDmAndForbidsPlayer() {
        when(lobbyRepository.findById(10L)).thenReturn(Optional.of(lobby));
        when(lobbyRepository.save(any(Lobby.class))).thenAnswer(inv -> inv.getArgument(0));

        LobbyDto renamed = lobbyService.renameLobby(10L, "  Új Kampány  ", 1L);
        assertEquals("Új Kampány", renamed.name());

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> lobbyService.renameLobby(10L, "Hack", 2L)
        );
        assertEquals(HttpStatus.FORBIDDEN, ex.getStatusCode());
    }

    @Test
    void deleteLobbyRemovesTokensClearsPlayersAndDeletesLobbyForDm() {
        lobby.getPlayers().add(player);
        when(lobbyRepository.findById(10L)).thenReturn(Optional.of(lobby));

        String deletedJoinCode = lobbyService.deleteLobby(10L, 1L);

        assertEquals("ABC123", deletedJoinCode);
        assertTrue(lobby.getPlayers().isEmpty());
        verify(tokenRepository).deleteByLobbyId(10L);
        verify(tokenRepository).flush();
        verify(lobbyRepository).delete(lobby);
    }

    @Test
    void deleteLobbyForbidsNonDm() {
        when(lobbyRepository.findById(10L)).thenReturn(Optional.of(lobby));

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> lobbyService.deleteLobby(10L, 2L)
        );
        assertEquals(HttpStatus.FORBIDDEN, ex.getStatusCode());
        verify(lobbyRepository, never()).delete(any());
    }

    @Test
    void leaveLobbyRemovesPlayerAndRejectsDm() {
        lobby.getPlayers().add(player);
        when(lobbyRepository.findById(10L)).thenReturn(Optional.of(lobby));

        lobbyService.leaveLobby(10L, 2L);
        assertFalse(lobby.getPlayers().contains(player));
        verify(lobbyRepository).save(lobby);

        ResponseStatusException ex = assertThrows(
                ResponseStatusException.class,
                () -> lobbyService.leaveLobby(10L, 1L)
        );
        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatusCode());
    }
}
