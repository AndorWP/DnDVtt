package hu.unideb.inf.andor.szakdoga.dto;

public record DiceRollRequest(
        int sides,      //Engedélyezett: 2, 4, 6, 8, 10, 12, 20
        int count,      //Dobott kockák száma (1..20)
        int modifier,   //Módosító (-50..+50)
        String label,   //Opcionális megjegyzés
        boolean secret  //Csak DM-nek: true -> privát dobás
) {
}
