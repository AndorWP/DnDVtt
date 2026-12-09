package hu.unideb.inf.andor.szakdoga.repository;

import hu.unideb.inf.andor.szakdoga.entity.Token;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

//JPA interface a tokenek listázásához és poziciójuk frissitéséhez
@Repository
public interface TokenRepository extends JpaRepository<Token, Long> {

    List<Token> findByLobbyJoinCode(String joinCode);

    Optional<Token> findByLobbyJoinCodeAndTokenId(String joinCode, String tokenId);

    void deleteByLobbyId(Long lobbyId);

}
