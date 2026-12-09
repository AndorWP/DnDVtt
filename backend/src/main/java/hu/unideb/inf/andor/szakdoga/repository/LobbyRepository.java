package hu.unideb.inf.andor.szakdoga.repository;

import hu.unideb.inf.andor.szakdoga.entity.Lobby;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

//JPA interface a szobák adatbázis-műveleteihez
@Repository
public interface LobbyRepository extends JpaRepository<Lobby, Long> {
    Optional<Lobby> findByJoinCode(String joinCode);

    @Query("""
            SELECT DISTINCT l FROM Lobby l
            LEFT JOIN FETCH l.dungeonMaster dm
            LEFT JOIN FETCH l.players
            WHERE dm.id = :userId
               OR :userId IN (SELECT p.id FROM l.players p)
            ORDER BY l.id DESC
            """)

    List<Lobby> findAllForUser(@Param("userId") Long userId);
}
