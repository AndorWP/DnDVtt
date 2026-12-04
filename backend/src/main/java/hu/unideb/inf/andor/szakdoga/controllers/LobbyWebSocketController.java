package hu.unideb.inf.andor.szakdoga.controllers;

import hu.unideb.inf.andor.szakdoga.dto.LobbyMessage;
import hu.unideb.inf.andor.szakdoga.services.TokenService;
import org.springframework.messaging.handler.annotation.DestinationVariable;
import org.springframework.messaging.handler.annotation.MessageMapping;
import org.springframework.messaging.handler.annotation.SendTo;
import org.springframework.stereotype.Controller;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;
import java.security.Principal;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;


//A valós idejű WebSocket üzeneteket fogadja (/app/lobby/{joinCode}/send),
// meghívja az adatbázis-frissítést tokenmozgatáskor,
// majd továbbítja az üzenetet a szoba összes feliratkozott kliensének (/topic/lobby/{joinCode}).

@Controller
public class LobbyWebSocketController {

    private final TokenService tokenService;
    private final SimpMessagingTemplate messagingTemplate;
    private final ObjectMapper objectMapper;

    public LobbyWebSocketController(TokenService tokenService,
                                    SimpMessagingTemplate messagingTemplate,
                                    ObjectMapper objectMapper) {
        this.tokenService = tokenService;
        this.messagingTemplate = messagingTemplate;
        this.objectMapper = objectMapper;
    }

    @MessageMapping("/lobby/{joinCode}/send")
    public void handleLobbyMessage(@DestinationVariable String joinCode,
                                   LobbyMessage message,
                                   Principal principal) {
        if (!(principal instanceof JwtAuthenticationToken jwtAuth)) {
            return;
        }
        Long userId = ((Number) jwtAuth.getToken().getClaim("userId")).longValue();

        if ("TOKEN_MOVE".equals(message.type())) {
            try {
                JsonNode node = objectMapper.readTree(message.content());
                String tokenId = node.get("tokenId").asText();
                double x = node.get("x").asDouble();
                double y = node.get("y").asDouble();

                boolean allowed = tokenService.updateTokenPosition(joinCode, tokenId, x, y, userId);
                if (!allowed) {
                    return; // a nem hitelesített lépéseket nem broadcastolja
                }
            } catch (Exception e) {
                return;
            }
        }
        messagingTemplate.convertAndSend("/topic/lobby/" + joinCode, message);
    }
}


