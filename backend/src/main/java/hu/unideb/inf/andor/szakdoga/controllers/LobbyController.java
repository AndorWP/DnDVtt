package hu.unideb.inf.andor.szakdoga.controllers;

import hu.unideb.inf.andor.szakdoga.dto.CreateLobbyRequest;
import hu.unideb.inf.andor.szakdoga.dto.LobbyDto;
import hu.unideb.inf.andor.szakdoga.dto.TokenDto;
import hu.unideb.inf.andor.szakdoga.dto.UpdateLobbyRequest;
import hu.unideb.inf.andor.szakdoga.repository.LobbyRepository;
import hu.unideb.inf.andor.szakdoga.services.LobbyService;
import hu.unideb.inf.andor.szakdoga.services.TokenService;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import tools.jackson.databind.ObjectMapper;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;

@RestController
@RequestMapping("/api/lobbies")
public class LobbyController {

    private final LobbyService lobbyService;
    private final TokenService tokenService;
    private final SimpMessagingTemplate messagingTemplate;
    private final LobbyRepository lobbyRepository;
    private final ObjectMapper objectMapper;

    public LobbyController(LobbyService lobbyService,
                           TokenService tokenService,
                           SimpMessagingTemplate messagingTemplate,
                           LobbyRepository lobbyRepository,
                           ObjectMapper objectMapper) {
        this.lobbyService = lobbyService;
        this.tokenService = tokenService;
        this.messagingTemplate = messagingTemplate;
        this.lobbyRepository = lobbyRepository;
        this.objectMapper = objectMapper;
    }

    // Lobby kezelés (LobbyService)

    @GetMapping
    public ResponseEntity<List<LobbyDto>> getUserLobbies(@AuthenticationPrincipal Jwt jwt) {
        return ResponseEntity.ok(lobbyService.getUserLobbies(extractUserId(jwt)));
    }

