package hu.unideb.inf.andor.szakdoga.dto;

import java.time.Instant;
import java.util.List;

public record DiceRollResult(
        String rollerUsername,
        int sides,
        int count,
        int modifier,
        List<Integer> rolls,
        int total,
        String label,
        boolean secret,
        String timestamp
) {

    public static DiceRollResult of(String rollerUsername, int sides, int count, int modifier,
                                    List<Integer> rolls, int total, String label, boolean secret) {
        return new DiceRollResult(
                rollerUsername, sides, count, modifier, rolls, total, label, secret, Instant.now().toString()
        );
    }
}
