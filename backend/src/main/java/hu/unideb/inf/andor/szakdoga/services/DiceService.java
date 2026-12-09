package hu.unideb.inf.andor.szakdoga.services;

import hu.unideb.inf.andor.szakdoga.dto.DiceRollRequest;
import hu.unideb.inf.andor.szakdoga.dto.DiceRollResult;
import hu.unideb.inf.andor.szakdoga.repository.LobbyRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;

@Service
public class DiceService {

    private static final Set<Integer> ALLOWED_DICE = Set.of(2, 4, 6, 8, 10, 12, 20);
    private static final int MIN_COUNT = 1;
    private static final int MAX_COUNT = 20;
    private static final int MIN_MODIFIER = -50;
    private static final int MAX_MODIFIER = 50;

    //SecureRandom: kriptográfiailag erős random szám generátor, backendbe történik a forgatás
    //kliens nem tud belenyulni az eredménybe
    private final SecureRandom random = new SecureRandom();
    private final LobbyRepository lobbyRepository;

    public DiceService(LobbyRepository lobbyRepository) {
        this.lobbyRepository = lobbyRepository;
    }

    @Transactional(readOnly = true)
    public DiceRollResult roll(String joinCode, DiceRollRequest request, Long userId, String username) {
        if (request == null || !ALLOWED_DICE.contains(request.sides())) {
            throw new IllegalArgumentException("Dice-type not allowed. Allowed dice-types: d2, d4, d6, d8, d10, d12, d20.");
        }

        int count = Math.max(MIN_COUNT, Math.min(MAX_COUNT, request.count()));
        int modifier = Math.max(MIN_MODIFIER, Math.min(MAX_MODIFIER, request.modifier()));

        boolean isDm = lobbyRepository.findByJoinCode(joinCode)
                .map(l -> l.getDungeonMaster() != null && l.getDungeonMaster().getId().equals(userId))
                .orElse(false);

        if (request.secret() && !isDm) {
            throw new SecurityException("Secret dice can only be thrown by DM");
        }

        List<Integer> rolls = new ArrayList<>(count);
        int sum = 0;
        for (int i = 0; i < count; i++) {
            int value = random.nextInt(request.sides()) + 1;
            rolls.add(value);
            sum += value;
        }

        String cleanLabel = (request.label() != null && !request.label().isBlank())
                ? request.label().trim()
                : null;

        return DiceRollResult.of(
                username,
                request.sides(),
                count,
                modifier,
                rolls,
                sum + modifier,
                cleanLabel,
                request.secret()
        );
    }
}
