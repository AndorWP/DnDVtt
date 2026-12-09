package hu.unideb.inf.andor.szakdoga.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.MessagingException;
import org.springframework.messaging.simp.config.ChannelRegistration;
import org.springframework.messaging.simp.config.MessageBrokerRegistry;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.ChannelInterceptor;
import org.springframework.messaging.support.MessageHeaderAccessor;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.socket.config.annotation.EnableWebSocketMessageBroker;
import org.springframework.web.socket.config.annotation.StompEndpointRegistry;
import org.springframework.web.socket.config.annotation.WebSocketMessageBrokerConfigurer;

import java.util.List;
/*
Ez az osztály a WebSocket konfigurációs osztálya. JWT-alapú hitelesítéssel biztosítva van.
Bekapcsolja a WebSocket üzenetközvetítő támogatását STOMP-protokollon keresztül.
 */
@Configuration
@EnableWebSocketMessageBroker
public class WebSocketConfig implements WebSocketMessageBrokerConfigurer {

    private final JwtDecoder jwtDecoder;
    private final List<String> allowedOrigins;

    public WebSocketConfig(
            JwtDecoder jwtDecoder,
            @Value("${app.cors.allowed-origins:http://localhost:*,http://127.0.0.1:*}") List<String> allowedOrigins) {
        this.jwtDecoder = jwtDecoder;
        this.allowedOrigins = allowedOrigins;
    }
    /*
    Létrehoz egy memóriában futó üzenetközvetítőt.
    A szerver minden olyan üzenetet, aminek a célcíme /topic-kal kezdődik,
     szétküld az összes olyan kliensnek, aki feliratkozott erre a csatornára.

     Meghatározza, hogy a klienstől érkező üzenetek közül melyikeket kell a szerver oldali
     @MessageMapping kontroller metódusokhoz irányítani
     */
    @Override
    public void configureMessageBroker(MessageBrokerRegistry config) {
        config.enableSimpleBroker("/topic");
        config.setApplicationDestinationPrefixes("/app");
        config.setUserDestinationPrefix("/user");
    }
    /*
    Csatlakozási végpontok beállítása.
    /ws-vtt: Ezen az URL-en keresztül tudnak a kliensek WebSocket-kapcsolatot nyitni a szerverrel,
     és itt állítja be a CORS-engedélyeket is (setAllowedOriginPatterns).

     withSockJS(): fallback megoldás, ez pedig a tiszta, szabványos WebSocket kapcsolatot engedélyezi
     */
    @Override
    public void registerStompEndpoints(StompEndpointRegistry registry) {
        String[] origins = allowedOrigins.toArray(String[]::new);
        registry.addEndpoint("/ws-vtt").setAllowedOriginPatterns(origins).withSockJS();
        registry.addEndpoint("/ws-vtt").setAllowedOriginPatterns(origins);
    }
    /*
    JWT hitelesítés a WebSocket csatornán. ChannelInterceptor() minden bejövő STOMP üzenetcsomagot
    megvizgsál feldolgozás előtt.

    MessageException: ha valaki hitelesítés nélkül próbál üzenetet küldeni vagy csatornára feliratkozni.
     */
    @Override
    public void configureClientInboundChannel(ChannelRegistration registration) {
        registration.interceptors(new ChannelInterceptor() {
            @Override
            public Message<?> preSend(Message<?> message, MessageChannel channel) {
                StompHeaderAccessor accessor =
                        MessageHeaderAccessor.getAccessor(message, StompHeaderAccessor.class);
                if (accessor == null) return message;

                if (StompCommand.CONNECT.equals(accessor.getCommand())) {
                    String authHeader = accessor.getFirstNativeHeader("Authorization");
                    if (authHeader == null || !authHeader.startsWith("Bearer ")) {
                        throw new MessagingException("Missing or invalid Authorization header");
                    }
                    String token = authHeader.substring(7);
                    Jwt jwt = jwtDecoder.decode(token); //JwtException: ezt dobja ha hibás/lejárt
                    accessor.setUser(new JwtAuthenticationToken(jwt));
                } else if ((StompCommand.SEND.equals(accessor.getCommand())
                        || StompCommand.SUBSCRIBE.equals(accessor.getCommand()))
                        && accessor.getUser() == null) {
                    throw new MessagingException("Unauthenticated STOMP frame");
                }
                return message;
            }
        });
    }
}