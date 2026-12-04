package hu.unideb.inf.andor.szakdoga.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

//A térképen mozgó bábuk entitása
@Entity
@Table(name = "token")
@Getter
@Setter
public class Token {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private String tokenId; // Kliens oldali azonosító (pl. "1", "2")

    @Column(nullable = false)
    private String name;

    @Column(nullable = false)
    private Double positionX;

    @Column(nullable = false)
    private Double positionY;

    private String color;

    private Long ownerId;
    private String ownerName;

    //DnD alap statok

    private int maxHp = 10;
    private int currentHp = 10;
    private int armorClass = 10;
    private int speed = 30;

    private int strength = 10;
    private int dexterity = 10;
    private int constitution = 10;
    private int intelligence = 10;
    private int wisdom = 10;
    private int charisma = 10;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "lobby_id", nullable = false)
    private Lobby lobby;

    public Token() {}

    public Token(String tokenId, String name, Double positionX, Double positionY, String color, Lobby lobby) {
        this.tokenId = tokenId;
        this.name = name;
        this.positionX = positionX;
        this.positionY = positionY;
        this.color = color;
        this.lobby = lobby;
    }

}