    @GetMapping("/{joinCode}")
    public ResponseEntity<LobbyDto> getLobby(@PathVariable String joinCode,
                                             @AuthenticationPrincipal Jwt jwt) {
        return lobbyService.getLobbyForUser(joinCode, extractUserId(jwt))
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<LobbyDto> createLobby(@RequestBody CreateLobbyRequest request,
                                                @AuthenticationPrincipal Jwt jwt) {
        LobbyDto lobby = lobbyService.createLobby(request.name(), extractUserId(jwt));
        return ResponseEntity.ok(lobby);
    }

    @PostMapping("/join/{joinCode}")
    public ResponseEntity<LobbyDto> joinLobby(@PathVariable String joinCode,
                                              @AuthenticationPrincipal Jwt jwt) {
        return lobbyService.joinLobby(joinCode, extractUserId(jwt))
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @PutMapping("/{lobbyId}")
    public ResponseEntity<LobbyDto> renameLobby(@PathVariable Long lobbyId,
                                                @RequestBody UpdateLobbyRequest request,
                                                @AuthenticationPrincipal Jwt jwt) {
        LobbyDto updated = lobbyService.renameLobby(lobbyId, request.name(), extractUserId(jwt));
        return ResponseEntity.ok(updated);
    }

    @DeleteMapping("/{lobbyId}")
    public ResponseEntity<Void> deleteLobby(@PathVariable Long lobbyId,
                                            @AuthenticationPrincipal Jwt jwt) {
        String joinCode = lobbyService.deleteLobby(lobbyId, extractUserId(jwt));
        broadcastTokenEvent(joinCode, "LOBBY_DELETED", joinCode);
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/{lobbyId}/leave")
    public ResponseEntity<Void> leaveLobby(@PathVariable Long lobbyId,
                                           @AuthenticationPrincipal Jwt jwt) {
        lobbyService.leaveLobby(lobbyId, extractUserId(jwt));
        return ResponseEntity.noContent().build();
    }

    // Token CRUD műveletek (TokenService)
    @GetMapping("/{joinCode}/tokens")
    public List<TokenDto> getLobbyTokens(@PathVariable String joinCode) {
        return tokenService.getTokensByJoinCode(joinCode);
    }

    @PostMapping("/{joinCode}/tokens")
    public ResponseEntity<TokenDto> createToken(@PathVariable String joinCode,
                                                @RequestBody TokenDto request,
                                                @AuthenticationPrincipal Jwt jwt )  {
        TokenDto created = tokenService.createToken(joinCode, request, extractUserId(jwt));
        broadcastTokenEvent(joinCode, "TOKEN_ADD", objectMapper.writeValueAsString(created));
        return ResponseEntity.ok(created);
    }

    @PutMapping("/{joinCode}/tokens/{tokenId}")
    public ResponseEntity<TokenDto> updateToken(@PathVariable String joinCode,
                                                @PathVariable String tokenId,
                                                @RequestBody TokenDto request,
                                                @AuthenticationPrincipal Jwt jwt ) {
        TokenDto updated = tokenService.updateToken(joinCode, tokenId, request, extractUserId(jwt));
        broadcastTokenEvent(joinCode, "TOKEN_UPDATE", objectMapper.writeValueAsString(updated));
        return ResponseEntity.ok(updated);
    }

    @DeleteMapping("/{joinCode}/tokens/{tokenId}")
    public ResponseEntity<Void> deleteToken(@PathVariable String joinCode,
                                            @PathVariable String tokenId,
                                            @AuthenticationPrincipal Jwt jwt) {
        tokenService.deleteToken(joinCode, tokenId, extractUserId(jwt));
        broadcastTokenEvent(joinCode, "TOKEN_DELETE", tokenId);
        return ResponseEntity.noContent().build();
    }

    private void broadcastTokenEvent(String joinCode, String type, String payload) {
        Map<String, String> message = Map.of(
                "type", type,
                "sender", "SYSTEM",
                "content", payload
        );
        messagingTemplate.convertAndSend("/topic/lobby/" + joinCode, message);
    }

    // Battlemap és rács kezelés (csak DM)

    @PostMapping(value = "/{joinCode}/map", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<LobbyDto> uploadLobbyMap(@PathVariable String joinCode,
                                                   @RequestParam("file") MultipartFile file,
                                                   @AuthenticationPrincipal Jwt jwt) throws IOException {
        if (!isDungeonMaster(joinCode, extractUserId(jwt))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).build();
        }
        if (file.isEmpty()) {
            return ResponseEntity.badRequest().build();
        }

        String extension;
        try (var in = file.getInputStream();
             var iis = javax.imageio.ImageIO.createImageInputStream(in)) {
            var readers = javax.imageio.ImageIO.getImageReaders(iis);
            if (!readers.hasNext()) {
                return ResponseEntity.status(HttpStatus.UNSUPPORTED_MEDIA_TYPE).build();
            }
            var reader = readers.next();
            try {
                String formatName = reader.getFormatName().toLowerCase();
                extension = switch (formatName) {
                    case "png" -> ".png";
                    case "jpeg", "jpg" -> ".jpg";
                    default -> null;
                };
                if (extension == null) {
                    return ResponseEntity.status(HttpStatus.UNSUPPORTED_MEDIA_TYPE).build();
                }
                reader.setInput(iis);
                if (reader.read(0) == null) {
                    return ResponseEntity.badRequest().build();
                }
            } finally {
                reader.dispose();
            }
        }

        Path uploadDir = Paths.get("uploads/maps").toAbsolutePath().normalize();
        Files.createDirectories(uploadDir);

        /*
        Biztonságos fájlnév generálása, a felhasználó által feltöltött eredeti fájlnevet soha nem
        tekithetjuk biztonságosnak. Generálunk egy véletlenszerű egyedi UUID azonositot, és
        hozzáfűzi az ellenőrzött, engedélyezett kiterjesztést
         */
        String uniqueFilename = UUID.randomUUID() + extension;

        //összefűzzük a célmappa elérési útvonalát az új fájlnévvel
        //.normalize() feloldja és letisztitja az esetlegesen előforduló relativ hivatkozásokat
        Path targetPath = uploadDir.resolve(uniqueFilename).normalize();

        //path traversal elleni védelem
        if (!targetPath.startsWith(uploadDir)) {
            return ResponseEntity.badRequest().build();
        }

        try (var in = file.getInputStream()) {
            Files.copy(in, targetPath, StandardCopyOption.REPLACE_EXISTING);
        }

        String relativeUrl = "/uploads/maps/" + uniqueFilename;
        LobbyDto updated = lobbyService.updateLobbyMap(joinCode, relativeUrl);
        broadcastTokenEvent(joinCode, "MAP_UPDATE", relativeUrl);

        return ResponseEntity.ok(updated);
    }

    @DeleteMapping("/{joinCode}/map")
    public ResponseEntity<LobbyDto> clearLobbyMap(@PathVariable String joinCode,
                                                  @AuthenticationPrincipal Jwt jwt ) {
        if (!isDungeonMaster(joinCode, extractUserId(jwt))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).build();
        }
        LobbyDto updated = lobbyService.updateLobbyMap(joinCode, "");
        broadcastTokenEvent(joinCode, "MAP_UPDATE", "");
        return ResponseEntity.ok(updated);
    }

    @PutMapping("/{joinCode}/grid")
    public ResponseEntity<LobbyDto> updateLobbyGrid(@PathVariable String joinCode,
                                                    @RequestBody Map<String, Double> payload,
                                                    @AuthenticationPrincipal Jwt jwt ) {
        if (!isDungeonMaster(joinCode, extractUserId(jwt))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).build();
        }
        double gridSize = payload.getOrDefault("gridSize", 50.0);
        double gridOffsetX = payload.getOrDefault("gridOffsetX", 0.0);
        double gridOffsetY = payload.getOrDefault("gridOffsetY", 0.0);

        LobbyDto updated = lobbyService.updateLobbyGrid(joinCode, gridSize, gridOffsetX, gridOffsetY);

        String jsonPayload = objectMapper.writeValueAsString(Map.of(
                "gridSize", gridSize,
                "gridOffsetX", gridOffsetX,
                "gridOffsetY", gridOffsetY
        ));
        broadcastTokenEvent(joinCode, "GRID_UPDATE", jsonPayload);

        return ResponseEntity.ok(updated);
    }

    private boolean isDungeonMaster(String joinCode, Long userId) {
        if (userId == null) return false;
        return lobbyRepository.findByJoinCode(joinCode)
                .map(l -> l.getDungeonMaster() != null && l.getDungeonMaster().getId().equals(userId))
                .orElse(false);
    }

    private Long extractUserId(Jwt jwt) {
        return ((Number) jwt.getClaim("userId")).longValue();
    }
}