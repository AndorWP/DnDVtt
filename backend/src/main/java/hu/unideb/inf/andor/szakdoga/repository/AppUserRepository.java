package hu.unideb.inf.andor.szakdoga.repository;

import hu.unideb.inf.andor.szakdoga.entity.AppUser;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

//Spring Data JPA interface a felhasználók lekérdezéséhez és mentéséhez
@Repository
public interface AppUserRepository extends JpaRepository<AppUser, Long> {
    Optional<AppUser> findByUsername(String username);
}
