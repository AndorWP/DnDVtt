package hu.unideb.inf.andor.szakdoga.repository;

import hu.unideb.inf.andor.szakdoga.entity.Lobby;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

//JPA interface a szobák adatbázis-műveleteihez
@Repository
public interface LobbyRepository extends JpaRepository<Lobby, Long> {
        Optional<Lobby> findByJoinCode(String joinCode);
}
