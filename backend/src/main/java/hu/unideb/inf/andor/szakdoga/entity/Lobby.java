package hu.unideb.inf.andor.szakdoga.entity;

import jakarta.persistence.*;
import lombok.Cleanup;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.HashSet;
import java.util.Set;
//Kampányokat tároló entitás
@Entity
@Table(name = "lobby")
@Getter
@Setter
@NoArgsConstructor
public class Lobby {
    @Column(length = 1000)
    private String mapUrl;

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private String name;

    @Column(name= "join_code", nullable = false, unique = true, length = 6)
    private String joinCode;

    @Column(nullable = false, columnDefinition = "double precision default 50.0")
    private double gridSize = 50.0;

    @Column(nullable = false, columnDefinition = "double precision default 0.0")
    private double gridOffsetX = 0.0;

    @Column(nullable = false, columnDefinition = "double precision default 0.0")
    private double gridOffsetY = 0.0;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "dm_id", nullable = false)
    private AppUser dungeonMaster;

    @ManyToMany(fetch = FetchType.LAZY)
    @JoinTable(
            name = "lobby_players",
            joinColumns = @JoinColumn(name = "lobby_id"),
            inverseJoinColumns = @JoinColumn(name = "user_id")
    )
    private Set<AppUser> players = new HashSet<>();

}
