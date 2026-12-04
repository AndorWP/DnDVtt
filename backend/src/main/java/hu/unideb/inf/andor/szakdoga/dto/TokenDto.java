package hu.unideb.inf.andor.szakdoga.dto;

//A REST API-n keresztül átadott tokenadatokat (id, name, x, y, color) leíró rekord.
public record TokenDto(String id,
                       String name,
                       Double x,
                       Double y,
                       String color,
                       Long ownerId,
                       String ownerName,
                       int maxHp,
                       int currentHp,
                       int armorClass,
                       int speed,
                       int strength,
                       int dexterity,
                       int constitution,
                       int intelligence,
                       int wisdom,
                       int charisma) {
}
